# TrafficMonitor Wake Restart / TrafficMonitor 唤醒自动重启

TrafficMonitor 有时在 Windows 睡眠/休眠唤醒后不在任务栏显示。本工具注册一个计划任务：系统唤醒或解锁登录时，自动重启 TrafficMonitor，并临时显示一个托盘图标刷新任务栏位置校准（StartAllBack 经典任务栏下重启后窗口会偏左留空截）。

TrafficMonitor sometimes disappears from the taskbar after Windows wakes from sleep/hibernate. This tool registers a scheduled task that restarts TrafficMonitor on wake/unlock and briefly shows a tray icon to refresh taskbar positioning (fixes the left-offset gap under StartAllBack's classic taskbar).

## 安装 / Install

1. 先打开 TrafficMonitor，确认任务栏能看到它，且设置里“显示任务栏窗口”已开启。
2. 双击 `安装.bat`，UAC 弹窗点“是”（标准版 TrafficMonitor 以管理员身份运行，重启它需要同等权限）。
3. 安装最后会问是否立刻试运行，输入 `y` 看任务栏是否闪一下重新出现。

## 卸载 / Uninstall

双击 `卸载.bat`，删除计划任务和脚本，不影响 TrafficMonitor 本身。

## 文件 / Files

| 文件 | 说明 |
|---|---|
| 安装.bat / 安装.ps1 | 注册计划任务 |
| RestartTrafficMonitor.ps1 | 唤醒时执行的重启脚本 |
| launcher.vbs | 无窗口启动（避免空控制台） |
| 卸载.bat / 卸载.ps1 | 删除计划任务和脚本 |

## 版本 / Changelog

- v1.8：加登录触发器，重启后自动启动
- v1.7：修复唤醒+解锁双触发器同秒启动两个脚本导致“already running”弹窗（启动器等待脚本跑完 + 互斥锁兜底）
- v1.6：杀旧进程后多等 3 秒再启动
- v1.5：旧进程未彻底退出时放弃启动
- v1.4：wscript 无窗口启动
- v1.3：托盘图标刷新校准位置
