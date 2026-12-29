# Sets up one customer phone with HoopLock over USB (or Wi-Fi) debugging. Windows version of
# hooplock/tools/setup-phone.sh. Use while QR setup is not working.
#
# On the phone first:
#   1. Factory reset. During setup SKIP Wi-Fi (so no Google / Samsung account is added).
#   2. Settings > About phone > Software information > tap "Build number" 7 times.
#   3. Developer options > USB debugging ON. Plug in the cable, tap "Allow".
#      (Wi-Fi instead: adb pair <ip:port> <code>; adb connect <ip:port>)
#   4. Shop app: customer > Enrollment QR > Make a new QR > copy "Setup code (USB setup)".
#
# Run:  powershell -ExecutionPolicy Bypass -File C:\HoopLock\app\hooplock\deploy\windows\setup-phone.ps1 <setup-code> [server-url]
param([Parameter(Mandatory = $true)][string]$Code, [string]$Server)
$ErrorActionPreference = 'Stop'
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
if (-not $Server) {
  try { $Server = (Get-Content 'C:\HoopLock\secrets.json' -Raw | ConvertFrom-Json).publicUrl } catch {}
  if (-not $Server) { $Server = $env:HOOPLOCK_SERVER }
}
if (-not $Server) { throw 'Give the server address: setup-phone.ps1 <setup-code> https://...' }
$apk = Join-Path $PSScriptRoot '..\..\agent-dist\hooplock-agent.apk'
if (-not (Get-Command adb -ErrorAction SilentlyContinue)) { throw 'adb not found. Run: winget install Google.PlatformTools, then open a new PowerShell.' }

$devices = @(& adb devices | Select-Object -Skip 1 | Where-Object { $_ -match '\tdevice$' })
if ($devices.Count -ne 1) { & adb devices; throw "Need exactly one phone connected (found $($devices.Count)). Check the cable and the 'Allow' prompt." }

$acc = (& adb shell dumpsys account | Select-String -Pattern 'Accounts:\s*(\d+)' | Select-Object -First 1)
if ($acc -and $acc.Matches[0].Groups[1].Value -ne '0') { throw 'This phone has a Google/Samsung account. Remove it or factory reset, then retry.' }

Write-Host '1/4 Checking server...'
try { $null = Invoke-RestMethod "$Server/healthz" -TimeoutSec 15 } catch { throw "Server $Server is not reachable." }
Write-Host '2/4 Installing HoopLock...'
& adb install -r $apk; if ($LASTEXITCODE -ne 0) { throw 'adb install failed' }
Write-Host '3/4 Making HoopLock the device owner...'
& adb shell dpm set-device-owner in.hooplock.agent/.admin.HoopAdminReceiver; if ($LASTEXITCODE -ne 0) { throw 'set-device-owner failed (an account may still be on the phone)' }
Write-Host '4/4 Connecting the phone to the shop...'
& adb shell am start -n in.hooplock.agent/.ui.UsbSetup --es server $Server --es token $Code
Write-Host ''
Write-Host "Done. On the phone the customer taps 'I agree'. In the shop app the customer turns Active." -ForegroundColor Green
