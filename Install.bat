@echo off
title Starforge - setup
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0app\scripts\menu.ps1" %*
