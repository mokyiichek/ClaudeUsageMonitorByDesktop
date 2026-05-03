# Captures Claude usage then sends to Telegram. Skips quiet hours (03:00-09:59).
# Triggered by the ClaudeUsageReport Scheduled Task.
# Pass -Force to bypass quiet hours (on-demand use).

param([switch]$Force)

$RepoRoot = Split-Path $PSScriptRoot -Parent
. "$RepoRoot\config.ps1"

$LogFile = "$LogDir\usage-report.log"
function Write-Log { param($msg); "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $msg" | Add-Content $LogFile -Encoding utf8 }

$hour = (Get-Date).Hour
if (-not $Force -and $hour -ge $QuietFrom -and $hour -le $QuietTo) { Write-Log "SKIP quiet hours (hour=$hour)"; exit 0 }

powershell.exe -ExecutionPolicy Bypass -File "$PSScriptRoot\usage-capture.ps1"
if ($LASTEXITCODE -ne 0) { Write-Log "ERROR capture failed (exit $LASTEXITCODE)"; exit 1 }

powershell.exe -ExecutionPolicy Bypass -File "$PSScriptRoot\usage-send.ps1"
