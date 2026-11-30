param([Parameter(Mandatory)][string]$TestRoot,[Parameter(Mandatory)][string]$ProofPath)
$ErrorActionPreference = 'Stop'
$TestRoot = [IO.Path]::GetFullPath($TestRoot)
if (!(Test-Path -LiteralPath (Join-Path $TestRoot 'recovery-test.ini') -PathType Leaf)) { throw 'Isolated test installation required.' }
Add-Type -AssemblyName System.Windows.Forms
$proof = @{ ok=$false }
$deadline = [DateTime]::UtcNow.AddSeconds(20)
$timer = New-Object Windows.Forms.Timer
$timer.Interval = 100
$timer.Add_Tick({
    $window = @([Windows.Forms.Application]::OpenForms | Where-Object { $_.Text.EndsWith(' [Recovery Test]') })[0]
    if (!$window -and [DateTime]::UtcNow -lt $deadline) { return }
    $timer.Stop()
    try {
        if (!$window -or !$window.Visible) { throw 'No visible recovery notice after reopening.' }
        $heading = $window.Controls.Find('SupportHeading',$true)[0]
        $preview = $window.Controls.Find('SupportPreview',$true)[0]
        if (!$heading.Text.Contains('cierre inesperado') -or !$preview.ReadOnly -or !$preview.Text.Contains('Causa desconocida')) {
            throw 'Missing recovery title or reviewable evidence.'
        }
        foreach ($name in @('issue','suggestion','repository')) {
            if ($window.Controls.Find($name,$true).Count) { throw 'The offline test exposes a network action.' }
        }
        $expected = $preview.Text
        $target = Join-Path $TestRoot 'diagnostico-verificado.txt'
        $module = Get-Module AlienGamer.Support
        & $module {
            param($Target)
            $script:testDestination = $Target
            function script:Select-AGSupportReportPath { return $script:testDestination }
        } $target
        $window.Controls.Find('save',$true)[0].PerformClick()
        if (![IO.File]::Exists($target) -or [IO.File]::ReadAllText($target) -cne $expected) {
            throw 'Export differs from the reviewed diagnostic or was not saved.'
        }
        if (!$window.Controls.Find('SaveStatus',$true)[0].Text.Contains('guardado')) { throw 'Save confirmation missing.' }
        $proof.ok = $true
        $proof.notice = $heading.Text
        $proof.reportMatchesPreview = $true
        $proof.networkActionsAvailable = $false
        $proof.savedReport = $target
    } catch { $proof.error = $_.Exception.Message }
    finally {
        if ($window) { $window.Close() }
        [Windows.Forms.Application]::Exit()
    }
})
try {
    $timer.Start()
    & (Join-Path $TestRoot 'AlienGamerModeAgent.ps1') -IsolatedRecovery
} finally {
    $timer.Dispose()
    $proof | ConvertTo-Json | Set-Content -LiteralPath $ProofPath -Encoding UTF8
}
if (!$proof.ok) { exit 1 }
