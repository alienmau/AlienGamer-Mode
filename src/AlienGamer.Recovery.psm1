$script:utcFormat = "yyyy-MM-dd'T'HH:mm:ss'Z'"

function Get-RecoveryTimestamp([datetime]$Date) {
    $Date.ToUniversalTime().ToString($script:utcFormat,[Globalization.CultureInfo]::InvariantCulture)
}

function Test-RecoveryTimestamp($Value) {
    $time = [datetime]::MinValue
    return $Value -is [string] -and [datetime]::TryParseExact($Value,$script:utcFormat,
        [Globalization.CultureInfo]::InvariantCulture,[Globalization.DateTimeStyles]::None,[ref]$time)
}

function Get-RecoveryVersion($Value) {
    if ($Value -is [string] -and $Value -cmatch '\A[0-9]{1,5}(?:\.[0-9]{1,5}){1,3}\z') { return $Value }
    return ''
}

function ConvertTo-AGRecoveryIncident($Record) {
    if (!$Record -or !(Test-RecoveryTimestamp $Record.startedAtUtc) -or !(Test-RecoveryTimestamp $Record.detectedAtUtc)) { return }
    [pscustomobject]@{
        startedAtUtc = $Record.startedAtUtc
        detectedAtUtc = $Record.detectedAtUtc
        version = Get-RecoveryVersion $Record.version
    }
}

function Write-RecoveryState([string]$Path,$State) {
    $pending = "$Path.$([guid]::NewGuid().ToString('N')).tmp"
    try {
        [IO.File]::WriteAllText($pending,($State | ConvertTo-Json -Depth 4 -Compress),[Text.UTF8Encoding]::new($false))
        if ([IO.File]::Exists($Path)) { [IO.File]::Replace($pending,$Path,[NullString]::Value) }
        else { [IO.File]::Move($pending,$Path) }
    } finally {
        if ([IO.File]::Exists($pending)) { [IO.File]::Delete($pending) }
    }
}

function Start-AGRecoverySession {
    param([Parameter(Mandatory)][string]$Directory,[string]$Version,[switch]$PlannedRestart,[datetime]$Now=[DateTime]::UtcNow)
    $path = Join-Path $Directory 'support-session.json'
    $lock = $null
    try {
        # A session in another Windows logon can share this user's data folder.
        $lock = [IO.File]::Open((Join-Path $Directory 'support-session.lock'),[IO.FileMode]::OpenOrCreate,
            [IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
        $previous = $null
        if ([IO.File]::Exists($path) -and (Get-Item -LiteralPath $path).Length -le 4096) {
            try { $previous = [IO.File]::ReadAllText($path) | ConvertFrom-Json -ErrorAction Stop } catch { }
        }
        if ($previous -isnot [pscustomobject] -or $previous.schema -ne 1) { $previous = $null }
        $incident = ConvertTo-AGRecoveryIncident $previous.lastUnexpected
        $version = Get-RecoveryVersion $Version
        $previousVersion = Get-RecoveryVersion $previous.running.version
        $upgrade = $version -and $previousVersion -and $version -ne $previousVersion
        $newIncident = !$PlannedRestart -and !$upgrade -and (Test-RecoveryTimestamp $previous.running.startedAtUtc)
        if ($newIncident) {
            $incident = ConvertTo-AGRecoveryIncident @{
                startedAtUtc = $previous.running.startedAtUtc
                detectedAtUtc = Get-RecoveryTimestamp $Now
                version = $previousVersion
            }
        }
        $state = [ordered]@{
            schema = 1
            running = @{ startedAtUtc = Get-RecoveryTimestamp $Now; version = $version }
            lastUnexpected = if ($incident) { $incident } else { $null }
        }
        Write-RecoveryState $path $state
        return [pscustomobject]@{ Path=$path; Lock=$lock; State=$state; Incident=$incident; NewIncident=[bool]$newIncident }
    } catch {
        if ($lock) { $lock.Dispose() }
        # Diagnostics are optional. Storage failure must never stop the monitor.
        return
    }
}

function Complete-AGRecoverySession {
    param($Session)
    if (!$Session -or !$Session.Lock -or $Session.Lock.SafeFileHandle.IsClosed) { return }
    try {
        $Session.State.running = $null
        Write-RecoveryState $Session.Path $Session.State
    } catch { }
    finally { $Session.Lock.Dispose() }
}

Export-ModuleMember -Function Start-AGRecoverySession,Complete-AGRecoverySession,ConvertTo-AGRecoveryIncident
