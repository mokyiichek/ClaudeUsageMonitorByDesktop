# config.example.ps1
# Copy this file to config.ps1 and fill in your values.
# config.ps1 is gitignored — it will never be committed.

# --- Paths ---
$BaseDir         = "$env:USERPROFILE\.claude"         # your .claude folder
$UsageCaptureDir = "$BaseDir\usage-capture"           # where usage.json is written
$LogDir          = "$BaseDir\logs"                    # where log files go
$ClaudeExe       = "$env:USERPROFILE\.local\bin\claude.exe"  # path to claude.exe

# --- Claude API credentials (extracted from your browser session) ---
# See README.md > "Extracting credentials" for step-by-step instructions.
$OrgId       = "YOUR_ORG_ID"        # GUID from the /usage API URL
$DeviceId    = "YOUR_DEVICE_ID"     # anthropic-device-id request header
$SessionKey  = "YOUR_SESSION_KEY"   # sessionKey cookie value
$CfClearance = "YOUR_CF_CLEARANCE"  # cf_clearance cookie value

# --- Telegram ---
$BotToken  = "YOUR_TELEGRAM_BOT_TOKEN"   # from @BotFather
$ChatId    = "YOUR_TELEGRAM_CHAT_ID"     # your personal chat ID (numeric)

# --- Quiet hours (no reports sent between QuietFrom:00 and QuietTo:59) ---
$QuietFrom = 3    # 03:00
$QuietTo   = 9    # 09:59
