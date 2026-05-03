# Formats and sends Claude usage stats to Telegram.
# Call directly for on-demand reports, or let usage-report.ps1 call it hourly.

$RepoRoot = Split-Path $PSScriptRoot -Parent
. "$RepoRoot\config.ps1"

$LogFile = "$LogDir\usage-report.log"
function Write-Log { param($msg); "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $msg" | Add-Content $LogFile -Encoding utf8 }

. "$PSScriptRoot\usage-format.ps1"
$text = Get-UsageMessage
if (-not $text) { Write-Log "ERROR formatter returned empty"; exit 1 }

$payload = @{ chat_id = $ChatId; text = $text } | ConvertTo-Json -Compress
$bytes   = [System.Text.Encoding]::UTF8.GetBytes($payload)

try {
    $r = Invoke-RestMethod -Uri "https://api.telegram.org/bot$BotToken/sendMessage" `
         -Method Post -ContentType 'application/json; charset=utf-8' -Body $bytes -TimeoutSec 15
    Write-Log "OK sent message_id $($r.result.message_id)"
} catch {
    Write-Log "ERROR $($_.Exception.Message)"
}
