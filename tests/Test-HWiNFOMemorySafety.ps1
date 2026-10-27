$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$id=[guid]::NewGuid().ToString('N')
$mapName='Local\AG-MemoryFixture-'+$id;$mutexName='Local\AG-MutexFixture-'+$id
$directory=Join-Path $root ('build\tests\memory-safety-'+$id)
New-Item -ItemType Directory -Path $directory|Out-Null
$source=Get-Content (Join-Path $root 'src\AlienGamer.HWiNFO.psm1') -Raw
$source=$source.Replace('Global\HWiNFO_SENS_SM2',$mapName).Replace('Global\HWiNFO_SM2_MUTEX',$mutexName)
$modulePath=Join-Path $directory 'Fixture.psm1'
[IO.File]::WriteAllText($modulePath,$source)
Import-Module $modulePath -Force
$map=[IO.MemoryMappedFiles.MemoryMappedFile]::CreateNew($mapName,1024)
$view=$map.CreateViewAccessor()
$mutex=[Threading.Mutex]::new($false,$mutexName)
try{
    $view.Write(0,[uint32]0x53695748);$view.Write(20,[uint32]48);$view.Write(24,[uint32]264);$view.Write(28,[uint32]1)
    $view.Write(32,[uint32]312);$view.Write(36,[uint32]316);$view.Write(40,[uint32]1)
    $view.Write(312+284,[double]25)
    $sample=@(Get-HWiNFOInventory)
    if($sample.Count-ne1-or$sample[0].Value-ne25){throw 'Shared-memory fixture not decoded.'}
    # Warm both success and exception/JIT paths before measuring handles.
    for($i=0;$i-lt30;$i++){Get-HWiNFOInventory|Out-Null}
    $view.Write(24,[uint32]::MaxValue)
    for($i=0;$i-lt3;$i++){try{Get-HWiNFOInventory|Out-Null}catch{}}
    $view.Write(24,[uint32]264)
    [GC]::Collect();[GC]::WaitForPendingFinalizers()
    $process=[Diagnostics.Process]::GetCurrentProcess();$process.Refresh();$before=$process.HandleCount
    for($i=0;$i-lt500;$i++){Get-HWiNFOInventory|Out-Null}
    # Malformed section metadata must fail before attempting a large allocation.
    $view.Write(24,[uint32]::MaxValue)
    for($i=0;$i-lt50;$i++){
        $rejected=$false;try{Get-HWiNFOInventory|Out-Null}catch{$rejected=$_.Exception.Message-match'bounds'}
        if(-not$rejected){throw 'Malformed section was not rejected before allocation.'}
    }
    $view.Write(24,[uint32]264)
    [GC]::Collect();[GC]::WaitForPendingFinalizers();$process.Refresh();$delta=$process.HandleCount-$before;$process.Dispose()
    if($delta-gt4){throw ('Handle growth after shared-memory reads/errors: '+$delta)}
    Add-Type @'
using System.Threading;
public static class AGAbandonFixture {
 public static void Run(string name){var t=new Thread(()=>{var m=new Mutex(false,name);m.WaitOne();});t.Start();t.Join();}
}
'@
    [AGAbandonFixture]::Run($mutexName)
    Get-HWiNFOInventory|Out-Null
    $released=$false;try{$mutex.ReleaseMutex()}catch [ApplicationException]{$released=$true}
    if(-not$released){throw 'Abandoned mutex ownership escaped finally.'}
    Write-Output ('PASS: 500 decoded reads, 50 malformed-header errors, handle delta '+$delta+', abandoned mutex released. Unique local fixture; no real HWiNFO map accessed.')
}finally{$mutex.Dispose();$view.Dispose();$map.Dispose();Remove-Module Fixture -ErrorAction SilentlyContinue}
