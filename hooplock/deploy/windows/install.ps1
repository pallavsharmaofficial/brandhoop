# HoopLock server on a Windows 10/11 PC, in one go.
#
# Run in PowerShell **as Administrator** (Start > type PowerShell > right-click > Run as administrator):
#
#   irm https://raw.githubusercontent.com/pallavsharmaofficial/brandhoop/claude/keen-ptolemy-7q2r65/hooplock/deploy/windows/install.ps1 | iex
#
# What it does (safe to run again; it reuses what is already there):
#   1. Installs Git, Node.js LTS, PostgreSQL 16, Tailscale and Android platform-tools with winget.
#   2. Downloads HoopLock to C:\HoopLock\app and builds the server.
#   3. Creates the database and a random password for it.
#   4. Gives the PC a fixed public https address with Tailscale Funnel (free, no domain needed).
#   5. Starts the server with Windows (before anyone logs in) and restarts it if it stops.
#   6. Daily database backup at 02:30 to C:\HoopLock\backups (last 30 kept).
#   7. Stops the PC from sleeping while plugged in.
# Optional: set $env:HOOPLOCK_BRANCH before running to use another branch (e.g. hooplock-live).

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$Branch  = if ($env:HOOPLOCK_BRANCH) { $env:HOOPLOCK_BRANCH } else { 'claude/keen-ptolemy-7q2r65' }
$Repo    = 'https://github.com/pallavsharmaofficial/brandhoop'
$Root    = 'C:\HoopLock'
$App     = Join-Path $Root 'app'
$Logs    = Join-Path $Root 'logs'
$Backups = Join-Path $Root 'backups'
$Secrets = Join-Path $Root 'secrets.json'
$RunCmd  = Join-Path $Root 'run-server.cmd'
$Port    = 8080
$SigChecksum = 'yX2RBYc2wS6WHuSHBgmIHJNz1J3QSrScV4_Sdu-fRhA'

function Step($m) { Write-Host ''; Write-Host "== $m" -ForegroundColor Cyan }
function Info($m) { Write-Host "   $m" }
function Fail($m) { Write-Host ''; Write-Host "ERROR: $m" -ForegroundColor Red; throw $m }

function Refresh-Path {
  $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
}

function New-Secret([int]$len) {
  $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789'.ToCharArray()
  $bytes = New-Object byte[] $len
  [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
  -join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] })
}

function Install-Pkg([string]$id, [string[]]$extra = @()) {
  & winget list --id $id -e --accept-source-agreements *> $null
  if ($LASTEXITCODE -eq 0) { Info "$id is already installed"; return }
  Info "Installing $id ..."
  & winget install --id $id -e --silent --accept-package-agreements --accept-source-agreements @extra
  # -1978335189 / -1978335135: already installed / no newer version
  if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne -1978335189 -and $LASTEXITCODE -ne -1978335135) {
    Fail "winget could not install $id (code $LASTEXITCODE)."
  }
  Refresh-Path
}

# ---------------------------------------------------------------- checks
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) { Fail 'Open PowerShell with "Run as administrator" and run the command again.' }
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
  Fail 'winget is missing. Install "App Installer" from the Microsoft Store, then run this again.'
}
New-Item -ItemType Directory -Force -Path $Root, $Logs, $Backups | Out-Null

# Secrets are made once and reused on every re-run.
$s = $null
if (Test-Path $Secrets) { $s = Get-Content $Secrets -Raw | ConvertFrom-Json }
if (-not $s) {
  $s = [pscustomobject]@{
    pgSuperPassword = (New-Secret 20)
    dbPassword      = (New-Secret 20)
    jwtSecret       = (New-Secret 48)
    adminPhone      = ''
    adminPassword   = (New-Secret 12)
    publicUrl       = ''
  }
}
function Save-Secrets {
  $s | ConvertTo-Json | Set-Content -Path $Secrets -Encoding UTF8
  & icacls $Secrets /inheritance:r /grant:r 'Administrators:F' 'SYSTEM:F' *> $null
}
if (-not $s.adminPhone) {
  do { $p = (Read-Host 'Your mobile number for the HoopLock admin login (10 digits)').Trim() } until ($p -match '^[6-9]\d{9}$')
  $s.adminPhone = $p
}
Save-Secrets

