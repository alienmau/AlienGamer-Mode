if(-not('AlienGamer.Runtime.ProcessHost' -as [type])){
    Add-Type -Path (Join-Path $PSScriptRoot 'native\AlienGamerProcessHost.cs')
}
function Start-AGHiddenProcess {
    param([Parameter(Mandatory)][string]$FilePath,[string]$ArgumentList='',[string]$RedirectStandardError='',[switch]$PassThru)
    $process=[AlienGamer.Runtime.ProcessHost]::Start($FilePath,$ArgumentList,$RedirectStandardError)
    if($PassThru){return $process}
    $process.Dispose()
}
function Get-AGVerifiedProcess {
    param([int]$Id,[string]$Executable,[string]$ScriptPath,[string]$ArgumentPattern,[string]$StartTicks)
    if ($Id -le 0 -or $Id -eq $PID) { return }
    $process = $null
    $verified = $false
    try {
        $process = Get-Process -Id $Id -ErrorAction Stop
        $null = $process.Handle
        $candidate = Get-CimInstance Win32_Process -Filter "ProcessId=$Id" -ErrorAction Stop
        if (!$candidate -or $candidate.ExecutablePath -ine $Executable -or $candidate.SessionId -ne (Get-Process -Id $PID).SessionId) { return }
        if ((Invoke-CimMethod -InputObject $candidate -MethodName GetOwnerSid -ErrorAction Stop).Sid -ne [Security.Principal.WindowsIdentity]::GetCurrent().User.Value) { return }
        if ($ScriptPath) {
            $path = [regex]::Escape($ScriptPath)
            $options = '(?:\s+(?:-NoProfile|-NonInteractive|-Sta|-NoLogo|-WindowStyle\s+Hidden|-ExecutionPolicy\s+Bypass))*'
            $invocation = [regex]::Match([string]$candidate.CommandLine, '^(?:"[^"]+"|\S+)'+$options+'\s+-File\s+(?:"'+$path+'"|'+$path+')(?=\s|$)(?<args>.*)$', 'IgnoreCase')
            if (!$invocation.Success -or ($ArgumentPattern -and $invocation.Groups['args'].Value -notmatch $ArgumentPattern)) { return }
        }
        $start = $process.StartTime.ToUniversalTime()
        # WMI timestamps have lower precision than the underlying process handle.
        if ($process.HasExited -or [math]::Abs(($start-$candidate.CreationDate.ToUniversalTime()).TotalMilliseconds) -gt 1 -or
            ($StartTicks -and [string]$start.Ticks -ne $StartTicks)) { return }
        $verified = $true
        return $process
    } catch { return }
    finally { if ($process -and !$verified) { $process.Dispose() } }
}

function Get-AGOwnedScriptProcess {
    param([int]$Id,[string]$ScriptPath,[string]$ArgumentPattern,[string]$StartTicks)
    $exe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    Get-AGVerifiedProcess -Id $Id -Executable $exe -ScriptPath $ScriptPath -ArgumentPattern $ArgumentPattern -StartTicks $StartTicks
}

function Request-AGProcessEvent([string]$Name) {
    $event = $null
    try { $event = [Threading.EventWaitHandle]::OpenExisting($Name); [void]$event.Set() } catch { }
    finally { if ($event) { $event.Dispose() } }
}

function Stop-AGOwnedProcess {
    param([Parameter(Mandatory)][Diagnostics.Process]$Process,[int]$TimeoutMs=4500,[switch]$CloseWindow,[string]$ForceReason)
    try {
        $null = $Process.Handle
        if ($Process.HasExited) { return $true }
        if ($CloseWindow) { [void]$Process.CloseMainWindow() }
        if ($Process.WaitForExit($TimeoutMs)) { return $true }
        if (!$ForceReason) { return $false }
        Write-Verbose ('Forcing verified process '+$Process.Id+': '+$ForceReason)
        return ([AlienGamer.Runtime.ProcessHost]::TerminateOwned($Process) -and $Process.WaitForExit(2000))
    } catch { return $false }
}

