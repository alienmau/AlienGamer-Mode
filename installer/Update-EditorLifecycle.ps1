param([Parameter(Mandatory)][string]$ResultPath)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot;$installed='C:\ProgramData\AlienGamerMode\App'
$backup=Join-Path 'C:\ProgramData\AlienGamerMode\UIBackups' ('editor-lifecycle-'+[guid]::NewGuid().ToString('N'))
$files=@('AlienGamerModeAgent.ps1','Show-AlienGamerLayoutEditor.ps1');$copied=@()
try{
    if(-not([Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){throw 'Administrator permission required.'}
    foreach($file in $files){
        $source=Join-Path $root ('src\'+$file);$destination=Join-Path $installed $file
        $errors=$null;[Management.Automation.Language.Parser]::ParseFile($source,[ref]$null,[ref]$errors)|Out-Null
        if($errors.Count-or-not(Test-Path $destination)){throw 'Update source/installation invalid.'}
    }
    New-Item -ItemType Directory -Path $backup|Out-Null
    foreach($file in $files){Copy-Item -LiteralPath (Join-Path $installed $file) -Destination (Join-Path $backup $file)}
    foreach($file in $files){Copy-Item -LiteralPath (Join-Path $root ('src\'+$file)) -Destination (Join-Path $installed $file) -Force;$copied+=,$file}
    $sha=[Security.Cryptography.SHA256]::Create()
    try{foreach($file in $files){
        $a=[Convert]::ToBase64String($sha.ComputeHash([IO.File]::ReadAllBytes((Join-Path $root ('src\'+$file)))))
        $b=[Convert]::ToBase64String($sha.ComputeHash([IO.File]::ReadAllBytes((Join-Path $installed $file))))
        if($a-cne$b){throw 'Installed hash mismatch.'}
    }}finally{$sha.Dispose()}
    @{updated=$true;backup=$backup;files=$files;restartAgentInDesktopContext=$true;resumeSessionRequired=$true;preferencesUnchanged=$true}|ConvertTo-Json -Depth 4|Set-Content -LiteralPath $ResultPath -Encoding UTF8
}catch{
    $errorText=$_.Exception.Message
    foreach($file in $copied){Copy-Item -LiteralPath (Join-Path $backup $file) -Destination (Join-Path $installed $file) -Force}
    @{updated=$false;error=$errorText;backup=$backup}|ConvertTo-Json|Set-Content -LiteralPath $ResultPath -Encoding UTF8
    exit 1
}
