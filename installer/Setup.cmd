@echo off
rem MnM Companion setup: installs for your Windows user only (no admin needed).
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install.ps1"
