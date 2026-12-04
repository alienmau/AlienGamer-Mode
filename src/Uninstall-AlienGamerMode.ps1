param([switch]$RemoveUserConfiguration)

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    if ($RemoveUserConfiguration) { $arguments += ' -RemoveUserConfiguration' }
    Start-Process powershell.exe -Verb RunAs -ArgumentList $arguments
    exit
}

$ErrorActionPreference = 'SilentlyContinue'
$dataRoot = Join-Path $env:LOCALAPPDATA 'AlienGamerMode'
$appRoot = Join-Path $env:ProgramData 'AlienGamerMode\App'
$legacyAppRoot = Join-Path $dataRoot 'App'
Import-Module (Join-Path $PSScriptRoot 'AlienGamer.Process.psm1') -Force -ErrorAction Stop
Stop-AGInstallationWorkers $appRoot $dataRoot
if (!(Stop-AGSensorTask $appRoot $dataRoot)) { throw 'The owned sensor task did not exit. Uninstall was paused.' }
if (Get-AGSensorTask $appRoot) {
    Unregister-ScheduledTask -TaskName 'AlienGamerMode-HWiNFO' -TaskPath '\' -Confirm:$false -ErrorAction Stop
}
Disable-AGRainmeterViews $dataRoot
Get-NetFirewallRule -DisplayName 'AlienGamer Mode Mobile LAN' | Remove-NetFirewallRule
$desktopLink = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Activar AlienGamer Mode.lnk'
$startFolder = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\AlienGamer Mode'
$startupLink = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup\AlienGamer Mode.lnk'
Remove-Item $desktopLink,$startupLink -Force
Remove-Item $startFolder -Recurse -Force
$rainmeterIni = Join-Path $env:APPDATA 'Rainmeter\Rainmeter.ini'
$skinRoot = $null
if (Test-Path $rainmeterIni) {
    $skinLine = Get-Content $rainmeterIni | Where-Object { $_ -like 'SkinPath=*' } | Select-Object -First 1
    if ($skinLine) { $skinRoot = $skinLine.Substring(9).TrimEnd('\') }
}
if (-not $skinRoot) { $skinRoot = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Rainmeter\Skins' }
$skinPath = Join-Path $skinRoot 'AlienGamerMode'
if (Test-Path $skinPath) { Remove-Item $skinPath -Recurse -Force }
Remove-Item $appRoot,$legacyAppRoot -Recurse -Force
if ($RemoveUserConfiguration) { Remove-Item $dataRoot -Recurse -Force }
