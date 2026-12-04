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
$source=Get-Content (Join-Path $root 'installer\Install-AlienGamerMode.ps1') -Raw -Encoding UTF8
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

# Exercise the real maintenance entry point with a running sensor that cannot share memory.
$parseErrors = $null
$installerAst = [Management.Automation.Language.Parser]::ParseInput($source, [ref]$null, [ref]$parseErrors)
if ($parseErrors.Count) { throw ('Could not parse installer for the HWiNFO preflight regression: '+(($parseErrors | ForEach-Object { "$($_.Extent.StartLineNumber): $($_.Message)" }) -join ', ')) }
foreach ($name in 'Get-ReusableHWiNFO','Backup-And-RemovePreviousEditions') {
    $definition = $installerAst.Find({param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $name}, $true)
    if (!$definition) { throw "Missing installer function: $name" }
    . ([scriptblock]::Create($definition.Extent.Text))
}
$installRoot = Join-Path $fixtureRoot 'old-installation'
New-Item -ItemType Directory -Path $installRoot | Out-Null
$marker = Join-Path $installRoot 'product-version.txt'
[IO.File]::WriteAllText($marker, '1.9.4')
function Get-Process { [CmdletBinding()]param([string]$Name) if ($Name -eq 'HWiNFO64') { [pscustomobject]@{Name=$Name} } }
function Wait-AGSensorMemory([int]$TimeoutMs) { return $false }
function T([string]$Key) { return $Key }
function Get-RainmeterSkinRoot { return (Join-Path $fixtureRoot 'skins') }
function Get-ScheduledTask { throw 'Installer reached scheduler before checking memory.' }
function Stop-AGInstallationWorkers { throw 'Installer attempted to stop workers before checking memory.' }
$reason = try { Backup-And-RemovePreviousEditions | Out-Null; 'unexpected success' } catch { $_.Exception.Message }
if ($reason -ne 'installer.externalSensorMemory' -or ![IO.File]::Exists($marker) -or [IO.File]::ReadAllText($marker) -ne '1.9.4') {
    throw "HWiNFO preflight failed to protect the existing installation ($reason)."
}
'PASS: running HWiNFO without shared memory blocks maintenance before the scheduler or installed files are touched.'
