$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$directory=Join-Path $root ('build\tests\measurement-'+[guid]::NewGuid().ToString('N'))
# Exercise the sampler against this test process, not the user's application.
function Get-CimInstance {
    param($ClassName,$Filter)
    if($Filter){return [pscustomobject]@{ProcessId=$PID;Name='powershell.exe';CommandLine='powershell.exe -File "C:\fixture\AlienGamerBridge.ps1"'}}
    return [pscustomobject]@{PoolPagedBytes=123;PoolNonpagedBytes=456}
}
& (Join-Path $PSScriptRoot 'Measure-AlienGamerRuntime.ps1') -DurationSeconds 10 -IntervalSeconds 5 -OutputDirectory $directory|Out-Null
$report=Get-Content (Join-Path $directory 'summary.json') -Raw|ConvertFrom-Json
if($report.processes.Count-ne1-or$report.processes[0].processId-ne$PID-or$report.processes[0].samples-lt3){throw 'Sampler failed to track the fixture process.'}
if($report.poolBefore.pagedBytes-ne123-or$report.poolAfter.nonpagedBytes-ne456){throw 'Pool accounting failed.'}
$raw=Get-Content (Join-Path $directory 'samples.csv') -Raw
if($raw-match'CommandLine|fixture AlienGamerBridge'){throw 'Sampler leaked command lines.'}
if($report.processes[0].averageCpuPercent-lt0){throw 'Negative CPU accounting.'}
'PASS: observation-only sampler, process/pool accounting and no command-line persistence.'
