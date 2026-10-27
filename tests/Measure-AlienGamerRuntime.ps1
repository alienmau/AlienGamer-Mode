param(
    [ValidateRange(10,86400)][int]$DurationSeconds=60,
    [ValidateRange(1,60)][int]$IntervalSeconds=5,
    [string]$OutputDirectory=(Join-Path (Split-Path -Parent $PSScriptRoot) ('build\measurements\'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,8)))
)
$ErrorActionPreference='Stop'
# Observation only: no sensor inventory, HTTP requests, audio, restart or settings changes.
# Only roles and process IDs are persisted, never full command lines or QR URLs.
$roles=@{}
foreach($p in @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe' OR Name='pwsh.exe' OR Name='AlienGamerProcessHost.exe' OR Name='AlienGamerSensorHost.exe' OR Name='HWiNFO64.exe' OR Name='Rainmeter.exe'")){
    # Match actual -File launches, not a shell command discussing these files.
    $commandLine=[string]$p.CommandLine
    if($commandLine-match '(?i)(?:^|\s)"?-(?:Command|EncodedCommand)"?(?:\s|$)'){continue}
    $role=switch -Regex ($commandLine){
        '(?i)(?:^|\s)"?-File"?\s+"?[^"\r\n]*[\\/]AlienGamerModeAgent\.ps1(?:"|\s|$)' {'Agent';break}
        '(?i)(?:^|\s)"?-File"?\s+"?[^"\r\n]*[\\/]AlienGamerBridge\.ps1(?:"|\s|$)' {'Bridge';break}
        '(?i)(?:^|\s)"?-File"?\s+"?[^"\r\n]*[\\/]AlienGamerEventRecorder\.ps1(?:"|\s|$)' {'Recorder';break}
        default {if($p.Name-in@('AlienGamerProcessHost.exe','AlienGamerSensorHost.exe','HWiNFO64.exe','Rainmeter.exe')){$p.Name}}
    }
    if($role){$roles[[int]$p.ProcessId]=[string]$role}
}
if(-not$roles.Count){throw 'No active AlienGamer/HWiNFO/Rainmeter processes found; nothing was changed.'}
function Get-PoolSample {
    try{$m=Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory;return [pscustomobject]@{pagedBytes=[long]$m.PoolPagedBytes;nonpagedBytes=[long]$m.PoolNonpagedBytes}}catch{return $null}
}
$poolBefore=Get-PoolSample
$rows=New-Object 'System.Collections.Generic.List[object]'
$previous=@{};$clock=[Diagnostics.Stopwatch]::StartNew()
do{
    $elapsed=$clock.Elapsed.TotalSeconds
    foreach($processId in @($roles.Keys)){
        $p=Get-Process -Id $processId -ErrorAction SilentlyContinue
        if(-not$p){continue}
        try{
            $cpu=$p.TotalProcessorTime.TotalSeconds;$cpuPercent=$null
            if($previous.ContainsKey($processId)){
                $seconds=$elapsed-$previous[$processId].time
                if($seconds-gt0){$cpuPercent=[Math]::Round(100*($cpu-$previous[$processId].cpu)/$seconds/[Environment]::ProcessorCount,3)}
            }
            $previous[$processId]=@{time=$elapsed;cpu=$cpu}
            $rows.Add([pscustomobject]@{elapsedSeconds=[Math]::Round($elapsed,2);processId=$processId;role=$roles[$processId];workingSetBytes=$p.WorkingSet64;privateBytes=$p.PrivateMemorySize64;handles=$p.HandleCount;threads=$p.Threads.Count;cpuPercent=$cpuPercent})
        }catch{}finally{if($p){$p.Dispose()}}
    }
    $remaining=$DurationSeconds-$clock.Elapsed.TotalSeconds
    if($remaining-le0){break}
    Start-Sleep -Milliseconds ([int](1000*[Math]::Min($IntervalSeconds,$remaining)))
}while($true)
$clock.Stop();$poolAfter=Get-PoolSample
$summary=@(foreach($group in @($rows|Group-Object processId)){
    $first=$group.Group[0];$last=$group.Group[-1]
    [pscustomobject]@{processId=$first.processId;role=$first.role;samples=$group.Count;workingSetStartMB=[Math]::Round($first.workingSetBytes/1MB,2);workingSetEndMB=[Math]::Round($last.workingSetBytes/1MB,2);privateStartMB=[Math]::Round($first.privateBytes/1MB,2);privateEndMB=[Math]::Round($last.privateBytes/1MB,2);handleDelta=$last.handles-$first.handles;threadDelta=$last.threads-$first.threads;averageCpuPercent=($group.Group|Where-Object {$null-ne$_.cpuPercent}|Measure-Object cpuPercent -Average).Average}
})
New-Item -ItemType Directory -Path $OutputDirectory -Force|Out-Null
$rows|Export-Csv -LiteralPath (Join-Path $OutputDirectory 'samples.csv') -NoTypeInformation -Encoding UTF8
$report=[pscustomobject]@{capturedAt=[DateTimeOffset]::Now.ToString('o');durationSeconds=[Math]::Round($clock.Elapsed.TotalSeconds,2);processes=$summary;poolBefore=$poolBefore;poolAfter=$poolAfter;limitations=@('Observational snapshot, not an A/B baseline or proof of a leak.','Only processes present at the start are tracked. Exited processes are not restarted.','CPU is normalized to all logical processors. Windows shared/kernel memory is separate.','Sensor latency and inventory query rate are not measured. No HWiNFO shared memory is read.')}
$report|ConvertTo-Json -Depth 6|Set-Content -LiteralPath (Join-Path $OutputDirectory 'summary.json') -Encoding UTF8
$report|ConvertTo-Json -Depth 6
Write-Output ('Report: '+$OutputDirectory)
