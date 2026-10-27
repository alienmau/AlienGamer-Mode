$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$runner=Get-Content (Join-Path $root 'installer\Invoke-DesktopMobileRecovery.ps1') -Raw
$restart=Get-Content (Join-Path $root 'installer\Restart-UserMobileBridge.ps1') -Raw
$updater=Get-Content (Join-Path $root 'installer\Update-Maintenance.ps1') -Raw
foreach($file in @('Invoke-DesktopMobileRecovery.ps1','Restart-UserMobileBridge.ps1','Read-UserMobileState.ps1','Update-Maintenance.ps1')){
    $errors=$null;[Management.Automation.Language.Parser]::ParseFile((Join-Path $root ('installer\'+$file)),[ref]$null,[ref]$errors)|Out-Null
    if($errors.Count){throw ('Recovery parse errors: '+$file)}
}
if($runner-notmatch 'Principal.RunLevel=0'-or$runner-notmatch 'Principal.LogonType=3'-or$runner-notmatch 'Use a fresh result path'-or$runner-notmatch 'DeleteTask\(\$name,0\)'){throw 'Desktop-context isolation/stale-proof/task cleanup regressed.'}
if($restart-notmatch 'candidate.CommandLine-notmatch\$pattern'-or$restart-notmatch 'CreationDate'-or$restart-match 'Stop-Process -Name|Stop-ScheduledTask|New-SelfSignedCertificate'){throw 'Recovery stops unrelated processes or changes certificate trust.'}
if($updater-notmatch 'restartViaDesktopUserRequired=\$true'){throw 'Updater can silently request a tool-context restart.'}
$result=Join-Path $root ('build\tests\desktop-context-'+[guid]::NewGuid().ToString('N')+'.json')
New-Item -ItemType Directory -Path (Split-Path -Parent $result) -Force|Out-Null
# No restart or settings changes: test the actual limited desktop-user probe.
& (Join-Path $root 'installer\Invoke-DesktopMobileRecovery.ps1') -Action Inspect -ResultPath $result|Out-Null
$proof=Get-Content $result -Raw|ConvertFrom-Json
if(-not$proof.ok-or-not$proof.endpointMatches){throw 'Desktop user cannot see the matching current endpoint.'}
$rejected=$false;try{& (Join-Path $root 'installer\Invoke-DesktopMobileRecovery.ps1') -Action Inspect -ResultPath $result|Out-Null}catch{$rejected=$true}
if(-not$rejected){throw 'Stale result path was accepted.'}
'PASS: desktop-user context, current matching endpoint, stale-proof rejection, limited-token task cleanup and restart safeguards.'
