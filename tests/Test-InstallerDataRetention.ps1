$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$fixtureRoot=Join-Path $root ('build\tests\upgrade-retention-'+[guid]::NewGuid().ToString('N'))
$dataRoot=Join-Path $fixtureRoot 'data';$backupRoot=Join-Path $fixtureRoot 'backup'
New-Item -ItemType Directory -Path $dataRoot,$backupRoot -Force|Out-Null
$retained=@('MobileTls\identity.json','MobileTls\authority.cer','timer-alarm.json','timer-alarm-custom.mp3','Recordings\session.csv','Reports\report.html')
$hashes=@{}
foreach($name in $retained){
    $path=Join-Path $dataRoot $name
    New-Item -ItemType Directory -Path (Split-Path -Parent $path) -Force|Out-Null
    [IO.File]::WriteAllText($path,('fixture only: '+$name))
    $hashes[$name]=(Get-FileHash -LiteralPath $path).Hash
}
$source=Get-Content (Join-Path $root 'installer\Install-AlienGamerMode.ps1') -Raw
$cleanup=[regex]::Match($source,'(?s)        foreach\(\$generatedPath in @\(.*?\)\)\{Remove-Item -LiteralPath \$generatedPath.*?\}')
if(-not$cleanup.Success){throw 'Installer cleanup boundary changed; review required.'}
# Validate every recursive-delete target before executing the real cleanup block.
$targets=[regex]::Matches($cleanup.Value,'Join-Path \$dataRoot ''([^'']+)''')
if($targets.Count-ne6){throw 'Unexpected cleanup targets.'}
$prefix=[IO.Path]::GetFullPath($dataRoot)+[IO.Path]::DirectorySeparatorChar
foreach($target in $targets){
    $path=[IO.Path]::GetFullPath((Join-Path $dataRoot $target.Groups[1].Value))
    if(-not$path.StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)){throw 'Cleanup target escaped test data.'}
    [IO.File]::WriteAllText($path,'generated fixture')
}
Invoke-Expression $cleanup.Value
$timerPath=Join-Path $dataRoot 'session-timer-shared.txt'
[IO.File]::WriteAllText($timerPath,'fixture countdown')
$timerBlock=[regex]::Match($source,'(?s)    if \(Test-Path -LiteralPath \$dataRoot\) \{\s*\$timerStates=.*?(?=    # Conserva la selecci)')
if(-not$timerBlock.Success){throw 'Timer reset boundary changed; review required.'}
# Both roots and the only matching timer are explicit children of our fixture.
foreach($path in @($dataRoot,$backupRoot,$timerPath)){
    if(-not[IO.Path]::GetFullPath($path).StartsWith(([IO.Path]::GetFullPath($fixtureRoot)+'\'),[StringComparison]::OrdinalIgnoreCase)){throw 'Invalid fixture root.'}
}
Invoke-Expression $timerBlock.Value
if(Test-Path -LiteralPath $timerPath){throw 'Installer did not reset the fixture timer.'}
$backup=Join-Path $backupRoot 'Temporizadores-Anteriores\session-timer-shared.txt'
if([IO.File]::ReadAllText($backup)-ne'fixture countdown'){throw 'Timer reset lost its backup.'}
foreach($name in $retained){if((Get-FileHash -LiteralPath (Join-Path $dataRoot $name)).Hash-ne$hashes[$name]){throw ('Upgrade changed retained file: '+$name)}}
foreach($target in $targets){if(Test-Path -LiteralPath (Join-Path $dataRoot $target.Groups[1].Value)){throw 'Generated file was not cleaned.'}}
'PASS: actual installer cleanup preserves TLS identity/public certificate, alarm preferences/custom sound, recordings and reports; timer reset has backup. Fixture only, no system install.'
