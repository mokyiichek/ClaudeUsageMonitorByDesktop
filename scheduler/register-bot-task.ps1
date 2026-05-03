# Registers the ClaudeTelegramBot Scheduled Task.
# Triggers on boot AND logon so the bot starts automatically.
# Uses InteractiveToken so it runs in the user's desktop session (required for console window).
# Alternative: use startup/ClaudeTelegram.bat in the Startup folder (simpler, no admin needed).

$RepoRoot = Split-Path $PSScriptRoot -Parent

$TaskName  = 'ClaudeTelegramBot'
$Script    = "$RepoRoot\bot\start-telegram.ps1"

$action = New-ScheduledTaskAction -Execute 'powershell.exe' `
    -Argument "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Script`"" `
    -WorkingDirectory $env:USERPROFILE

$triggers = @(
    $(New-ScheduledTaskTrigger -AtStartup),
    $(New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME)
)

$principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited

$settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable `
    -MultipleInstances IgnoreNew `
    -ExecutionTimeLimit ([TimeSpan]::Zero)

if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
    Set-ScheduledTask -TaskName $TaskName -Action $action -Principal $principal -Settings $settings -Trigger $triggers | Out-Null
    Write-Host "Updated: $TaskName"
} else {
    Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $triggers -Principal $principal -Settings $settings | Out-Null
    Write-Host "Registered: $TaskName"
}

Write-Host "To trigger manually: schtasks /Run /TN $TaskName"
