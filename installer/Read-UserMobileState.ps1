param([Parameter(Mandatory)][string]$ResultPath)
$ErrorActionPreference='Stop'
try{
    $directory=Join-Path $env:LOCALAPPDATA 'AlienGamerMode'
    $configPath=Join-Path $directory 'AlienGamerMode.json';$endpointPath=Join-Path $directory 'mobile-endpoint.json'
    $config=Get-Content -LiteralPath $configPath -Raw|ConvertFrom-Json
    $endpoint=if(Test-Path $endpointPath){Get-Content -LiteralPath $endpointPath -Raw|ConvertFrom-Json}else{$null}
    $sha=[Security.Cryptography.SHA256]::Create()
    try{$tokenHash=[BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes([string]$config.mobileView.token)));$configHash=[BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($configPath)))}finally{$sha.Dispose()}
    @{ok=$true;directory=$directory;configModified=(Get-Item $configPath).LastWriteTime.ToString('o');configHash=$configHash;tokenHash=$tokenHash;endpointExists=[bool]$endpoint;endpointMatches=[bool]($endpoint-and([string]$endpoint.url).Contains([string]$config.mobileView.token));endpointModified=if($endpoint){$endpoint.updatedAt};mobileEnabled=$config.mobileView.enabled;https=$config.mobileView.tls.enabled;bridgePid=if(Test-Path (Join-Path $directory 'bridge.pid')){[int](Get-Content (Join-Path $directory 'bridge.pid') -Raw)}}|ConvertTo-Json|Set-Content -LiteralPath $ResultPath -Encoding UTF8
}catch{@{ok=$false;error=$_.Exception.Message}|ConvertTo-Json|Set-Content -LiteralPath $ResultPath -Encoding UTF8}
