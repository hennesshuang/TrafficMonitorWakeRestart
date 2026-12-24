# TrafficMonitor 唤醒自动重启 v1.8 卸载
$ErrorActionPreference = 'SilentlyContinue'
$TaskName = 'TrafficMonitor Wake Restart'
$InstallDir = Join-Path $env:LOCALAPPDATA 'TrafficMonitorWakeRestart'
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Start-Process powershell.exe -Verb RunAs -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    exit 0
}
Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
Remove-Item $InstallDir -Recurse -Force
Write-Host '已卸载：计划任务和重启脚本都删掉了，TrafficMonitor 本身不受影响。'
Read-Host '按回车退出'
