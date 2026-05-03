# Claude Usage Monitor by Desktop

Monitor your [Claude.ai](https://claude.ai) usage on a Windows desktop and get reports via Telegram.

- Polls the claude.ai usage API every **5 minutes** — no browser required after initial setup
- Sends a formatted usage report to your **Telegram** chat on demand or on a **hourly schedule**
- Keeps the **Claude Telegram bot** alive with a supervisor + watchdog that auto-restarts on crash or wedge

## What it does

```
claude.ai API
     │  every 5 min (Task Scheduler)
     ▼
usage-capture.ps1 ──► usage.json
                            │
         ┌──────────────────┘
         │  hourly (Task Scheduler) or on demand
         ▼
usage-send.ps1──► Telegram chat
```

The bot supervisor (`start-telegram.ps1`) keeps `claude.exe --channels` running and restarts it if it crashes. The watchdog (`telegram-watchdog.ps1`) probes the Telegram API every 3 minutes and kills wedged processes so the supervisor can respawn them.

## Sample output

```
Claude Usage <Max Plan>
──────────────────────
Session  resets in 3h 12m
  🟢 ███░░░░░░░   32%

Weekly  resets Sun 00:00
  All
  🟡 ██████▒▒▒▒   66%
  Sonnet
  🟢 ███░░░░░░░   32%
  Design
  🔴 ██████████  100%  MAXED

Extra  ON  $0.00 / $100.00
Updated 2026-05-03 11:53:46
```

## Prerequisites

- Windows 10/11 with PowerShell 5.1+
- [Claude Code](https://claude.ai/code) installed (`claude.exe` accessible)
- A Telegram bot token from [@BotFather](https://t.me/BotFather)
- Your Telegram chat ID (send `/start` to [@userinfobot](https://t.me/userinfobot))
- `curl.exe` in your PATH (ships with Windows 10 1803+)

## Installation

### 1. Clone the repo

```powershell
git clone https://github.com/mokyiichek/ClaudeUsageMonitorByDesktop.git
cd ClaudeUsageMonitorByDesktop
```

### 2. Create config.ps1

```powershell
Copy-Item config.example.ps1 config.ps1
notepad config.ps1
```

Fill in all values — see [Extracting credentials](#extracting-credentials) below.

### 3. Create the log and data directories

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\.claude\usage-capture"
New-Item -ItemType Directory -Force "$env:USERPROFILE\.claude\logs"
```

### 4. Register the usage Scheduled Tasks

```powershell
.\scheduler\register-usage-tasks.ps1
```

This creates two tasks:
- **ClaudeUsageCapture** — runs `usage-capture.ps1` every 5 minutes, writes `usage.json`
- **ClaudeUsageReport** — runs `usage-report.ps1` every hour (skips 03:00–09:59 local time)

Verify the first capture worked:

```powershell
schtasks /Run /TN ClaudeUsageCapture
Start-Sleep 5
Get-Content "$env:USERPROFILE\.claude\usage-capture\usage.json"
```

### 5. Start the Telegram bot

**Option A — Startup folder (simplest, no admin needed):**

Copy both `.bat` files to your Startup folder:

```powershell
$startup = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup"
Copy-Item startup\ClaudeTelegram.bat    $startup
Copy-Item startup\TelegramWatchdog.bat $startup
```

They will launch on your next logon. To start them now, double-click each `.bat` file.

**Option B — Task Scheduler (auto-starts at boot before logon):**

```powershell
.\scheduler\register-bot-task.ps1
schtasks /Run /TN ClaudeTelegramBot
```

## Extracting credentials

The usage API requires your browser session cookies. Extract them once from DevTools:

1. Open [claude.ai](https://claude.ai) in Chrome and log in
2. Press **F12** → **Network** tab
3. Reload the page and filter requests by `usage`
4. Click the `/api/organizations/.../usage` request
5. From **Request Headers**, copy:
   - `anthropic-device-id` → `$DeviceId`
   - `Cookie` header — extract:
     - `sessionKey=...` → `$SessionKey`
     - `cf_clearance=...` → `$CfClearance`
6. The organization GUID is in the URL: `/api/organizations/<guid>/usage` → `$OrgId`

> **Note:** `cf_clearance` expires periodically (days to weeks). When `usage-capture.log` shows `ERROR HTTP 403`, repeat the extraction steps and update `config.ps1`.

## Usage

### On-demand report to Telegram

```powershell
powershell.exe -ExecutionPolicy Bypass -File usage-capture\usage-send.ps1
```

### Print to terminal

```powershell
powershell.exe -ExecutionPolicy Bypass -File usage-capture\usage-format.ps1
```

### Restart the bot manually

Close the supervisor window and re-run `startup\ClaudeTelegram.bat`.

Or if using Task Scheduler:

```powershell
schtasks /End /TN ClaudeTelegramBot
schtasks /Run /TN ClaudeTelegramBot
```

## File structure

```
ClaudeUsageMonitorByDesktop/
├── config.example.ps1              Template — copy to config.ps1
├── .gitignore                      Excludes config.ps1 and logs
│
├── usage-capture/
│   ├── usage-capture.ps1           Polls claude.ai API → usage.json
│   ├── usage-format.ps1            Formats usage.json for display
│   ├── usage-send.ps1              Formats + sends to Telegram
│   └── usage-report.ps1            Hourly wrapper (skips quiet hours)
│
├── bot/
│   ├── start-telegram.ps1          Supervisor: launches claude.exe --channels
│   └── telegram-watchdog.ps1       Watchdog: detects HTTP-200 wedge, kills & respawns
│
├── startup/
│   ├── ClaudeTelegram.bat           Drop into Startup folder for auto-launch
│   └── TelegramWatchdog.bat         Drop into Startup folder for auto-launch
│
└── scheduler/
    ├── register-usage-tasks.ps1    Registers ClaudeUsageCapture + ClaudeUsageReport
    └── register-bot-task.ps1       Registers ClaudeTelegramBot (boot + logon trigger)
```

## Troubleshooting

| Symptom | Check |
|---|---|
| `usage.json` not updating | `Get-Content "$env:USERPROFILE\.claude\logs\usage-capture.log" -Tail 20` |
| HTTP 403 from capture | `cf_clearance` cookie expired — re-extract from browser |
| No Telegram messages | Check `usage-report.log`; verify `$BotToken` and `$ChatId` in `config.ps1` |
| Bot not responding | Check `claude-telegram.log`; look for crash reason |
| Bot wedged (silent) | Check `telegram-watchdog.log`; watchdog should kill & respawn within 3 min |

## License

MIT
