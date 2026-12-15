@echo off
title Starforge
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0app\scripts\start.ps1" %*
pause
