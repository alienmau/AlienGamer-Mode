param([string]$StateDirectory=(Join-Path $env:LOCALAPPDATA 'AlienGamerMode'),[datetime]$UpdateDate=[datetime]'2026-10-24',[string]$ResultPath)
$ErrorActionPreference='Stop'
$endpoint=Get-Content (Join-Path $StateDirectory 'mobile-endpoint.json') -Raw|ConvertFrom-Json
$record=Get-Content (Join-Path $StateDirectory 'MobileTls\identity.json') -Raw|ConvertFrom-Json
if(-not$endpoint.https){throw 'This probe expects configured HTTPS.'}
$uri=[uri]$endpoint.url
# The already-created PC certificate is pinned out-of-band. This does not
# install trust, weaken browser validation or accept an arbitrary certificate.
Add-Type @'
using System;
using System.IO;
using System.Net.Sockets;
using System.Net.Security;
using System.Security.Authentication;
using System.Text;
public static class AGInstalledMobileProbe {
 public static byte[] Get(string ip,int port,string path,string thumb) {
  using(var client=new TcpClient(ip,port)) {
   client.ReceiveTimeout=5000;client.SendTimeout=5000;
   using(var tls=new SslStream(client.GetStream(),false,(s,c,chain,errors)=>
    c!=null && c.GetCertHashString()==thumb && (errors & SslPolicyErrors.RemoteCertificateNameMismatch)==0)) {
    tls.ReadTimeout=5000;tls.WriteTimeout=5000;
    tls.AuthenticateAsClient(ip,null,SslProtocols.Tls12,false);
    var request=Encoding.ASCII.GetBytes("GET "+path+" HTTP/1.1\r\nHost: "+ip+":"+port+"\r\nConnection: close\r\n\r\n");
    tls.Write(request,0,request.Length);tls.Flush();
    using(var data=new MemoryStream()) {tls.CopyTo(data);return data.ToArray();}
   }
  }
 }
}
'@
function Read-Probe([string]$Path){
    $bytes=[AGInstalledMobileProbe]::Get($uri.Host,$uri.Port,$Path,$record.server)
    $split=-1;for($i=0;$i-lt$bytes.Length-3;$i++){if($bytes[$i]-eq13-and$bytes[$i+1]-eq10-and$bytes[$i+2]-eq13-and$bytes[$i+3]-eq10){$split=$i;break}}
    if($split-lt0){throw 'Invalid HTTP response.'}
    $headers=[Text.Encoding]::ASCII.GetString($bytes,0,$split)
    $body=New-Object byte[] ($bytes.Length-$split-4);[Array]::Copy($bytes,$split+4,$body,0,$body.Length)
    return @{headers=$headers;body=$body}
}
$page=Read-Probe $uri.AbsolutePath
if($page.headers-notmatch'HTTP/1.1 200 OK'-or$page.headers-notmatch "script-src 'sha256-"-or$page.headers-notmatch "media-src 'self' blob:"){throw 'Installed HTTPS page/security policy failed.'}
$status=Read-Probe ($uri.AbsolutePath+'status')
$values=[Text.Encoding]::UTF8.GetString($status.body)|ConvertFrom-Json
if($status.headers-notmatch'200 OK'-or-not$values.timer-or$values.source-ne'HWiNFO Shared Memory'){throw 'Installed mobile sensor/timer delivery failed.'}
$audio=Read-Probe ($uri.AbsolutePath+'sounds/timer-4.mp3')
if($audio.headers-notmatch'Content-Type: audio/mpeg'-or$audio.body.Length-lt1000){throw 'Installed preset audio did not respond.'}
$denied=Read-Probe '/m/invalid-probe-token/status'
if($denied.headers-notmatch'404 Not Found'){throw 'Invalid QR token was accepted.'}
$store=[Security.Cryptography.X509Certificates.X509Store]::new('My','CurrentUser')
try{
    $store.Open([Security.Cryptography.X509Certificates.OpenFlags]::ReadOnly)
    $authority=@($store.Certificates.Find('FindByThumbprint',$record.authority,$false))[0]
    $leaf=@($store.Certificates.Find('FindByThumbprint',$record.server,$false))[0]
    $identityPredatesUpdate=$authority.NotBefore-lt$UpdateDate-and$leaf.NotBefore-lt$UpdateDate
}finally{$store.Close()}
$result=[pscustomobject]@{httpsResponds=$true;policyActive=$true;liveSource=$values.source;timerStatus=$values.timer.status;coreCount=@($values.cores).Count;audioBytes=$audio.body.Length;invalidTokenRejected=$true;certificatesPredateUpdate=$identityPredatesUpdate}|ConvertTo-Json
if($ResultPath){$result|Set-Content -LiteralPath $ResultPath -Encoding UTF8}
$result
