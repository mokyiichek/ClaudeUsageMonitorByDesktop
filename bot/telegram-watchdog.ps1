# Watchdog: probes the Telegram API every 3 minutes and kills wedged claude.exe processes.
# A "wedge" is when claude.exe is running but getUpdates returns HTTP 200 instead of 409
# (meaning the plugin's long-poll loop has stalled). Killing the host lets start-telegram.ps1
# respawn it automatically within 15 seconds.

$RepoRoot = Split-Path $PSScriptRoot -Parent
. "$RepoRoot\config.ps1"

$logFile     = "$LogDir\telegram-watchdog.log"
$intervalSec = 180
$bootGraceSec = 150  # ignore new processes for 150s to let them fully start

function Write-Log {
    param($msg)
    $line = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $msg"
    $line | Out-File -FilePath $logFile -Append
    Write-Host $line -ForegroundColor Cyan
}

$Host.UI.RawUI.WindowTitle = "Telegram Watchdog"
Write-Host "===== Telegram Watchdog =====" -ForegroundColor Green
Write-Log "Watchdog started (interval ${intervalSec}s, boot grace ${bootGraceSec}s)"

while ($true) {
    Start-Sleep -Seconds $intervalSec

    $channelHost = Get-CimInstance Win32_Process -Filter "Name='claude.exe'" |
                   Where-Object { $_.CommandLine -match '--channels' } |
                   Select-Object -First 1

    if (-not $channelHost) {
        Write-Log "No --channels host running; skipping probe"
        continue
    }

    $uptime = (Get-Date) - $channelHost.CreationDate
    if ($uptime.TotalSeconds -lt $bootGraceSec) {
        Write-Log "Host PID $($channelHost.ProcessId) uptime $([int]$uptime.TotalSeconds)s < ${bootGraceSec}s grace; skipping probe"
        continue
    }

    $probedOk   = $false
    $probeStatus = "unknown"
    try {
        $r = Invoke-WebRequest -Uri "https://api.telegram.org/bot$BotToken/getUpdates?timeout=2" `
             -Method Get -TimeoutSec 8 -UseBasicParsing
        $probeStatus = "HTTP $($r.StatusCode)"
    } catch {
        $code = if ($_.Exception.Response) { [int]$_.Exception.Response.StatusCode } else { 0 }
        if ($code -eq 409) {
            $probedOk    = $true
            $probeStatus = "HTTP 409 (healthy — another poller owns getUpdates)"
        } else {
            $probeStatus = "error code=$code msg=$($_.Exception.Message)"
        }
    }

    if ($probedOk) {
        Write-Log "OK: host PID $($channelHost.ProcessId) uptime $([int]$uptime.TotalMinutes)m; $probeStatus"
        continue
    }

    if ($probeStatus -like "HTTP 200*") {
        Write-Log "WEDGE: $probeStatus -> killing host PID $($channelHost.ProcessId) and telegram-MCP bun children"
        $bunPlugin = Get-CimInstance Win32_Process -Filter "Name='bun.exe'" |
                     Where-Object { $_.CommandLine -match 'claude-plugins-official.telegram' }
        Stop-Process -Id $channelHost.ProcessId -Force -ErrorAction SilentlyContinue
        foreach ($b in $bunPlugin) { Stop-Process -Id $b.ProcessId -Force -ErrorAction SilentlyContinue }
        Write-Log "Killed host + $($bunPlugin.Count) bun(s); start-telegram.ps1 loop will respawn within 15s"
    } else {
        Write-Log "Transient probe failure ($probeStatus); not killing"
    }
}
