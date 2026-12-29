# Updates HoopLock on this PC to the newest version of its branch and restarts it. Run as administrator.
$ErrorActionPreference = 'Stop'
$Root = 'C:\HoopLock'; $App = Join-Path $Root 'app'
$Branch = if ($env:HOOPLOCK_BRANCH) { $env:HOOPLOCK_BRANCH } else { (& git -C $App rev-parse --abbrev-ref HEAD) }
if (-not $Branch -or $Branch -eq 'HEAD') { $Branch = 'claude/keen-ptolemy-7q2r65' }
Write-Host "Updating from $Branch ..."
& git -C $App fetch --depth 1 origin $Branch; if ($LASTEXITCODE -ne 0) { throw 'git fetch failed' }
& git -C $App checkout -q -f FETCH_HEAD
Push-Location (Join-Path $App 'hooplock\server')
& 'C:\Program Files\nodejs\npm.cmd' ci --no-audit --no-fund; if ($LASTEXITCODE -ne 0) { Pop-Location; throw 'npm ci failed' }
& 'C:\Program Files\nodejs\npm.cmd' run build; if ($LASTEXITCODE -ne 0) { Pop-Location; throw 'build failed' }
Pop-Location
# The start task restarts node by itself within a few seconds.
Get-CimInstance Win32_Process -Filter "Name='node.exe'" | Where-Object { $_.CommandLine -like '*dist\src\index.js*' } | ForEach-Object { Invoke-CimMethod -InputObject $_ -MethodName Terminate | Out-Null }
Start-Sleep -Seconds 10
& (Join-Path $App 'hooplock\deploy\windows\status.ps1')
