$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $root 'src\AlienGamer.InstallationSecurity.psm1') -Force
foreach($directory in @($true,$false)){
    $acl=New-AGInstallationAcl -Directory $directory
    if(-not$acl.AreAccessRulesProtected-or$acl.GetOwner([Security.Principal.SecurityIdentifier]).Value-ne'S-1-5-32-544'){throw 'Application ACL is not protected/admin owned.'}
    $rules=@($acl.GetAccessRules($true,$true,[Security.Principal.SecurityIdentifier]))
    foreach($sid in @('S-1-5-32-544','S-1-5-18')){
        $rule=@($rules|Where-Object {$_.IdentityReference.Value-eq$sid})
        if($rule.Count-ne1-or$rule[0].FileSystemRights-ne[Security.AccessControl.FileSystemRights]::FullControl){throw 'Administrators/SYSTEM lost maintenance access.'}
    }
    $users=@($rules|Where-Object {$_.IdentityReference.Value-eq'S-1-5-32-545'})
    if($users.Count-ne1-or($users[0].FileSystemRights-band([Security.AccessControl.FileSystemRights]'Write,Delete,ChangePermissions,TakeOwnership'))){throw 'Standard users can modify application files.'}
}
$installer=Get-Content (Join-Path $root 'installer\Install-AlienGamerMode.ps1') -Raw
if(([regex]::Matches($installer,'Protect-AGInstallation -Path')).Count-ne2-or$installer.LastIndexOf('Protect-AGInstallation -Path')-gt$installer.IndexOf('$taskExec.Path =')){throw 'Install protection missing before elevated task registration.'}
'PASS: protected admin/SYSTEM ACL, standard-user read/execute, ownership and installer wiring. This unit test does not apply real ACLs; elevated integration is a separate check.'
