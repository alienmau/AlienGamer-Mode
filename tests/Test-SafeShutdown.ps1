$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $root 'src\AlienGamer.Process.psm1') -Force
$exe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$fixture = Join-Path $root ('build\tests\safe-shutdown-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $fixture | Out-Null
$workers = New-Object 'System.Collections.Generic.List[Diagnostics.Process]'

function Assert-Case([bool]$Condition,[string]$Message) { if (!$Condition) { throw $Message } }
function Start-Fixture([string]$Script,[string]$Arguments) {
    $child = Start-AGHiddenProcess -FilePath $exe -ArgumentList ('-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+$Script+'" '+$Arguments) -PassThru
    $workers.Add($child)
    return $child
}
function Wait-File([string]$Path) {
    $deadline = (Get-Date).AddSeconds(8)
    do { if (Test-Path -LiteralPath $Path) { return }; Start-Sleep -Milliseconds 100 } while ((Get-Date) -lt $deadline)
    throw "Fixture did not initialize: $Path"
}

try {
    $foreign = Join-Path $fixture 'Unrelated.ps1'
    $legacy = Join-Path $fixture 'AlienGamerBridge.ps1'
    $workerScript = 'param([string]$StateDirectory) Start-Sleep -Seconds 60'
    Set-Content -LiteralPath $foreign,$legacy -Value $workerScript -Encoding UTF8
    $scope = '-StateDirectory "'+$fixture+'"'
    $otherChild = Start-Fixture $foreign $scope
    $pidPath = Join-Path $fixture 'bridge.pid'
    $otherChild.Id | Set-Content -LiteralPath $pidPath -Encoding ASCII
    Assert-Case (!(Get-AGBridgeProcess $fixture $fixture)) 'A stale PID identified an unrelated script as a bridge.'
    Assert-Case (Stop-AGBridge $fixture $fixture) 'Foreign PID should be ignored.'
    Assert-Case (!$otherChild.HasExited) 'Unrelated process was stopped.'

    $oldChild=Start-Fixture $legacy $scope
    $oldChild.Id | Set-Content -LiteralPath $pidPath -Encoding ASCII
    $verified = Get-AGBridgeProcess $fixture $fixture
    Assert-Case ($null -ne $verified) 'Own legacy bridge could not be verified.'
    $verified.Dispose()
    Assert-Case (!(Get-AGOwnedScriptProcess -Id $oldChild.Id -ScriptPath $legacy -StartTicks '1')) 'Wrong start time was accepted.'
    $otherScope = Join-Path $fixture 'other-state'
    New-Item -ItemType Directory $otherScope | Out-Null
    Copy-Item $pidPath -Destination (Join-Path $otherScope 'bridge.pid')
    Assert-Case (!(Get-AGBridgeProcess $fixture $otherScope)) 'Another state directory could claim the bridge.'
    Assert-Case (!(Stop-AGOwnedProcess $oldChild -TimeoutMs 25)) 'No-fallback timeout was reported as a successful shutdown.'
    Assert-Case (!$oldChild.HasExited) 'A timeout without a fallback terminated the worker.'
    $clock = [Diagnostics.Stopwatch]::StartNew()
    Assert-Case (Stop-AGBridge $fixture $fixture) 'Owned legacy bridge fallback failed.'
    Assert-Case ($oldChild.WaitForExit(1000) -and $clock.ElapsedMilliseconds -ge 4200) 'Fallback ran before the cooperative timeout.'
    Assert-Case (!(Test-Path $pidPath)) 'Owned PID file was not cleaned up.'

    $socket = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,0)
    $socket.Start()
    $port = $socket.LocalEndpoint.Port
    $socket.Stop()
    $profile = Join-Path $fixture 'profile.json'
    @{bridgePort=$port;unavailableValue=-1;mappings=@{};cores=@()} | ConvertTo-Json | Set-Content -LiteralPath $profile -Encoding UTF8
    $liveBridge = Join-Path $root 'src\AlienGamerBridge.ps1'
    $liveChild = Start-Fixture $liveBridge ($scope+' -ProfilePath "'+$profile+'"')
    Wait-File $pidPath
    $health = Invoke-RestMethod -Uri "http://127.0.0.1:$port/health" -TimeoutSec 2
    Assert-Case $health.ok 'Fixture bridge did not bind the isolated port.'
    $clock.Restart()
    Assert-Case (Stop-AGBridge (Split-Path -Parent $liveBridge) $fixture) 'Bridge cooperative signal failed.'
    Assert-Case ($liveChild.WaitForExit(1000) -and $liveChild.ExitCode -eq 0 -and $clock.ElapsedMilliseconds -lt 4500) 'Bridge did not close cooperatively.'
    Assert-Case (!(Test-Path $pidPath)) 'Graceful bridge exit did not release its PID record.'
    Assert-Case (!$otherChild.HasExited) 'Unrelated process was affected by the bridge shutdown.'

    'PASS: wrong script, stale start time and wrong state directory rejected; cooperative, no-force timeout and owned fallback verified.'

    $harness = Join-Path $fixture 'SensorShutdownHarness.cs'
    @'
using System;
using System.Diagnostics;
internal static class SensorShutdownHarness {
    private static int Main(string[] args) {
        using (var child = Process.Start(new ProcessStartInfo(args[0], "-NoProfile -Command \"Start-Sleep -Milliseconds " + args[1] + "\"") {
            UseShellExecute = false, CreateNoWindow = true
        })) {
            bool forced = AlienGamerSensorHost.StopOwnedSensor(child, UInt32.Parse(args[2]));
            return child.HasExited && forced == Boolean.Parse(args[3]) ? 0 : 1;
        }
    }
}
'@ | Set-Content -LiteralPath $harness -Encoding ASCII
    $native = Join-Path $fixture 'SensorShutdownHarness.exe'
    $compiler = Join-Path $env:SystemRoot 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
    & $compiler /nologo /main:SensorShutdownHarness "/out:$native" $harness (Join-Path $root 'src\native\AlienGamerSensorHost.cs')
    Assert-Case ($LASTEXITCODE -eq 0) 'Could not compile the native sensor shutdown fixture.'
    & $native $exe 150 3000 false
    Assert-Case ($LASTEXITCODE -eq 0) 'Native host forced a fixture that could exit within the grace period.'
    & $native $exe 10000 150 true
    Assert-Case ($LASTEXITCODE -eq 0) 'Native host did not reap a stuck fixture child after the timeout.'
    'PASS: sensor host waits for its own child and uses its retained handle for the fallback.'
} finally {
    foreach ($child in $workers) {
        # These are exclusively handles returned by the fixture launches above.
        if (!$child.HasExited) { [void](Stop-AGOwnedProcess $child -TimeoutMs 0 -ForceReason 'Tear down fixture worker.') }
        $child.Dispose()
    }
}
