# TrafficMonitor 唤醒自动重启 v1.8 安装
$ErrorActionPreference = 'Stop'
$TaskName = 'TrafficMonitor Wake Restart'
$InstallDir = Join-Path $env:LOCALAPPDATA 'TrafficMonitorWakeRestart'

# 需要管理员权限：计划任务以最高权限运行，才能重启以管理员身份运行的
# TrafficMonitor 标准版（带温度监控的版本需要管理员权限）。
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host '需要管理员权限，正在请求提升（会弹 UAC，点“是”）...'
    Start-Process powershell.exe -Verb RunAs -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    exit 0
}

Write-Host '=== TrafficMonitor 唤醒自动重启 v1.8 安装 ==='
Write-Host ''

# 1. 找 TrafficMonitor.exe：优先正在运行的进程
$exe = $null
$proc = Get-Process -Name 'TrafficMonitor' -ErrorAction SilentlyContinue | Select-Object -First 1
if ($proc -and $proc.Path) { $exe = $proc.Path }
if (-not $exe) {
    Write-Host '没有检测到正在运行的 TrafficMonitor。'
    Write-Host '请先把 TrafficMonitor 打开（任务栏能看到它），再重新运行本安装。'
    Write-Host '或者在下面粘贴 TrafficMonitor.exe 的完整路径后回车：'
    $inputPath = Read-Host '路径'
    if ($inputPath) { $exe = $inputPath.Trim().Trim('"') }
}
if (-not $exe -or -not (Test-Path $exe)) {
    Write-Host '找不到 TrafficMonitor.exe，安装中止。先打开 TrafficMonitor 再重试。' -ForegroundColor Red
    Read-Host '按回车退出'
    exit 1
}
Write-Host "TrafficMonitor 路径：$exe"

# 2. 把重启脚本复制到固定位置，之后这个安装文件夹删掉也不影响
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
$srcDir = Split-Path -Parent $PSCommandPath
Copy-Item (Join-Path $srcDir 'RestartTrafficMonitor.ps1') (Join-Path $InstallDir 'RestartTrafficMonitor.ps1') -Force
Copy-Item (Join-Path $srcDir 'launcher.vbs') (Join-Path $InstallDir 'launcher.vbs') -Force
$exe | Set-Content -Path (Join-Path $InstallDir 'config.txt') -Encoding UTF8
Write-Host "重启脚本已放到：$InstallDir"

# 3. 注册计划任务：唤醒 + 解锁 + 登录三触发（v1.8 加登录，重启后也能自动拉起）
# 用 wscript 隐藏启动，避免 Win11 默认终端下 PowerShell 弹出空控制台窗口（v1.3 实测）
$action = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument (
    '//B "' + (Join-Path $InstallDir 'launcher.vbs') + '"')

$triggerClass = Get-CimClass -ClassName 'MSFT_TaskEventTrigger' -Namespace 'Root/Microsoft/Windows/TaskScheduler'
$wakeTrigger = New-CimInstance -CimClass $triggerClass -ClientOnly
$wakeTrigger.Enabled = $true
$wakeTrigger.Subscription = '<QueryList><Query Id="0" Path="System"><Select Path="System">*[System[Provider[@Name=''Microsoft-Windows-Power-Troubleshooter''] and EventID=1]]</Select></Query></QueryList>'

$sessionClass = Get-CimClass -ClassName 'MSFT_TaskSessionStateChangeTrigger' -Namespace 'Root/Microsoft/Windows/TaskScheduler'
$unlockTrigger = New-CimInstance -CimClass $sessionClass -ClientOnly
$unlockTrigger.Enabled = $true
$unlockTrigger.StateChange = 8
$unlockTrigger.UserId = $identity.Name

$logonTrigger = New-ScheduledTaskTrigger -AtLogOn -User $identity.Name

$settings = New-ScheduledTaskSettingsSet -MultipleInstances IgnoreNew `
    -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
    -ExecutionTimeLimit (New-TimeSpan -Minutes 2)
$taskPrincipal = New-ScheduledTaskPrincipal -UserId $identity.Name -LogonType Interactive -RunLevel Highest

Register-ScheduledTask -TaskName $TaskName -Action $action `
    -Trigger @($wakeTrigger, $unlockTrigger, $logonTrigger) -Settings $settings `
    -Principal $taskPrincipal -Force | Out-Null

$task = Get-ScheduledTask -TaskName $TaskName
Write-Host ''
Write-Host "计划任务已注册：$($task.TaskName)，状态 $($task.State)，触发器 $($task.Triggers.Count) 个（唤醒 + 解锁 + 登录）" -ForegroundColor Green
Write-Host '以后每次休眠/睡眠唤醒后约 10 秒重启一次，并临时显示一个托盘图标刷新任务栏校准位置。'
Write-Host ('日志在：' + (Join-Path $InstallDir 'log.txt'))
Write-Host ''
$test = Read-Host '现在立刻试运行一次重启吗？输入 y 回车试运行，直接回车跳过'
if ($test -eq 'y' -or $test -eq 'Y') {
    Start-ScheduledTask -TaskName $TaskName
    Write-Host '已触发，看任务栏 TrafficMonitor 是否闪一下重新出现。'
}
Read-Host '按回车退出'
