$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$directory=Join-Path $root ('build\tests\bridge-security-'+[guid]::NewGuid().ToString('N'))
$fixtureApp=Join-Path $directory 'app';$state=Join-Path $directory 'state'
New-Item -ItemType Directory -Path $fixtureApp,$state -Force|Out-Null
Copy-Item -Path (Join-Path $root 'src\*') -Destination $fixtureApp -Recurse
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'fixtures\security\AlienGamer.HWiNFO.psm1') -Destination (Join-Path $fixtureApp 'AlienGamer.HWiNFO.psm1') -Force
$portProbe=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,0)
$portProbe.Start();$port=$portProbe.LocalEndpoint.Port;$portProbe.Stop()
$profile=Join-Path $state 'profile.json'
@{bridgePort=$port;unavailableValue=-1;cores=@();mappings=@{}}|ConvertTo-Json -Depth 5|Set-Content -LiteralPath $profile -Encoding UTF8
@{mobileView=@{enabled=$false}}|ConvertTo-Json -Depth 4|Set-Content -LiteralPath (Join-Path $state 'AlienGamerMode.json') -Encoding UTF8
$worker=$null
function Request-Fixture([string]$HostHeader){
    $client=[Net.Sockets.TcpClient]::new('127.0.0.1',$port)
    try{
        $client.ReceiveTimeout=4000;$stream=$client.GetStream()
        $bytes=[Text.Encoding]::ASCII.GetBytes("GET /health HTTP/1.1`r`nHost: $HostHeader`r`n`r`n")
        $stream.Write($bytes,0,$bytes.Length)
        $reader=[IO.StreamReader]::new($stream)
        try{return $reader.ReadToEnd()}finally{$reader.Dispose()}
    }finally{$client.Dispose()}
}
try{
    $arguments='-NoProfile -ExecutionPolicy Bypass -File "'+(Join-Path $fixtureApp 'AlienGamerBridge.ps1')+'" -ProfilePath "'+$profile+'" -StateDirectory "'+$state+'"'
    $worker=Start-Process 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' -WindowStyle Hidden -ArgumentList $arguments -RedirectStandardError (Join-Path $directory 'stderr.log') -PassThru
    $deadline=(Get-Date).AddSeconds(15)
    do{Start-Sleep -Milliseconds 100;$ready=Test-Path (Join-Path $state 'bridge.log')}while(-not$ready-and(Get-Date)-lt$deadline-and-not$worker.HasExited)
    if(-not$ready){throw 'Fixture bridge did not start.'}
    if((Request-Fixture ('127.0.0.1:'+$port))-notmatch'HTTP/1.1 200 OK'){throw 'Normal client rejected.'}
    if((Request-Fixture ('localhost:'+$port))-notmatch'HTTP/1.1 200 OK'){throw 'Localhost client rejected.'}
    if((Request-Fixture ('evil.example:'+$port))-notmatch'HTTP/1.1 403 Forbidden'){throw 'Unrecognized Host accepted.'}
    $slow=[Net.Sockets.TcpClient]::new('127.0.0.1',$port)
    try{
        $stream=$slow.GetStream();$bytes=[Text.Encoding]::ASCII.GetBytes('GET /health HTTP/1.1')
        for($i=0;$i-lt8;$i++){try{$stream.Write($bytes,$i,1)}catch{break};Start-Sleep -Milliseconds 500}
    }finally{$slow.Dispose()}
    if((Request-Fixture ('127.0.0.1:'+$port))-notmatch'HTTP/1.1 200 OK'){throw 'Slow request prevented recovery.'}
    if(Test-Path (Join-Path $state 'mobile-endpoint.json')){throw 'Fixture exposed a LAN endpoint.'}
    'PASS: actual bridge accepts normal/localhost clients, rejects foreign Host, survives slow request; loopback only, no real sensor reads.'
}finally{if($worker){if(-not$worker.HasExited){$worker.Kill();$worker.WaitForExit()};$worker.Dispose()}}
