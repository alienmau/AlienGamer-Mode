param(
    [ValidateSet('Restart','ResumeAgent','Inspect','InspectEditor','VerifyHttps','VerifyQr')][string]$Action='Inspect',
    [Parameter(Mandatory)][string]$ResultPath
)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$identity=[Security.Principal.WindowsIdentity]::GetCurrent()
if(([Security.Principal.WindowsPrincipal]::new($identity)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){
    throw 'Run this launcher from the normal desktop user, not an elevated updater.'
}
$ResultPath=[IO.Path]::GetFullPath($ResultPath)
if(Test-Path -LiteralPath $ResultPath){throw 'Use a fresh result path to avoid accepting stale diagnostic evidence.'}
$script= switch($Action){
    'Restart' {Join-Path $PSScriptRoot 'Restart-UserMobileBridge.ps1'}
    'ResumeAgent' {Join-Path $PSScriptRoot 'Restart-UserAgent.ps1'}
    'Inspect' {Join-Path $PSScriptRoot 'Read-UserMobileState.ps1'}
    'InspectEditor' {Join-Path $PSScriptRoot 'Read-EditorFailure.ps1'}
    'VerifyHttps' {Join-Path $root 'tests\Test-InstalledMobileReadOnly.ps1'}
    'VerifyQr' {'C:\ProgramData\AlienGamerMode\App\Show-AlienGamerLayoutEditor.ps1'}
}
if(-not(Test-Path -LiteralPath $script)){throw 'Required recovery/probe script is missing.'}
$arguments='-NoProfile -STA -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File "'+$script+'"'
if($Action-eq'VerifyQr'){
    $state=Join-Path $env:LOCALAPPDATA 'AlienGamerMode'
    $arguments+=' -ConfigPath "'+(Join-Path $state 'AlienGamerMode.json')+'" -DiscoveryPath "'+(Join-Path $state 'discovery.json')+'" -MobileProbeResultPath "'+$ResultPath+'"'
}else{$arguments+=' -ResultPath "'+$ResultPath+'"'}
$scheduler=New-Object -ComObject Schedule.Service;$scheduler.Connect();$folder=$scheduler.GetFolder('\')
$definition=$scheduler.NewTask(0)
$definition.RegistrationInfo.Description='Temporary AlienGamer recovery/probe in the desktop user context. No startup trigger.'
$definition.Principal.UserId=$identity.Name;$definition.Principal.LogonType=3;$definition.Principal.RunLevel=0
$definition.Settings.Compatibility=2;$definition.Settings.Hidden=$true;$definition.Settings.AllowDemandStart=$true
$definition.Settings.ExecutionTimeLimit='PT0S';$definition.Settings.DisallowStartIfOnBatteries=$false;$definition.Settings.StopIfGoingOnBatteries=$false
$exec=$definition.Actions.Create(0);$exec.Path='C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe';$exec.Arguments=$arguments
$name='AlienGamerMode-UserContext-'+[guid]::NewGuid().ToString('N')
$registered=$false
try{
    $task=$folder.RegisterTaskDefinition($name,$definition,6,$null,$null,3,$null);$registered=$true;$task.Run($null)|Out-Null
    $deadline=(Get-Date).AddSeconds(30)
    do{Start-Sleep -Milliseconds 200;$finished=(Test-Path -LiteralPath $ResultPath)-and$folder.GetTask($name).State-ne4}while(-not$finished-and(Get-Date)-lt$deadline)
    if(-not$finished){throw 'Desktop-context probe did not finish. Do not fall back to a tool-context service launch.'}
    $result=Get-Content -LiteralPath $ResultPath -Raw|ConvertFrom-Json
    $ok=switch($Action){'Restart' {$result.ok};'ResumeAgent' {$result.ok};'Inspect' {$result.ok};'InspectEditor' {$null-ne$result.logs};'VerifyHttps' {$result.httpsResponds};'VerifyQr' {$result.qrVisible-and$result.urlPresent}}
    if(-not$ok){throw ('Desktop-context action failed: '+$result.error)}
    [pscustomobject]@{action=$Action;passed=$true;resultPath=$ResultPath}|ConvertTo-Json
}finally{
    # Remove only our finished no-trigger task. Never Stop a task that might
    # own the recovered bridge while reporting an uncertain timeout.
    if($registered-and$folder.GetTask($name).State-ne4){$folder.DeleteTask($name,0)}
}
