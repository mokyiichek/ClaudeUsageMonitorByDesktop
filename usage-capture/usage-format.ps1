# Shared formatter. Dot-source and call Get-UsageMessage, or run directly.

function Get-UsageMessage {
    param([string]$DbFile = '')

    if (-not $DbFile) {
        $configPath = Join-Path (Split-Path $PSScriptRoot -Parent) 'config.ps1'
        if (Test-Path $configPath) { . $configPath }
        $DbFile = if ($UsageCaptureDir) { "$UsageCaptureDir\usage.json" } else { "$PSScriptRoot\usage.json" }
    }

    if (-not (Test-Path $DbFile)) { return "ERROR: usage.json not found at $DbFile" }
    $d = Get-Content $DbFile -Raw -Encoding utf8 | ConvertFrom-Json

    function Bar {
        param([int]$pct)
        [int]$filled = [int][math]::Round($pct / 10)
        [int]$empty  = 10 - $filled
        return ([char]0x2588).ToString() * $filled + ([char]0x2591).ToString() * $empty
    }

    function Dot {
        param([int]$pct)
        if ($pct -ge 90) { return [System.Char]::ConvertFromUtf32(0x1F534) }
        if ($pct -ge 60) { return [System.Char]::ConvertFromUtf32(0x1F7E1) }
        return [System.Char]::ConvertFromUtf32(0x1F7E2)
    }

    function FmtReset {
        param($iso)
        try {
            $dt   = [datetime]::Parse($iso).ToLocalTime()
            $diff = $dt - (Get-Date)
            if ($diff.TotalMinutes -lt 60) { return "in $([int]$diff.TotalMinutes)m" }
            if ($diff.TotalHours   -lt 24) { return "in $([int]$diff.TotalHours)h $($diff.Minutes)m" }
            return $dt.ToString('ddd HH:mm')
        } catch { return $iso }
    }

    function Pct { param([int]$p); return "$("{0,3}" -f $p)%" }

    $sep    = [char]0x2500
    $sepStr = $sep.ToString() * 22
    $lines  = [System.Collections.Generic.List[string]]::new()

    $lines.Add("Claude Usage <Max Plan>")
    $lines.Add($sepStr)

    $alerts = @()
    if ($null -ne $d.weekly_design_pct -and $d.weekly_design_pct -ge 100) { $alerts += [System.Char]::ConvertFromUtf32(0x1F6A8) + " Design maxed this week" }
    if ($d.weekly_all_pct -ge 90)                                          { $alerts += [System.Char]::ConvertFromUtf32(0x2757)  + " Weekly usage near limit" }
    if ($d.session_pct    -ge 80)                                          { $alerts += [System.Char]::ConvertFromUtf32(0x2757)  + " Session near limit" }

    if ($alerts.Count -gt 0) {
        foreach ($a in $alerts) { $lines.Add($a) }
        $lines.Add($sepStr)
    }

    $lines.Add("")
    $lines.Add("Session  resets $(FmtReset $d.session_resets_at)")
    $lines.Add("  $(Dot $d.session_pct) $(Bar $d.session_pct)  $(Pct $d.session_pct)")

    $lines.Add("")
    $lines.Add("Weekly  resets $(FmtReset $d.weekly_all_resets)")
    $lines.Add("  All")
    $lines.Add("  $(Dot $d.weekly_all_pct) $(Bar $d.weekly_all_pct)  $(Pct $d.weekly_all_pct)")
    if ($null -ne $d.weekly_sonnet_pct) {
        $lines.Add("  Sonnet")
        $lines.Add("  $(Dot $d.weekly_sonnet_pct) $(Bar $d.weekly_sonnet_pct)  $(Pct $d.weekly_sonnet_pct)")
    }
    if ($null -ne $d.weekly_design_pct) {
        $sfx = if ($d.weekly_design_pct -ge 100) { "  MAXED" } else { "" }
        $lines.Add("  Design")
        $lines.Add("  $(Dot $d.weekly_design_pct) $(Bar $d.weekly_design_pct)  $(Pct $d.weekly_design_pct)$sfx")
    }

    $exStr = if ($d.extra_enabled) { "ON  `$$($d.extra_used_usd) / `$$($d.extra_limit_usd)" } else { "OFF" }
    $lines.Add("")
    $lines.Add("Extra  $exStr")
    $lines.Add("Updated $($d.captured_at)")

    return $lines -join "`n"
}

if ($MyInvocation.InvocationName -ne '.') {
    Write-Output (Get-UsageMessage)
}