# ---------------------------------------------------------------- software
Step '1/7 Installing software (Git, Node.js, PostgreSQL, Tailscale, adb)'
Install-Pkg 'Git.Git'
Install-Pkg 'OpenJS.NodeJS.LTS'
$pgInstalledBefore = [bool](Get-ChildItem 'C:\Program Files\PostgreSQL\*\bin\psql.exe' -ErrorAction SilentlyContinue)
$pgArgs = @('--override', "--mode unattended --unattendedmodeui none --superpassword $($s.pgSuperPassword) --serverport 5432")
if (-not $pgInstalledBefore) {
  try { Install-Pkg 'PostgreSQL.PostgreSQL.16' $pgArgs } catch { Info 'Trying PostgreSQL 17 instead ...'; Install-Pkg 'PostgreSQL.PostgreSQL.17' $pgArgs }
} else { Info 'PostgreSQL is already installed' }
Install-Pkg 'Tailscale.Tailscale'
Install-Pkg 'Google.PlatformTools'
Refresh-Path

$git  = (Get-Command git -ErrorAction SilentlyContinue).Source
if (-not $git) { $git = 'C:\Program Files\Git\cmd\git.exe' }
$node = 'C:\Program Files\nodejs\node.exe'
$npm  = 'C:\Program Files\nodejs\npm.cmd'
$psql = (Get-ChildItem 'C:\Program Files\PostgreSQL\*\bin\psql.exe' | Sort-Object FullName | Select-Object -Last 1).FullName
$ts   = 'C:\Program Files\Tailscale\tailscale.exe'
foreach ($t in @($git, $node, $npm, $psql, $ts)) { if (-not $t -or -not (Test-Path $t)) { Fail "Missing after install: $t. Restart the PC and run this again." } }

# ---------------------------------------------------------------- code
Step "2/7 Downloading HoopLock ($Branch)"
if (Test-Path (Join-Path $App '.git')) {
  & $git -C $App fetch --depth 1 origin $Branch; if ($LASTEXITCODE -ne 0) { Fail 'git fetch failed' }
  & $git -C $App checkout -q -f FETCH_HEAD; if ($LASTEXITCODE -ne 0) { Fail 'git checkout failed' }
} else {
  & $git clone -q --depth 1 --branch $Branch --filter=blob:none --sparse $Repo $App; if ($LASTEXITCODE -ne 0) { Fail 'git clone failed' }
  & $git -C $App sparse-checkout set hooplock; if ($LASTEXITCODE -ne 0) { Fail 'git sparse-checkout failed' }
}
$Server = Join-Path $App 'hooplock\server'
$AgentDir = Join-Path $App 'hooplock\agent-dist'

Step '3/7 Building the server'
Push-Location $Server
& $npm ci --no-audit --no-fund; if ($LASTEXITCODE -ne 0) { Pop-Location; Fail 'npm ci failed' }
& $npm run build; if ($LASTEXITCODE -ne 0) { Pop-Location; Fail 'build failed' }
Pop-Location

