# Supervisor: launches claude.exe --channels and auto-restarts on crash.
# Drop in Startup folder via startup/ClaudeTelegram.bat, or register via scheduler/register-bot-task.ps1.

$RepoRoot = Split-Path $PSScriptRoot -Parent
. "$RepoRoot\config.ps1"

$env:HOME            = $env:USERPROFILE
$env:USERPROFILE     = $env:USERPROFILE
$env:TELEGRAM_BOT_TOKEN = $BotToken
$env:PATH            = "$env:USERPROFILE\.local\bin;$env:USERPROFILE\.bun\bin;$env:SystemRoot\system32;$env:SystemRoot"

# Set cwd so claude.exe loads memory from .claude\projects\C--Users-<name>\.
# Without this, if launched from the Startup folder the session lands in C--WINDOWS-system32
# and MEMORY.md never loads.
Set-Location -Path $env:USERPROFILE

$logFile = "$LogDir\claude-telegram.log"

function Write-Log {
    param($msg)
    $line = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $msg"
    $line | Out-File -FilePath $logFile -Append
    Write-Host $line -ForegroundColor Cyan
}

$Host.UI.RawUI.WindowTitle = "Claude Telegram Bot (supervisor)"
Write-Host "===== Claude Telegram Bot supervisor =====" -ForegroundColor Green
Write-Host "cwd: $(Get-Location)" -ForegroundColor DarkGray
Write-Host "claude exe: $ClaudeExe" -ForegroundColor DarkGray
Write-Host ""

$failCount = 0

while ($true) {
    Write-Log "Starting Claude Telegram bot..."

    # Direct invocation: claude.exe inherits this console, stdout/stderr visible in supervisor window.
    # Do NOT redirect stdout/stderr — redirection triggers --print mode and breaks the channel.
    & $ClaudeExe --channels plugin:telegram@claude-plugins-official --dangerously-skip-permissions --model claude-sonnet-4-6
    $exitCode = $LASTEXITCODE

    Write-Log "Bot exited with code: $exitCode"

    if ($exitCode -ne 0) {
        $failCount++
        if ($failCount -gt 5) {
            Write-Log "Too many consecutive failures ($failCount), stopping auto-restart."
            Write-Host "Window stays open for inspection. Close manually when done." -ForegroundColor Red
            break
        }
    } else {
        $failCount = 0
    }

    Write-Log "Restarting in 15 seconds..."
    Start-Sleep -Seconds 15
}
