function New-AGInstallationAcl([bool]$Directory=$true) {
    $acl=if($Directory){[Security.AccessControl.DirectorySecurity]::new()}else{[Security.AccessControl.FileSecurity]::new()}
    $acl.SetAccessRuleProtection($true,$false)
    $admins=[Security.Principal.SecurityIdentifier]::new('S-1-5-32-544')
    $system=[Security.Principal.SecurityIdentifier]::new('S-1-5-18')
    $users=[Security.Principal.SecurityIdentifier]::new('S-1-5-32-545')
    $acl.SetOwner($admins)
    $inherit=if($Directory){[Security.AccessControl.InheritanceFlags]'ContainerInherit,ObjectInherit'}else{[Security.AccessControl.InheritanceFlags]::None}
    foreach($sid in @($admins,$system)){
        $acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new($sid,[Security.AccessControl.FileSystemRights]::FullControl,$inherit,[Security.AccessControl.PropagationFlags]::None,[Security.AccessControl.AccessControlType]::Allow))
    }
    $acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new($users,[Security.AccessControl.FileSystemRights]::ReadAndExecute,$inherit,[Security.AccessControl.PropagationFlags]::None,[Security.AccessControl.AccessControlType]::Allow))
    return $acl
}
function Protect-AGInstallation([Parameter(Mandatory)][string]$Path) {
    $target=[IO.Path]::GetFullPath($Path).TrimEnd('\')
    if((Split-Path -Leaf $target)-ne'AlienGamerMode'-or-not(Test-Path -LiteralPath $target -PathType Container)){throw 'Expected existing AlienGamerMode installation directory.'}
    $principal=[Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
    if(-not$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){throw 'Administrator permission required to protect application files.'}
    # Never follow a user-controlled junction/symlink while applying elevated ACLs.
    if(((Get-Item -LiteralPath $target -Force).Attributes-band[IO.FileAttributes]::ReparsePoint)-ne0){throw 'Reparse points are not allowed in the installation tree.'}
    $items=@(Get-Item -LiteralPath $target -Force)+@(Get-ChildItem -LiteralPath $target -Recurse -Force -ErrorAction Stop)
    foreach($item in $items){
        if(($item.Attributes-band[IO.FileAttributes]::ReparsePoint)-ne0){throw 'Reparse points are not allowed in the installation tree.'}
        if($item.FullName-ne$target-and-not$item.FullName.StartsWith(($target+'\'),[StringComparison]::OrdinalIgnoreCase)){throw 'Installation item escaped its directory.'}
    }
    foreach($item in $items){Set-Acl -LiteralPath $item.FullName -AclObject (New-AGInstallationAcl -Directory $item.PSIsContainer) -ErrorAction Stop}
}
Export-ModuleMember -Function New-AGInstallationAcl,Protect-AGInstallation