function Get-AGBridgeProcess([string]$AppRoot,[string]$StateDirectory) {
    $id = 0
    $pidPath = Join-Path $StateDirectory 'bridge.pid'
    if (![int]::TryParse((Get-Content -LiteralPath $pidPath -Raw -ErrorAction SilentlyContinue),[ref]$id)) { return }
    $path = [regex]::Escape($StateDirectory.TrimEnd('\'))
    Get-AGOwnedScriptProcess -Id $id -ScriptPath (Join-Path $AppRoot 'AlienGamerBridge.ps1') -ArgumentPattern ('\s-StateDirectory\s+(?:"'+$path+'"|'+$path+')(?=\s|$)')
}

function Stop-AGBridge([string]$AppRoot,[string]$StateDirectory) {
    $process = Get-AGBridgeProcess $AppRoot $StateDirectory
    if (!$process) { return $true }
    $id = $process.Id
    try {
        Request-AGProcessEvent ('Local\AlienGamerMode.BridgeStop.'+$id+'.'+$process.StartTime.ToUniversalTime().Ticks)
        if (!(Stop-AGOwnedProcess $process -ForceReason 'A legacy or blocked bridge would otherwise keep its listening sockets open.')) { return $false }
        $pidPath=Join-Path $StateDirectory 'bridge.pid'
        if ((Get-Content -LiteralPath $pidPath -Raw -ErrorAction SilentlyContinue) -as [int] -eq $id) {
            Remove-Item -LiteralPath $pidPath,(Join-Path $StateDirectory 'mobile-endpoint.json') -Force -ErrorAction SilentlyContinue
        }
        return $true
    } finally { $process.Dispose() }
}

function Get-AGSensorTask([string]$AppRoot) {
    $task=Get-ScheduledTask -TaskName 'AlienGamerMode-HWiNFO' -TaskPath '\' -ErrorAction SilentlyContinue
    if (!$task -or @($task.Actions).Count -ne 1) { return }
    $identity=[Security.Principal.WindowsIdentity]::GetCurrent()
    if ($task.Principal.RunLevel -ne 'Highest' -or $task.Principal.LogonType -ne 'Interactive') { return }
    $taskUser = [string]$task.Principal.UserId
    if ($taskUser -ne $identity.User.Value) {
        if ($taskUser -notmatch '\\|@|^S-1-') { $taskUser = "$env:COMPUTERNAME\$taskUser" }
        try { $taskUser = [Security.Principal.NTAccount]::new($taskUser).Translate([Security.Principal.SecurityIdentifier]).Value }
        catch { return }
        if ($taskUser -ne $identity.User.Value) { return }
    }
    $action=$task.Actions[0]
    $hostPath=Join-Path $AppRoot 'assets\AlienGamerSensorHost.exe'
    $legacyPath=[regex]::Escape((Join-Path $AppRoot 'Start-AlienGamerHWiNFO.ps1'))
    $powershell=Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    if (($action.Execute -ieq $hostPath -and !$action.Arguments) -or
        ($action.Execute -ieq $powershell -and $action.Arguments -match ('^(?:\s*(?:-NoProfile|-WindowStyle\s+Hidden|-ExecutionPolicy\s+Bypass))*\s+-File\s+"'+$legacyPath+'"\s*$'))) { return $task }
}

function Stop-AGSensorTask([string]$AppRoot,[string]$StateDirectory) {
    $task=Get-AGSensorTask $AppRoot
    if (!$task -or $task.State -ne 'Running') { return $true }
    $signal=Join-Path $StateDirectory 'stop-hwinfo.signal'
    'stop' | Set-Content -LiteralPath $signal -Encoding ASCII -ErrorAction Stop
    $deadline=[DateTime]::UtcNow.AddSeconds(7)
    do {
        Start-Sleep -Milliseconds 150
        $current=Get-AGSensorTask $AppRoot
        if (!$current -or $current.State -ne 'Running') { return $true }
    } while ([DateTime]::UtcNow -lt $deadline)
    # Stopping the task itself would kill the supervisor before it can reap its child.
    return $false
}

function Stop-AGRecorderWorker([string]$AppRoot,[string]$StateDirectory,[switch]$Buffer,[switch]$RequestOnly) {
    $prefix = if ($Buffer) { 'event-prebuffer' } else { 'recording' }
    $statePath = Join-Path $StateDirectory ($prefix+'-state.json')
    $signal = Join-Path $StateDirectory ($prefix+'.stop')
    if (!(Test-Path -LiteralPath $statePath)) { return $true }
    $state = try { Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json } catch { return $false }
    $role = if ($Buffer) { '^\s+-BufferWorker(?=\s|$)' } else { '^\s+-Worker\s+-SessionId\s+"?'+[regex]::Escape([string]$state.SessionId)+'"?(?=\s|$)' }
    $scope=[regex]::Escape($StateDirectory)
    $explicitScope='\s-RuntimeDirectory\s+"'+$scope+'"(?=\s|$)'
    $role+=if ($StateDirectory -ieq (Join-Path $env:LOCALAPPDATA 'AlienGamerMode')) {
        '(?:(?=.*'+$explicitScope+')|(?!.*\s-RuntimeDirectory\s))'
    } else { '(?=.*'+$explicitScope+')' }
    $process = Get-AGOwnedScriptProcess -Id ([int]$state.WorkerPid) -ScriptPath (Join-Path $AppRoot 'AlienGamerEventRecorder.ps1') -ArgumentPattern $role -StartTicks $state.WorkerStartTicks
    if (!$process) { return $true }
    try {
        'STOP' | Set-Content -LiteralPath $signal -Encoding ASCII -ErrorAction Stop
        if ($RequestOnly) { return $true }
        if ($Buffer) { return (Stop-AGOwnedProcess $process -TimeoutMs 5500 -ForceReason 'A blocked pre-event buffer would otherwise keep sampling; it contains no pending recording.') }
        # A recording may be exporting or waiting for its Save dialog. Never force it.
        return (Stop-AGOwnedProcess $process -TimeoutMs 6000)
    } finally { $process.Dispose() }
}

function Stop-AGInstallationWorkers([string]$AppRoot,[string]$StateDirectory) {
    if (!(Stop-AGRecorderWorker $AppRoot $StateDirectory)) { throw 'AlienGamer is still finalizing a recording. Finish saving it and retry.' }
    foreach ($candidate in @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'")) {
        $process = Get-AGOwnedScriptProcess -Id $candidate.ProcessId -ScriptPath (Join-Path $AppRoot 'AlienGamerModeAgent.ps1')
        if (!$process) { continue }
        try {
            Request-AGProcessEvent ('Local\AlienGamerMode.Exit.'+$process.Id)
            # Older agents have no safe exit event; their legacy Stop handler can close shared GUI applications.
            if (!(Stop-AGOwnedProcess $process -TimeoutMs 18000 -ForceReason 'A legacy or unresponsive tray agent must release its singleton before maintenance.')) {
                throw 'The AlienGamer tray agent did not exit.'
            }
        } finally { $process.Dispose() }
    }
    if (!(Stop-AGRecorderWorker $AppRoot $StateDirectory -Buffer)) { throw 'The AlienGamer pre-event buffer is still active.' }
    if (!(Stop-AGBridge $AppRoot $StateDirectory)) { throw 'The AlienGamer bridge did not exit.' }
}

function Disable-AGRainmeterViews([string]$StateDirectory) {
    $rainmeter = Join-Path $env:ProgramFiles 'Rainmeter\Rainmeter.exe'
    if (!(Test-Path -LiteralPath $rainmeter) -or !(Get-Process Rainmeter -ErrorAction SilentlyContinue)) { return }
    $manifestPath = Join-Path $StateDirectory 'display-manifest.json'
    $manifest = try { Get-Content -LiteralPath $manifestPath -Raw -ErrorAction Stop | ConvertFrom-Json } catch { @() }
    foreach ($entry in @($manifest)) {
        if ($entry.configName -match '\AAlienGamerMode\\Views\\[a-zA-Z0-9_-]+\z') { & $rainmeter '!DeactivateConfig' $entry.configName | Out-Null }
    }
    & $rainmeter '!DeactivateConfig' 'AlienGamerMode' | Out-Null
}

function Wait-AGSensorMemory([int]$TimeoutMs) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    do {
        try {
            $map = [IO.MemoryMappedFiles.MemoryMappedFile]::OpenExisting('Global\HWiNFO_SENS_SM2',[IO.MemoryMappedFiles.MemoryMappedFileRights]::Read)
            $map.Dispose()
            return $true
        } catch { }
        if ($clock.ElapsedMilliseconds -ge $TimeoutMs) { return $false }
        Start-Sleep -Milliseconds 200
    } while ($true)
}

Export-ModuleMember -Function Start-AGHiddenProcess,Get-AGOwnedScriptProcess,Request-AGProcessEvent,Stop-AGOwnedProcess,Get-AGBridgeProcess,Stop-AGBridge,Get-AGSensorTask,Stop-AGSensorTask,Stop-AGRecorderWorker,Stop-AGInstallationWorkers,Disable-AGRainmeterViews,Wait-AGSensorMemory
