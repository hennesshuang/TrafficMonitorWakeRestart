' TrafficMonitor wake restart v1.5 hidden launcher
' Runs the PowerShell restart script with no console window at all.
Set shell = CreateObject("Wscript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
cmd = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File " & Chr(34) & dir & "\RestartTrafficMonitor.ps1" & Chr(34)
shell.Run cmd, 0, False
