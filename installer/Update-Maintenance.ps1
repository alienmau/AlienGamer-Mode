param([Parameter(Mandatory)][string]$ResultPath)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$installed='C:\ProgramData\AlienGamerMode\App';$product=Split-Path -Parent $installed
$backup=Join-Path $product ('UIBackups\maintenance-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,8))
$files=@('AlienGamer.HWiNFO.psm1','AlienGamer.TimerHttp.psm1','AlienGamerBridge.ps1','Show-AlienGamerLayoutEditor.ps1','mobile\index.html','AlienGamer.HttpSecurity.psm1','AlienGamer.InstallationSecurity.psm1')
$operations=[Collections.Generic.List[object]]::new();$aclBefore=@();$bridgeStopped=$false;$aclAttempted=$false
try{
    $principal=[Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
    if(-not$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){throw 'Administrator permission required.'}
    if(-not(Test-Path -LiteralPath (Join-Path $installed 'AlienGamerModeAgent.ps1'))){throw 'Installed application not found.'}
    foreach($file in $files){
        $source=Join-Path $root ('src\'+$file)
        if(-not(Test-Path -LiteralPath $source)){throw ('Missing source: '+$file)}
        if($file-match'\.ps[m1]*$'){
            $errors=$null;[Management.Automation.Language.Parser]::ParseFile($source,[ref]$null,[ref]$errors)|Out-Null
            if($errors.Count){throw ('Source parse error: '+$file)}
        }
    }
    # Refuse reparse points before copying files or applying elevated permissions.
    $items=@(Get-Item -LiteralPath $product -Force)+@(Get-ChildItem -LiteralPath $product -Recurse -Force)
    foreach($item in $items){if(($item.Attributes-band[IO.FileAttributes]::ReparsePoint)-ne0){throw 'Reparse point in installation tree.'}}
    New-Item -ItemType Directory -Path $backup -Force|Out-Null
    foreach($file in $files){
        $destination=Join-Path $installed $file;$prior=Join-Path $backup $file;$existed=Test-Path -LiteralPath $destination
        if($existed){New-Item -ItemType Directory -Path (Split-Path -Parent $prior) -Force|Out-Null;Copy-Item -LiteralPath $destination -Destination $prior}
        $operations.Add([pscustomobject]@{destination=$destination;prior=$prior;existed=$existed;source=(Join-Path $root ('src\'+$file))})
    }
    $items=@(Get-Item -LiteralPath $product -Force)+@(Get-ChildItem -LiteralPath $product -Recurse -Force)
    $aclBefore=@(foreach($item in $items){[pscustomobject]@{path=$item.FullName;directory=$item.PSIsContainer;sddl=(Get-Acl -LiteralPath $item.FullName).Sddl}})
    $aclBefore|ConvertTo-Json -Depth 4|Set-Content -LiteralPath ($ResultPath+'.acl-before.json') -Encoding UTF8
    # Stop only the identified installed bridge, not arbitrary stale PID files.
    $bridgeScript=Join-Path $installed 'AlienGamerBridge.ps1'
    $pattern='(?:^|\s)"?-File"?\s+"?'+[regex]::Escape($bridgeScript)+'(?:"|\s|$)'
    foreach($candidate in @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'"|Where-Object {$_.CommandLine-match$pattern})){
        $process=Get-Process -Id $candidate.ProcessId -ErrorAction Stop
        # CIM truncates sub-microsecond file-time precision; allow that rounding,
        # not a different process start time after PID reuse.
        try{if([Math]::Abs(($process.StartTime.ToUniversalTime()-$candidate.CreationDate.ToUniversalTime()).TotalMilliseconds)-gt1){throw 'Bridge identity changed.'};$process.Kill();$process.WaitForExit(5000)|Out-Null;$bridgeStopped=$true}finally{$process.Dispose()}
    }
    foreach($operation in $operations){Copy-Item -LiteralPath $operation.source -Destination $operation.destination -Force}
    foreach($operation in $operations){if((Get-FileHash $operation.source).Hash-ne(Get-FileHash $operation.destination).Hash){throw 'Installed file hash mismatch.'}}
    Import-Module (Join-Path $installed 'AlienGamer.InstallationSecurity.psm1') -Force
    $aclAttempted=$true;Protect-AGInstallation -Path $product
    $users=[Security.Principal.SecurityIdentifier]::new('S-1-5-32-545')
    foreach($item in @(Get-Item $product)+@(Get-ChildItem $product -Recurse -Force)){
        $acl=Get-Acl -LiteralPath $item.FullName
        $rules=@($acl.GetAccessRules($true,$true,[Security.Principal.SecurityIdentifier])|Where-Object {$_.IdentityReference-eq$users-and$_.AccessControlType-eq'Allow'})
        if(-not$acl.AreAccessRulesProtected-or@($rules|Where-Object {$_.FileSystemRights-band([Security.AccessControl.FileSystemRights]'Write,Delete,ChangePermissions,TakeOwnership')}).Count){throw 'Installation ACL verification failed.'}
    }
    # A helper/tools environment may see stale virtualized AppData files.
    # The unelevated caller must use Invoke-DesktopMobileRecovery.ps1 rather
    # than directly spawning the bridge and validating only its own view.
    @{updated=$true;backup=$backup;permissionsProtected=$true;bridgeStopped=$bridgeStopped;restartBridgeRequired=$true;restartViaDesktopUserRequired=$true;recoveryLauncher='installer/Invoke-DesktopMobileRecovery.ps1';files=$files}|ConvertTo-Json -Depth 4|Set-Content -LiteralPath $ResultPath -Encoding UTF8
}catch{
    $message=$_.Exception.Message;$rollbackErrors=@()
    foreach($operation in $operations){try{if($operation.existed){Copy-Item -LiteralPath $operation.prior -Destination $operation.destination -Force}else{if(Test-Path $operation.destination){Remove-Item -LiteralPath $operation.destination -Force}}}catch{$rollbackErrors+=,$_.Exception.Message}}
    if($aclAttempted){foreach($entry in $aclBefore){try{$acl=if($entry.directory){[Security.AccessControl.DirectorySecurity]::new()}else{[Security.AccessControl.FileSecurity]::new()};$acl.SetSecurityDescriptorSddlForm($entry.sddl);Set-Acl -LiteralPath $entry.path -AclObject $acl}catch{$rollbackErrors+=,$_.Exception.Message}}}
    @{updated=$false;error=$message;backup=$backup;bridgeStopped=$bridgeStopped;restartBridgeRequired=$bridgeStopped;rollbackErrors=$rollbackErrors}|ConvertTo-Json -Depth 4|Set-Content -LiteralPath $ResultPath -Encoding UTF8
    exit 1
}
