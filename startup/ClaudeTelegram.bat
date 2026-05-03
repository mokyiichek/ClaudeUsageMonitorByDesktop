@echo off
start "Claude Telegram Bot" powershell.exe -ExecutionPolicy Bypass -NoExit -File "%~dp0..\bot\start-telegram.ps1"
