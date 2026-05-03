@echo off
start "Telegram Watchdog" powershell.exe -ExecutionPolicy Bypass -NoExit -File "%~dp0..\bot\telegram-watchdog.ps1"
