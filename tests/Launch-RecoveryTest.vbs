Option Explicit
Dim shell, fso, appRoot, ps, launch
Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
appRoot = fso.GetParentFolderName(WScript.ScriptFullName)
If Not fso.FileExists(appRoot & "\recovery-test.ini") Then WScript.Quit 1
ps = shell.ExpandEnvironmentStrings("%SystemRoot%") & "\System32\WindowsPowerShell\v1.0\powershell.exe"
launch = """" & ps & """ -NoProfile -STA -NonInteractive -ExecutionPolicy Bypass -File """ & appRoot & "\Launch-RecoveryTest.ps1"""
shell.Run launch, 0, False
