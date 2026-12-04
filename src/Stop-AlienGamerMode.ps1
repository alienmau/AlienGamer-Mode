param(
    [switch]$Quiet,
    [string]$StateDirectory,
    [switch]$SkipExternalProcesses
)

$ErrorActionPreference = 'SilentlyContinue'
Import-Module (Join-Path $PSScriptRoot 'AlienGamer.Process.psm1') -Force
$dataRoot = if ($StateDirectory) { $StateDirectory } else { Join-Path $env:LOCALAPPDATA 'AlienGamerMode' }
$statePath = Join-Path $dataRoot 'agent-state.json'
$stopRequestPath = Join-Path $dataRoot 'stop-monitor.request.json'
if (-not (Test-Path -LiteralPath $dataRoot)) {
    New-Item -ItemType Directory -Path $dataRoot -Force | Out-Null
}
if (!$SkipExternalProcesses) {
    Disable-AGRainmeterViews $dataRoot
    [void](Stop-AGRecorderWorker $PSScriptRoot $dataRoot)
    [void](Stop-AGRecorderWorker $PSScriptRoot $dataRoot -Buffer)
}
if (!(Stop-AGBridge $PSScriptRoot $dataRoot)) { throw 'The AlienGamer bridge did not exit.' }
if (!$SkipExternalProcesses) {
    if (!(Stop-AGSensorTask $PSScriptRoot $dataRoot)) { throw 'The owned sensor task did not exit.' }
}

[ordered]@{
    active = $false
    stoppedAt = (Get-Date).ToString('o')
    stopMode = 'fallback'
} | ConvertTo-Json | Set-Content -LiteralPath $statePath -Encoding UTF8
Remove-Item -LiteralPath $stopRequestPath -Force -ErrorAction SilentlyContinue

if (-not $Quiet) { Write-Output 'AlienGamer Mode detenido.' }
