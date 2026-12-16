@echo off
title Starforge - stats
mode con: cols=110 lines=40 >nul 2>nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0app\scripts\stats.ps1"
pause
