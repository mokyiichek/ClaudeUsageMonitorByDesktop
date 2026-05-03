# Hourly usage report. Skips quiet hours (03:00-09:59 local time).
# Triggered by the ClaudeUsageReport Scheduled Task.

$RepoRoot = Split-Path $PSScriptRoot -Parent
. "$RepoRoot\config.ps1"

$LogFile = "$LogDir\usage-report.log"
function Write-Log { param($msg); "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $msg" | Add-Content $LogFile -Encoding utf8 }

$hour = (Get-Date).Hour
if ($hour -ge 3 -and $hour -le 9) { Write-Log "SKIP quiet hours (hour=$hour)"; exit 0 }

powershell.exe -ExecutionPolicy Bypass -File "$PSScriptRoot\usage-send.ps1"