# ---------------------------------------------------------------- database
Step '4/7 Database'
Get-Service -Name 'postgresql*' -ErrorAction SilentlyContinue | Where-Object { $_.Status -ne 'Running' } | Start-Service
Get-Service -Name 'postgresql*' -ErrorAction SilentlyContinue | Set-Service -StartupType Automatic
function Pg([string]$sql) {
  $env:PGPASSWORD = $s.pgSuperPassword
  $out = & $psql -U postgres -h localhost -p 5432 -tAc $sql 2>&1
  $code = $LASTEXITCODE
  Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
  if ($code -ne 0) { return $null }
  return ($out | Out-String).Trim()
}
if ($null -eq (Pg 'select 1')) {
  if ($pgInstalledBefore) {
    Write-Host '   PostgreSQL was already on this PC with its own password.' -ForegroundColor Yellow
    $s.pgSuperPassword = (Read-Host 'Enter the password of the PostgreSQL "postgres" user')
    Save-Secrets
  }
  if ($null -eq (Pg 'select 1')) { Fail 'Cannot log in to PostgreSQL. Check the postgres password, or restart the PC and run again.' }
}
if ((Pg "select 1 from pg_roles where rolname='hooplock'") -ne '1') { Pg "create role hooplock login password '$($s.dbPassword)'" | Out-Null }
else { Pg "alter role hooplock with login password '$($s.dbPassword)'" | Out-Null }
if ((Pg "select 1 from pg_database where datname='hooplock'") -ne '1') { Pg 'create database hooplock owner hooplock' | Out-Null }
Info 'Database ready.'

# ---------------------------------------------------------------- public address
Step '5/7 Fixed public https address (Tailscale Funnel)'
function Ts-Status { try { (& $ts status --json 2>$null | Out-String) | ConvertFrom-Json } catch { $null } }
$st = Ts-Status
if (-not $st -or $st.BackendState -ne 'Running') {
  Write-Host '   A browser opens: sign in to Tailscale (free; Google sign-in is fine), then come back here.' -ForegroundColor Yellow
  & $ts up --unattended
  $st = Ts-Status
  if (-not $st -or $st.BackendState -ne 'Running') { Fail 'Tailscale is not signed in. Sign in from the Tailscale icon near the clock, then run this again.' }
}
for ($i = 1; $i -le 3; $i++) {
  $out = (& $ts funnel --bg $Port 2>&1 | Out-String)
  if ($LASTEXITCODE -eq 0 -and $out -notmatch 'login\.tailscale\.com') { break }
  Write-Host $out
  Write-Host '   Open the link above, allow Funnel (and HTTPS) for this PC, then press Enter.' -ForegroundColor Yellow
  Read-Host | Out-Null
}
$st = Ts-Status
$dns = ([string]$st.Self.DNSName).TrimEnd('.')
if (-not $dns) { Fail 'Could not read the Tailscale address.' }
$s.publicUrl = "https://$dns"
Save-Secrets
Info "Server address: $($s.publicUrl)"

# ---------------------------------------------------------------- service
Step '6/7 Starting HoopLock with Windows'
$dbUrl = "postgres://hooplock:$($s.dbPassword)@localhost:5432/hooplock"
$extra = Join-Path $Root 'extra.env'
@"
@echo off
rem HoopLock server. Generated by install.ps1 - run it again to change settings.
rem Extra settings (Firebase, Razorpay, SMS) go in C:\HoopLock\extra.env as NAME=value lines.
set NODE_ENV=production
set PORT=$Port
set DATABASE_URL=$dbUrl
set JWT_SECRET=$($s.jwtSecret)
set PUBLIC_URL=$($s.publicUrl)
set AGENT_DIR=$AgentDir
set AGENT_APK_URL=$($s.publicUrl)/agent/hooplock-agent.apk
set AGENT_SIGNATURE_CHECKSUM=$SigChecksum
set ADMIN_PHONE=$($s.adminPhone)
set ADMIN_PASSWORD=$($s.adminPassword)
if exist "$extra" for /f "usebackq eol=# tokens=1,* delims==" %%a in ("$extra") do set "%%a=%%b"
cd /d "$Server"
:loop
echo [%date% %time%] starting >> "$Logs\server.log"
"$node" dist\src\index.js >> "$Logs\server.log" 2>&1
echo [%date% %time%] stopped, restarting in 5 s >> "$Logs\server.log"
timeout /t 5 /nobreak >nul
goto loop
"@ | Set-Content -Path $RunCmd -Encoding ASCII
& icacls $RunCmd /inheritance:r /grant:r 'Administrators:F' 'SYSTEM:F' *> $null

