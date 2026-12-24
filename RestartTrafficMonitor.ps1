# TrafficMonitor 唤醒自动重启 v1.7
# 由计划任务在系统从休眠/睡眠唤醒、或解锁登录时调用。
# 作用：重启 TrafficMonitor，让它重新嵌回任务栏显示。
$ErrorActionPreference = 'SilentlyContinue'
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$logFile = Join-Path $dir 'log.txt'
function Write-Log($msg) {
    $line = '{0} {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg
    Add-Content -Path $logFile -Value $line -Encoding UTF8
}

# 互斥锁：唤醒和解锁两个触发器可能同一秒同时启动两个脚本，
# 90 秒时间戳防重复在这种并发下会双双通过（2026-12-24 日志实证：
# 同一秒两条“已重启”）。抢不到锁的实例直接退出。
$mutex = New-Object System.Threading.Mutex($false, 'Global\TrafficMonitorWakeRestart')
if (-not $mutex.WaitOne(0)) { exit 0 }

# 防重复：唤醒事件和解锁事件会先后触发，90 秒内只重启一次
$stampFile = Join-Path $dir 'last-run.txt'
if (Test-Path $stampFile) {
    try {
        $last = [datetime]::Parse((Get-Content $stampFile -Raw).Trim())
        if (((Get-Date) - $last).TotalSeconds -lt 90) { exit 0 }
    } catch {}
}
(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') | Set-Content -Path $stampFile -Encoding UTF8

# 等任务栏和 Explorer 稳定下来再重启，太早嵌不进去，
# 而且托盘区位置没读准时窗口会偏左、右边空一大截（v1.0 实测）。
Start-Sleep -Seconds 10

$exe = $null
$proc = Get-Process -Name 'TrafficMonitor' -ErrorAction SilentlyContinue | Select-Object -First 1
if ($proc -and $proc.Path) { $exe = $proc.Path }
if (-not $exe) {
    $cfg = Join-Path $dir 'config.txt'
    if (Test-Path $cfg) { $exe = (Get-Content $cfg -Raw).Trim() }
}
if (-not $exe -or -not (Test-Path $exe)) {
    Write-Log '找不到 TrafficMonitor.exe 路径，跳过。'
    exit 0
}
$exe | Set-Content -Path (Join-Path $dir 'config.txt') -Encoding UTF8

Get-Process -Name 'TrafficMonitor' -ErrorAction SilentlyContinue | Stop-Process -Force
$deadline = (Get-Date).AddSeconds(10)
while ((Get-Process -Name 'TrafficMonitor' -ErrorAction SilentlyContinue) -and (Get-Date) -lt $deadline) {
    Start-Sleep -Milliseconds 300
}
if (Get-Process -Name 'TrafficMonitor' -ErrorAction SilentlyContinue) {
    Write-Log '旧 TrafficMonitor 进程未能结束，为避免“已经有一个在运行”提示，本次不启动新进程。'
    exit 0
}
# 进程退出后互斥锁可能还没释放，立刻启动会误报 already running，多等 3 秒
Start-Sleep -Seconds 3
if (Get-Process -Name 'TrafficMonitor' -ErrorAction SilentlyContinue) {
    Write-Log '等待期间 TrafficMonitor 已自行启动（可能是它自己的开机自启），本次不再重复启动。'
    exit 0
}
Start-Process -FilePath $exe -WorkingDirectory (Split-Path -Parent $exe)
Write-Log "已重启 TrafficMonitor：$exe"

# 校准位置：StartAllBack 经典任务栏下，TrafficMonitor 重启后
# 有时读不准托盘区位置，窗口偏左、右边空一大截（v1.0/v1.1 实测，
# 补重启治不好；v1.2 开关 TaskbarDa 注册表被 StartAllBack 拒绝写入，
# 也无效）。实测托盘图标增减能触发它重新定位：临时显示一个托盘
# 图标 4 秒再撤掉，空截随之消失（2026-12-22 实机验证）。
Start-Sleep -Seconds 5
try {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    $icon = New-Object System.Windows.Forms.NotifyIcon
    $icon.Icon = [System.Drawing.SystemIcons]::Information
    $icon.Text = 'TrafficMonitor position refresh'
    $icon.Visible = $true
    Start-Sleep -Seconds 4
    $icon.Visible = $false
    $icon.Dispose()
    Write-Log '已临时显示托盘图标刷新任务栏校准位置。'
} catch {
    Write-Log "刷新任务栏失败：$($_.Exception.Message)"
}
