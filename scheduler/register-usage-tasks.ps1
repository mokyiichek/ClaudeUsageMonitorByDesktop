# register-usage-tasks.ps1 — registers ClaudeUsageReport scheduled task.
# One task: captures + sends hourly, quiet 03:00-09:59. Run once as current user.

$RepoRoot = Split-Path $PSScriptRoot -Parent
$Script   = "$RepoRoot\usage-capture\usage-report.ps1"

# Remove old separate capture task if it exists
if (Get-ScheduledTask -TaskName 'ClaudeUsageCapture' -ErrorAction SilentlyContinue) {
    Unregister-ScheduledTask -TaskName 'ClaudeUsageCapture' -Confirm:$false
    Write-Host "Removed:    ClaudeUsageCapture"
}

# Align start time to top of next hour
$now   = Get-Date
$start = $now.Date.AddHours($now.Hour + 1)

$action    = New-ScheduledTaskAction -Execute 'powershell.exe' `
                 -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$Script`""
$trigger   = New-ScheduledTaskTrigger -Once -At $start `
                 -RepetitionInterval (New-TimeSpan -Hours 1) `
                 -RepetitionDuration (New-TimeSpan -Days 9999)
$principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited
$settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable

if (Get-ScheduledTask -TaskName 'ClaudeUsageReport' -ErrorAction SilentlyContinue) {
    Set-ScheduledTask -TaskName 'ClaudeUsageReport' -Action $action -Principal $principal -Settings $settings -Trigger $trigger | Out-Null
    Write-Host "Updated:    ClaudeUsageReport"
} else {
    Register-ScheduledTask -TaskName 'ClaudeUsageReport' -Action $action -Trigger $trigger `
        -Principal $principal -Settings $settings `
        -Description 'Sends hourly Claude usage report to Telegram (quiet 03:00-09:59)' | Out-Null
    Write-Host "Registered: ClaudeUsageReport"
}

Write-Host ""
Write-Host "Done. First run at $start"
Write-Host "Test now: schtasks /Run /TN ClaudeUsageReport"
