$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $root 'src\AlienGamer.HttpSecurity.psm1') -Force
Import-Module (Join-Path $root 'src\AlienGamer.TimerHttp.psm1') -Force
foreach($hostValue in @('127.0.0.1:27843','localhost:27843','LOCALHOST:27843')){
    if(-not(Test-AGHttpHost @{Headers=@{host=$hostValue}} '127.0.0.1' 27843 -Loopback)){throw 'Valid loopback host blocked.'}
}
foreach($hostValue in @('evil.example:27843','127.0.0.1.evil.example:27843','127.0.0.1:27844','')){
    if(Test-AGHttpHost @{Headers=@{host=$hostValue}} '127.0.0.1' 27843 -Loopback){throw 'Unexpected Host accepted.'}
}
if(Test-AGHttpHost @{Headers=@{host='localhost:27844'}} '192.168.1.5' 27844){throw 'Mobile Host was not pinned to LAN address.'}
$source=Join-Path $root 'src\AlienGamerBridge.ps1'
$ast=[Management.Automation.Language.Parser]::ParseFile($source,[ref]$null,[ref]$null)
$node=$ast.Find({param($n)$n-is[Management.Automation.Language.FunctionDefinitionAst]-and$n.Name-eq'Send-Response'},$true)
Invoke-Expression $node.Extent.Text
$html=Get-Content (Join-Path $root 'src\mobile\index.html') -Raw -Encoding UTF8
$wire=New-Object IO.MemoryStream
Send-Response $wire 200 'text/html' $html
$response=[Text.Encoding]::UTF8.GetString($wire.ToArray());$wire.Dispose()
$policy=[regex]::Match($response,'(?m)^Content-Security-Policy: (.+)\r?$').Groups[1].Value.Trim()
if($policy-notmatch "script-src 'sha256-"-or$policy-match "script-src[^;]*unsafe-inline"-or$policy-notmatch "media-src 'self' blob:"){throw 'Weak CSP or custom MP3 blocked.'}
if((Get-AGContentSecurityPolicy 'text/html' "<script>`r`nconst a=1;`r`n</script>")-cne(Get-AGContentSecurityPolicy 'text/html' "<script>`nconst a=1;`n</script>")){throw 'CSP fails Windows newline normalization.'}
$fixture=Join-Path $root 'build\tests\http-security.json'
New-Item -ItemType Directory -Path (Split-Path -Parent $fixture) -Force|Out-Null
@{policy=$policy}|ConvertTo-Json|Set-Content -LiteralPath $fixture -Encoding UTF8
# A slow stream emits one byte each 25ms: an aggregate deadline must reject
# progress that would defeat an ordinary per-read socket timeout.
Add-Type @'
using System;
using System.IO;
using System.Threading;
public class AGSlowRequestFixture : MemoryStream {
 public AGSlowRequestFixture(byte[] data):base(data){}
 public override int ReadByte(){Thread.Sleep(25);return base.ReadByte();}
}
'@
$slow=[AGSlowRequestFixture]::new([Text.Encoding]::ASCII.GetBytes("GET / HTTP/1.1`r`nHost: localhost`r`n`r`n"))
$rejected=$false;$clock=[Diagnostics.Stopwatch]::StartNew()
try{Read-AGHttpRequest $slow -TimeoutMilliseconds 80|Out-Null}catch{$rejected=$_.Exception.Message-match'deadline'}finally{$slow.Dispose()}
if(-not$rejected-or$clock.ElapsedMilliseconds-gt1000){throw 'Slow progress bypassed request deadline.'}
'PASS: actual response CSP, Windows newlines, local MP3 media, Host allowlist, aggregate slow-request deadline.'
