param([string]$WorkerDirectory)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $root 'src\AlienGamer.Recovery.psm1') -Force
if ($WorkerDirectory) {
    $running = Start-AGRecoverySession -Directory $WorkerDirectory -Version '1.9.3'
    if (!$running) { exit 1 }
    # Exit this fixture without running the normal application shutdown path.
    exit 23
}
Import-Module (Join-Path $root 'src\AlienGamer.Support.psm1') -Force
function Assert($Condition,[string]$Message) { if (!$Condition) { throw $Message } }
$fixture = Join-Path $root ('build\tests\unexpected-close-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $fixture -Force | Out-Null
$marker = Join-Path $fixture 'support-session.json'

$first = Start-AGRecoverySession -Directory $fixture -Version '1.9.3'
Assert ($first -and !$first.NewIncident -and !$first.Incident) 'First launch raised a false warning.'
$parallel = Start-AGRecoverySession -Directory $fixture -Version '1.9.3'
Assert (!$parallel) 'Concurrent instance took ownership of the same marker.'
Complete-AGRecoverySession $first
$normal = Start-AGRecoverySession -Directory $fixture -Version '1.9.3'
Assert ($normal -and !$normal.NewIncident) 'Normal close raised a false warning.'
Complete-AGRecoverySession $normal

$child = Start-Process powershell.exe -WindowStyle Hidden -PassThru -Wait -ArgumentList (
    '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+$PSCommandPath+'" -WorkerDirectory "'+$fixture+'"')
try { Assert ($child.ExitCode -eq 23) 'Early-exit fixture did not reach its interrupted shutdown.' }
finally { $child.Dispose() }
$reopened = Start-AGRecoverySession -Directory $fixture -Version '1.9.3'
Assert ($reopened -and $reopened.NewIncident -and $reopened.Incident.version -eq '1.9.3') 'The next launch did not identify the missing shutdown.'
$incident = $reopened.Incident
$report = Get-AGSupportReport -Language en-US -AppVersion '1.9.3' -Monitor Inactive -Incident $incident
Assert ($report.Contains('Cause unknown') -and $report.Contains($incident.startedAtUtc) -and $report.Contains($incident.detectedAtUtc)) 'Recovery report is incomplete.'
$form = New-AGSupportDialog -Language en-US -Report $report -UnexpectedCloseNotice
try {
    Assert ($form.Controls.Find('SupportHeading',$true)[0].Text -match 'unexpected shutdown') 'Recovery window did not show the warning.'
    $preview = $form.Controls.Find('SupportPreview',$true)[0]
    Assert ($preview.ReadOnly -and $preview.Text -ceq $report -and $form.Controls.Find('save',$true)[0].Enabled) 'Recovered diagnostics cannot be reviewed and saved.'
    $reportPath = Join-Path $fixture 'reviewed-diagnostic.txt'
    Save-AGSupportReport -Path $reportPath -Report $preview.Text
    Assert ([IO.File]::ReadAllText($reportPath) -ceq $report) 'Saved diagnostics differ from preview.'
} finally { $form.Dispose() }
Complete-AGRecoverySession $reopened

$next = Start-AGRecoverySession -Directory $fixture -Version '1.9.3'
Assert ($next -and !$next.NewIncident -and $next.Incident.detectedAtUtc -eq $incident.detectedAtUtc) 'An old incident either disappeared or triggered a second notification.'
$next.Lock.Dispose()
$maintenance = Start-AGRecoverySession -Directory $fixture -Version '1.9.3' -PlannedRestart
Assert ($maintenance -and !$maintenance.NewIncident -and $maintenance.Incident.detectedAtUtc -eq $incident.detectedAtUtc) 'Maintenance must preserve, rather than replace, the last incident.'
$maintenance.Lock.Dispose()
$upgrade = Start-AGRecoverySession -Directory $fixture -Version '1.9.4'
Assert ($upgrade -and !$upgrade.NewIncident) 'A known version change raised a false warning.'
Complete-AGRecoverySession $upgrade

$secret = 'https://192.0.2.1/m/fixture-secret'
[IO.File]::WriteAllText($marker,'{malformed '+$secret)
$badMarker = Start-AGRecoverySession -Directory $fixture -Version '1.9.3'
Assert ($badMarker -and !$badMarker.NewIncident -and !$badMarker.Incident) 'Damaged metadata raised a false warning.'
Complete-AGRecoverySession $badMarker
$forge = @{startedAtUtc=$incident.startedAtUtc;detectedAtUtc=$incident.detectedAtUtc;version=$secret;rawLog=$secret}
$sanitized = Get-AGSupportReport -Language en-US -Monitor Inactive -Incident $forge
Assert (!$sanitized.Contains($secret)) 'Untrusted fields leaked into the recovery report.'
Assert (!(Start-AGRecoverySession -Directory (Join-Path $fixture 'does-not-exist'))) 'Missing storage should fail without interrupting startup.'
$agent = [IO.File]::ReadAllText((Join-Path $root 'src\AlienGamerModeAgent.ps1'))
Assert ($agent -match '(?s)if \(-not \$createdNew\).*?exit 0.*?Start-AGRecoverySession') 'Secondary launches must not write the recovery marker.'
Assert ($agent -match '(?s)if \(\$script:recoverySession\.NewIncident\).*?Show-LocalSupport -UnexpectedCloseNotice') 'The startup notice is not wired to a new incident.'
Assert ($agent -match '(?m)^\[Windows\.Forms\.Application\]::Run\(\)\r?\nComplete-AGRecoverySession') 'Graceful completion must follow the tray loop.'
Write-Output 'PASS: normal and interrupted lifecycles, recovery preview and local export, duplicate protection, maintenance and damaged data.'
