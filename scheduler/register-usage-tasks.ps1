# Registers (or updates) two Scheduled Tasks:
#   ClaudeUsageCapture — runs usage-capture.ps1 every 5 minutes
#   ClaudeUsageReport  — runs usage-report.ps1 every hour
# Run once as the current user. No elevation required for user-scope tasks.

$RepoRoot = Split-Path $PSScriptRoot -Parent

function Register-RepeatTask {
    param(
        [string]$Name,
        [string]$Script,
        [int]$IntervalMinutes,
        [string]$Description
    )

    $action    = New-ScheduledTaskAction -Execute 'powershell.exe' `
                     -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$Script`""
    $principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited
    $settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable

    $trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddSeconds(10)
    $trigger.Repetition.Interval = "PT${IntervalMinutes}M"

    if (Get-ScheduledTask -TaskName $Name -ErrorAction SilentlyContinue) {
        Set-ScheduledTask -TaskName $Name -Action $action -Principal $principal -Settings $settings -Trigger $trigger | Out-Null
        Write-Host "Updated:    $Name"
    } else {
        Register-ScheduledTask -TaskName $Name -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description $Description | Out-Null
        Write-Host "Registered: $Name"
    }
}

Register-RepeatTask `
    -Name        'ClaudeUsageCapture' `
    -Script      "$RepoRoot\usage-capture\usage-capture.ps1" `
    -IntervalMinutes 5 `
    -Description 'Captures Claude usage stats from claude.ai API every 5 minutes to usage.json'

Register-RepeatTask `
    -Name        'ClaudeUsageReport' `
    -Script      "$RepoRoot\usage-capture\usage-report.ps1" `
    -IntervalMinutes 60 `
    -Description 'Sends hourly Claude usage report to Telegram (skips quiet hours 03:00-09:59)'

Write-Host ""
Write-Host "Done. Test with: schtasks /Run /TN ClaudeUsageCapture"
