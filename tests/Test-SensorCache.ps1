$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$ast=[Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'src\AlienGamerBridge.ps1'),[ref]$null,[ref]$null)
foreach($name in @('Get-ReadingValue','Get-VramValueMB','Limit-Reading','Copy-AGSensorStatus','Get-AlienGamerStatus')){
    $node=$ast.Find({param($n)$n-is[Management.Automation.Language.FunctionDefinitionAst]-and$n.Name-eq$name},$true)
    Invoke-Expression $node.Extent.Text
}
$profile=[pscustomobject]@{unavailableValue=-1;cores=@();mappings=[pscustomobject]@{cpuUsage=[pscustomobject]@{available=$true;key='fixture'}}}
$script:sensorSampleClock=[Diagnostics.Stopwatch]::StartNew();$script:sensorCachedStatus=$null;$script:reads=0;$script:fail=$false
function Get-HWiNFOInventory {$script:reads++;if($script:fail){throw 'fixture unavailable'};return [pscustomobject]@{Key='fixture';Value=25}}
$first=Get-AlienGamerStatus
$first['modules']=@('timer');$first['timer']=@{status='running'}
for($i=0;$i-lt10;$i++){
    $next=Get-AlienGamerStatus
    if($next.Contains('modules')-or$next.Contains('timer')-or$next.cpuUsage-ne25-or$next.timestamp-ne$first.timestamp){throw 'Cache leaked client fields or changed sampling timestamp.'}
}
if($script:reads-ne1){throw 'Concurrent consumer requests were not coalesced.'}
$script:fail=$true;Start-Sleep -Milliseconds 1100
$missing=Get-AlienGamerStatus
if($missing.source-ne'Unavailable'-or$missing.cpuUsage-ne-1-or$script:reads-ne2){throw 'Cache concealed loss of sensors.'}
$script:fail=$false;Start-Sleep -Milliseconds 1100
$recovered=Get-AlienGamerStatus
if($recovered.cpuUsage-ne25-or$script:reads-ne3){throw 'Cache did not recover sensors.'}
'PASS: one-second bounded snapshot, preserved sample timestamp, no client-field pollution, missing-sensor and recovery behavior.'
