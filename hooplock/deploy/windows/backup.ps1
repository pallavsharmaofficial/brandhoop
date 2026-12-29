# Daily HoopLock database backup (scheduled by install.ps1 at 02:30). Keeps the last 30.
$ErrorActionPreference = 'Stop'
$Root = 'C:\HoopLock'
$s = Get-Content (Join-Path $Root 'secrets.json') -Raw | ConvertFrom-Json
$dump = (Get-ChildItem 'C:\Program Files\PostgreSQL\*\bin\pg_dump.exe' | Sort-Object FullName | Select-Object -Last 1).FullName
$dir = Join-Path $Root 'backups'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$file = Join-Path $dir ("hooplock-{0}.dump" -f (Get-Date -Format 'yyyy-MM-dd_HHmm'))
$env:PGPASSWORD = $s.dbPassword
& $dump -U hooplock -h localhost -p 5432 -F c -f $file hooplock
$code = $LASTEXITCODE
Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
if ($code -ne 0) { "[$(Get-Date)] backup FAILED" | Add-Content (Join-Path $Root 'logs\backup.log'); exit 1 }
"[$(Get-Date)] backup ok $file" | Add-Content (Join-Path $Root 'logs\backup.log')
Get-ChildItem $dir -Filter 'hooplock-*.dump' | Sort-Object LastWriteTime -Descending | Select-Object -Skip 30 | Remove-Item -Force
# Restore (only if needed):  pg_restore -U hooplock -h localhost -d hooplock --clean <file>
