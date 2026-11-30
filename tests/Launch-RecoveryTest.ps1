param([switch]$PassThru)
$ErrorActionPreference = 'Stop'
if (!(Test-Path -LiteralPath (Join-Path $PSScriptRoot 'recovery-test.ini') -PathType Leaf)) {
    throw 'Run only from the isolated recovery test installation.'
}
Import-Module (Join-Path $PSScriptRoot 'AlienGamer.Process.psm1') -Force
$ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$agent = Join-Path $PSScriptRoot 'AlienGamerModeAgent.ps1'
$options = '-NoProfile -STA -NonInteractive -ExecutionPolicy Bypass -File "'+$agent+'" -IsolatedRecovery'
$process = Start-AGHiddenProcess -FilePath $ps -ArgumentList $options -RedirectStandardError (Join-Path $PSScriptRoot 'recovery-test.stderr.txt') -PassThru
if ($PassThru) { return $process }
$process.Dispose()
