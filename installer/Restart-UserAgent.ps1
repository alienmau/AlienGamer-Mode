param([Parameter(Mandatory)][string]$ResultPath)
$ErrorActionPreference='Stop'
$installed='C:\ProgramData\AlienGamerMode\App';$directory=Join-Path $env:LOCALAPPDATA 'AlienGamerMode'
try{
    # Refuse to interrupt an open editor with possibly unsaved changes.
    $editorPattern='(?:^|\s)"?-File"?\s+"?'+[regex]::Escape((Join-Path $installed 'Show-AlienGamerLayoutEditor.ps1'))+'(?:"|\s|$)'
    if(@(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'"|Where-Object {$_.CommandLine-match$editorPattern}).Count){throw 'Close the display editor before restarting its agent.'}
    $agentScript=Join-Path $installed 'AlienGamerModeAgent.ps1'
    $pattern='(?:^|\s)"?-File"?\s+"?'+[regex]::Escape($agentScript)+'(?:"|\s|$)'
    $stateBefore=@{}
    foreach($name in @('AlienGamerMode.json','MobileTls\identity.json')){
        $path=Join-Path $directory $name
        if(Test-Path $path){$stateBefore[$name]=[IO.File]::ReadAllText($path)}
    }
    foreach($candidate in @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'"|Where-Object {$_.CommandLine-match$pattern})){
        $process=Get-Process -Id $candidate.ProcessId
        try{
            if([Math]::Abs(($process.StartTime.ToUniversalTime()-$candidate.CreationDate.ToUniversalTime()).TotalMilliseconds)-gt1){throw 'Agent identity changed.'}
            $process.Kill();[void]$process.WaitForExit(5000)
        }finally{$process.Dispose()}
    }
    Import-Module (Join-Path $installed 'AlienGamer.Process.psm1') -Force
    $worker=Start-AGHiddenProcess 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' -ArgumentList ('-NoProfile -STA -NonInteractive -ExecutionPolicy Bypass -File "'+$agentScript+'" -ResumeSession') -RedirectStandardError (Join-Path $directory 'agent-resume.stderr.log') -PassThru
    $id=$worker.Id;Start-Sleep -Seconds 2
    try{if($worker.HasExited){throw 'Resumed agent exited unexpectedly.'}}finally{$worker.Dispose()}
    foreach($name in $stateBefore.Keys){if([IO.File]::ReadAllText((Join-Path $directory $name))-cne$stateBefore[$name]){throw 'Agent resume changed configuration/certificate metadata.'}}
    @{ok=$true;agentPid=$id;sessionResumed=$true;preferencesUnchanged=$true;sensorsAndBridgeNotRestarted=$true}|ConvertTo-Json|Set-Content -LiteralPath $ResultPath -Encoding UTF8
}catch{@{ok=$false;error=$_.Exception.Message}|ConvertTo-Json|Set-Content -LiteralPath $ResultPath -Encoding UTF8;exit 1}
