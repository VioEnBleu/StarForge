@echo off
title Starforge - doctor
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0app\scripts\doctor.ps1"
pause
