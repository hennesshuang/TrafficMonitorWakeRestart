@echo off
chcp 65001 >nul
title 安装 TrafficMonitor 唤醒自动重启 v1.5
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0安装.ps1"
