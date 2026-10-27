param([string]$BaselineDirectory,[ValidateRange(5,600)][int]$DurationSeconds=15)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$out=Join-Path $root ('build\tests\sensor-sampling-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $out|Out-Null
$results=@()
$phases=@('after');if($BaselineDirectory){$phases=@('before','after')}
foreach($phase in $phases){
    $phaseRoot=Join-Path $out $phase;$app=Join-Path $phaseRoot 'app';$state=Join-Path $phaseRoot 'state'
    New-Item -ItemType Directory -Path $app,$state -Force|Out-Null
    $source=if($phase-eq'before'){$BaselineDirectory}else{Join-Path $root 'src'}
    Copy-Item -Path (Join-Path $source '*') -Destination $app -Recurse
    Copy-Item (Join-Path $PSScriptRoot 'fixtures\security\CountingInventory.psm1') (Join-Path $app 'AlienGamer.HWiNFO.psm1') -Force
    $probe=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,0);$probe.Start();$port=$probe.LocalEndpoint.Port;$probe.Stop()
    $profile=Join-Path $state 'profile.json'
    @{bridgePort=$port;unavailableValue=-1;cores=@();mappings=@{cpuUsage=@{available=$true;key='fixture:cpu'}}}|ConvertTo-Json -Depth 6|Set-Content $profile -Encoding UTF8
    @{mobileView=@{enabled=$false}}|ConvertTo-Json -Depth 3|Set-Content (Join-Path $state 'AlienGamerMode.json') -Encoding UTF8
    $worker=$null
    try{
        $arguments='-NoProfile -ExecutionPolicy Bypass -File "'+(Join-Path $app 'AlienGamerBridge.ps1')+'" -ProfilePath "'+$profile+'" -StateDirectory "'+$state+'"'
        $worker=Start-Process 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' -WindowStyle Hidden -ArgumentList $arguments -RedirectStandardError (Join-Path $phaseRoot 'stderr.log') -PassThru
        $deadline=(Get-Date).AddSeconds(15)
        do{Start-Sleep -Milliseconds 100;$ready=Test-Path (Join-Path $state 'bridge.log')}while(-not$ready-and(Get-Date)-lt$deadline-and-not$worker.HasExited)
        if(-not$ready){throw 'Sampling fixture failed to start.'}
        $countFile=Join-Path $app 'inventory-count.txt'
        $health=Invoke-RestMethod "http://127.0.0.1:$port/health" -TimeoutSec 4
        if($phase-eq'after'-and(Test-Path $countFile)){throw 'Liveness queried HWiNFO.'}
        # Warm up startup/JIT before recording resource deltas.
        $warmup=[Diagnostics.Stopwatch]::StartNew()
        do{$sample=Invoke-RestMethod "http://127.0.0.1:$port/v2/status" -TimeoutSec 4;Start-Sleep -Milliseconds 100}while($warmup.Elapsed.TotalSeconds-lt3)
        $worker.Refresh();$startPrivate=$worker.PrivateMemorySize64;$startHandles=$worker.HandleCount;$startThreads=$worker.Threads.Count;$startCpu=$worker.TotalProcessorTime.TotalSeconds
        $startCount=[int](Get-Content $countFile -Raw)
        $clock=[Diagnostics.Stopwatch]::StartNew();$requests=0;$rows=@()
        do{
            $sample=Invoke-RestMethod "http://127.0.0.1:$port/v2/status" -TimeoutSec 4;$requests++
            if($sample.cpuUsage-ne25){throw 'Sensor mapping changed.'}
            $worker.Refresh()
            $rows+=,[pscustomobject]@{seconds=[Math]::Round($clock.Elapsed.TotalSeconds,2);privateBytes=$worker.PrivateMemorySize64;workingSetBytes=$worker.WorkingSet64;handles=$worker.HandleCount;threads=$worker.Threads.Count}
            Start-Sleep -Milliseconds 100
        }while($clock.Elapsed.TotalSeconds-lt$DurationSeconds)
        $worker.Refresh();$reads=[int](Get-Content $countFile -Raw)-$startCount
        if($phase-eq'after'-and$reads-gt([Math]::Ceiling($clock.Elapsed.TotalSeconds)+1)){throw 'Inventory sampling exceeded one per second.'}
        $results+=,[pscustomobject]@{phase=$phase;seconds=[Math]::Round($clock.Elapsed.TotalSeconds,2);requests=$requests;inventoryReads=$reads;privateStartMB=[Math]::Round($startPrivate/1MB,2);privateEndMB=[Math]::Round($worker.PrivateMemorySize64/1MB,2);handleDelta=$worker.HandleCount-$startHandles;threadDelta=$worker.Threads.Count-$startThreads;cpuSeconds=[Math]::Round($worker.TotalProcessorTime.TotalSeconds-$startCpu,3)}
        $rows|Export-Csv (Join-Path $phaseRoot 'samples.csv') -NoTypeInformation -Encoding UTF8
    }finally{if($worker){if(-not$worker.HasExited){$worker.Kill();$worker.WaitForExit()};$worker.Dispose()}}
}
$results|ConvertTo-Json -Depth 5|Set-Content (Join-Path $out 'summary.json') -Encoding UTF8
$results|ConvertTo-Json -Depth 5
Write-Output ('PASS: bounded shared inventory sampling, valid readings, sensor-free health. Synthetic short A/B, not proof of no production leak. Report: '+$out)
