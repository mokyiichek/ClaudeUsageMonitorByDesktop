# Polls claude.ai REST API every 5 minutes and saves results to usage.json.
# Triggered by the ClaudeUsageCapture Scheduled Task (see scheduler/register-usage-tasks.ps1).

$RepoRoot = Split-Path $PSScriptRoot -Parent
. "$RepoRoot\config.ps1"

$DbFile  = "$UsageCaptureDir\usage.json"
$LogFile = "$LogDir\usage-capture.log"

function Write-Log { param($msg); "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $msg" | Add-Content $LogFile -Encoding utf8 }

$uri    = "https://claude.ai/api/organizations/$OrgId/usage"
$cookie = "sessionKey=$SessionKey; cf_clearance=$CfClearance"

$raw = curl.exe -s -w "`nHTTP_STATUS:%{http_code}" `
    -H "Cookie: $cookie" `
    -H "anthropic-client-platform: web_claude_ai" `
    -H "anthropic-client-version: 1.0.0" `
    -H "anthropic-device-id: $DeviceId" `
    -H "User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/147.0.0.0 Safari/537.36" `
    $uri

$statusLine = $raw | Select-String 'HTTP_STATUS:(\d+)' | Select-Object -First 1
$statusCode = if ($statusLine) { [int]($statusLine.Matches[0].Groups[1].Value) } else { 0 }
$body       = ($raw -join "`n") -replace "`nHTTP_STATUS:\d+$", ""

if ($statusCode -ne 200) {
    Write-Log "ERROR HTTP $statusCode`: $body"
    exit 1
}

try {
    $resp = $body | ConvertFrom-Json
} catch {
    Write-Log "ERROR parsing JSON: $_"
    exit 1
}

$record = [ordered]@{
    captured_at       = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
    session_pct       = [int]($resp.five_hour.utilization)
    session_resets_at = $resp.five_hour.resets_at
    weekly_all_pct    = [int]($resp.seven_day.utilization)
    weekly_all_resets = $resp.seven_day.resets_at
    weekly_sonnet_pct = if ($resp.seven_day_sonnet)   { [int]($resp.seven_day_sonnet.utilization)   } else { $null }
    weekly_design_pct = if ($resp.seven_day_omelette) { [int]($resp.seven_day_omelette.utilization) } else { $null }
    extra_enabled     = $resp.extra_usage.is_enabled
    extra_used_usd    = [math]::Round($resp.extra_usage.used_credits / 100, 2)
    extra_limit_usd   = [math]::Round($resp.extra_usage.monthly_limit / 100, 2)
}

$record | ConvertTo-Json | Set-Content $DbFile -Encoding utf8
Write-Log "OK session=$($record.session_pct)% weekly=$($record.weekly_all_pct)% sonnet=$($record.weekly_sonnet_pct)% design=$($record.weekly_design_pct)%"
