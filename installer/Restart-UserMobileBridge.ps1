param([Parameter(Mandatory)][string]$ResultPath)
$ErrorActionPreference='Stop'
$directory=Join-Path $env:LOCALAPPDATA 'AlienGamerMode'
$installed='C:\ProgramData\AlienGamerMode\App'
$stopped=$false
try{
    $configPath=Join-Path $directory 'AlienGamerMode.json';$profilePath=Join-Path $directory 'profile.json'
    $config=Get-Content -LiteralPath $configPath -Raw|ConvertFrom-Json
    if(-not$config.mobileView.enabled){throw 'Web monitor is disabled in the desktop user configuration.'}
    $bridgeScript=Join-Path $installed 'AlienGamerBridge.ps1'
    $pidPath=Join-Path $directory 'bridge.pid'
    if(Test-Path $pidPath){
        $bridgeId=[int](Get-Content $pidPath -Raw)
        $candidate=Get-CimInstance Win32_Process -Filter ('ProcessId='+$bridgeId)
        if($candidate){
            $pattern='(?:^|\s)"?-File"?\s+"?'+[regex]::Escape($bridgeScript)+'(?:"|\s|$)'
            if($candidate.Name-ne'powershell.exe'-or$candidate.CommandLine-notmatch$pattern){throw 'The recorded PID does not identify the installed bridge; nothing was stopped.'}
            $process=Get-Process -Id $bridgeId -ErrorAction Stop
            try{
                if([Math]::Abs(($process.StartTime.ToUniversalTime()-$candidate.CreationDate.ToUniversalTime()).TotalMilliseconds)-gt1){throw 'Bridge PID identity changed.'}
                $process.Kill();[void]$process.WaitForExit(5000);$stopped=$true
            }finally{$process.Dispose()}
        }
    }
    Import-Module (Join-Path $installed 'AlienGamer.Process.psm1') -Force
    $arguments='-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+$bridgeScript+'" -ProfilePath "'+$profilePath+'" -StateDirectory "'+$directory+'"'
    $worker=Start-AGHiddenProcess 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' -ArgumentList $arguments -RedirectStandardError (Join-Path $directory 'bridge-recovery.stderr.log') -PassThru
    $workerId=$worker.Id;$worker.Dispose()
    $endpointPath=Join-Path $directory 'mobile-endpoint.json';$deadline=(Get-Date).AddSeconds(20)
    do{
        Start-Sleep -Milliseconds 200
        $endpoint=try{Get-Content $endpointPath -Raw|ConvertFrom-Json}catch{$null}
        $currentBridge=try{[int](Get-Content $pidPath -Raw)}catch{0}
        $matches=$endpoint-and([string]$endpoint.url).Contains([string]$config.mobileView.token)
    }while((Get-Date)-lt$deadline-and(-not$matches-or$currentBridge-ne$workerId))
    if(-not$matches-or$currentBridge-ne$workerId){throw 'Desktop-context bridge did not publish the matching QR.'}
    $profile=Get-Content $profilePath -Raw|ConvertFrom-Json
    $health=Invoke-RestMethod ('http://127.0.0.1:'+$profile.bridgePort+'/health') -TimeoutSec 3
    if(-not$health.ok){throw 'Desktop-context bridge did not respond.'}
    @{ok=$true;bridgePid=$workerId;previousBridgeStopped=$stopped;endpointMatches=$true;https=[bool]$endpoint.https;preferencesUnchanged=$true;certificatesNotReconfigured=$true}|ConvertTo-Json|Set-Content -LiteralPath $ResultPath -Encoding UTF8
}catch{@{ok=$false;error=$_.Exception.Message;previousBridgeStopped=$stopped}|ConvertTo-Json|Set-Content -LiteralPath $ResultPath -Encoding UTF8;exit 1}
