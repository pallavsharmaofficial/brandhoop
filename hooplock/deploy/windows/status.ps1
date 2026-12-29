# Is HoopLock running? Shows the address, health here and online, and the last log lines.
$Root = 'C:\HoopLock'
$s = Get-Content (Join-Path $Root 'secrets.json') -Raw | ConvertFrom-Json
$task = Get-ScheduledTask -TaskName 'HoopLock Server' -ErrorAction SilentlyContinue
$local = $false; $public = $false
try { $local = (Invoke-RestMethod 'http://localhost:8080/healthz' -TimeoutSec 5).ok } catch {}
try { $public = (Invoke-RestMethod "$($s.publicUrl)/healthz" -TimeoutSec 10).ok } catch {}
Write-Host "Server address : $($s.publicUrl)"
Write-Host "Start task     : $(if ($task) { $task.State } else { 'missing - run install.ps1' })"
Write-Host "Running here   : $local"
Write-Host "Reachable online: $public"
Write-Host "Tailscale      : $((& 'C:\Program Files\Tailscale\tailscale.exe' funnel status 2>&1 | Out-String).Trim())"
Write-Host ''
Write-Host 'Last log lines:'
Get-Content (Join-Path $Root 'logs\server.log') -Tail 25 -ErrorAction SilentlyContinue
if (-not $local) { Write-Host "`nNot running. Try: Start-ScheduledTask 'HoopLock Server'  (as administrator)" -ForegroundColor Yellow }