# Stop an older copy before starting the new one.
Get-CimInstance Win32_Process -Filter "Name='node.exe'" | Where-Object { $_.CommandLine -like '*dist\src\index.js*' } | ForEach-Object { Invoke-CimMethod -InputObject $_ -MethodName Terminate | Out-Null }
$principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
$settings  = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 999 -RestartInterval (New-TimeSpan -Minutes 1) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
Register-ScheduledTask -TaskName 'HoopLock Server' -Force -Principal $principal -Settings $settings `
  -Trigger (New-ScheduledTaskTrigger -AtStartup) `
  -Action (New-ScheduledTaskAction -Execute 'cmd.exe' -Argument "/c `"$RunCmd`"") | Out-Null
Stop-ScheduledTask -TaskName 'HoopLock Server' -ErrorAction SilentlyContinue
Start-ScheduledTask -TaskName 'HoopLock Server'

$backupPs = Join-Path $App 'hooplock\deploy\windows\backup.ps1'
Register-ScheduledTask -TaskName 'HoopLock Backup' -Force -Principal $principal `
  -Settings (New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries) `
  -Trigger (New-ScheduledTaskTrigger -Daily -At '02:30') `
  -Action (New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$backupPs`"") | Out-Null

# Keep the PC awake on power; laptop lid close does nothing.
& powercfg /change standby-timeout-ac 0 | Out-Null
& powercfg /change hibernate-timeout-ac 0 | Out-Null
& powercfg /setacvalueindex SCHEME_CURRENT SUB_BUTTONS LIDACTION 0 2>$null | Out-Null
& powercfg /setactive SCHEME_CURRENT | Out-Null

# ---------------------------------------------------------------- check
Step '7/7 Checking'
$okLocal = $false
for ($i = 0; $i -lt 40 -and -not $okLocal; $i++) {
  Start-Sleep -Seconds 2
  try { $okLocal = (Invoke-RestMethod "http://localhost:$Port/healthz" -TimeoutSec 5).ok } catch {}
}
$okPublic = $false
for ($i = 0; $i -lt 15 -and $okLocal -and -not $okPublic; $i++) {
  try { $okPublic = (Invoke-RestMethod "$($s.publicUrl)/healthz" -TimeoutSec 10).ok } catch { Start-Sleep -Seconds 4 }
}
$summary = @"
HoopLock server on this PC
==========================
Server address : $($s.publicUrl)
Running here   : $okLocal
Reachable online: $okPublic

Shop app       : https://pallavsharmaofficial.github.io/hooplock/app/
                 Sign-in screen > "Connect to real server" > paste the server address.
Admin login    : $($s.adminPhone)
Admin password : $($s.adminPassword)   (change it in the app: Profile)

Set up a customer phone (cable or Wi-Fi debugging):
  powershell -ExecutionPolicy Bypass -File $App\hooplock\deploy\windows\setup-phone.ps1 <setup-code>
Status / logs  : powershell -ExecutionPolicy Bypass -File $App\hooplock\deploy\windows\status.ps1
Update HoopLock: powershell -ExecutionPolicy Bypass -File $App\hooplock\deploy\windows\update.ps1
Backups        : $Backups (daily 02:30)
Logs           : $Logs\server.log
Keep this PC switched on and connected to the internet.
"@
$summary | Set-Content -Path (Join-Path $Root 'HOOPLOCK-SERVER.txt') -Encoding UTF8
try { $summary | Set-Content -Path ([Environment]::GetFolderPath('CommonDesktopDirectory') + '\HoopLock Server.txt') -Encoding UTF8 } catch {}
Write-Host ''
Write-Host $summary -ForegroundColor Green
if (-not $okLocal) { Write-Host "The server did not start. See $Logs\server.log" -ForegroundColor Red }
elseif (-not $okPublic) { Write-Host 'Running, but not reachable from the internet yet. Wait a minute and run status.ps1.' -ForegroundColor Yellow }
