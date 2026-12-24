@echo off
chcp 65001 >nul
title 卸载 TrafficMonitor 唤醒自动重启 v1.8
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0卸载.ps1"
