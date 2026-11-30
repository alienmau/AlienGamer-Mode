$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$support = Import-Module (Join-Path $root 'src\AlienGamer.Support.psm1') -Force -PassThru
Import-Module (Join-Path $root 'src\AlienGamer.UI.psm1') -Force
function Assert($Condition,[string]$Message) { if (-not $Condition) { throw $Message } }

$capture = @{
    AppVersion = '1.9.2'
    WindowsBuild = '26100'
    HWiNFOVersion = '8.30.0.0'
    RainmeterVersion = '4.5.20.0'
    Monitor = 'Active'
    Failure = 'EditorApply'
    CapturedAt = [DateTime]::new(2026,11,29,22,0,0,[DateTimeKind]::Utc)
}
$spanish = Get-AGSupportReport -Language es-MX @capture
$english = Get-AGSupportReport -Language en-US @capture
foreach ($report in @($spanish,$english)) {
    foreach ($line in @('Schema: 1','UTC: 2026-11-29T22:00:00Z','AlienGamer Mode: 1.9.2','26100','HWiNFO: 8.30.0.0','Rainmeter: 4.5.20.0','(EditorApply)')) {
        Assert ($report.Contains($line)) ('Report lost field: ' + $line)
    }
    Assert (($report -split "`r`n").Count -eq 9) 'Unexpected fields in the diagnostics.'
}
Assert ($spanish -ne $english) 'Report is not localized.'

$secret = 'https://192.0.2.10/m/private-qr-token/C:\Users\fixture\certificate.pfx'
$invalid = Get-AGSupportReport -Language en-US -AppVersion ("1.9.2`n"+$secret) -WindowsBuild $secret -HWiNFOVersion $secret -RainmeterVersion $secret -Monitor Inactive
Assert (!$invalid.Contains($secret) -and $invalid -notmatch 'private-qr-token|192\.0\.2\.10|fixture|certificate\.pfx') 'Unexpected data leaked.'
Assert (([regex]::Matches($invalid,'Unavailable')).Count -eq 4) 'Untrusted fields were not rejected.'
Assert ($invalid -match 'None recorded') 'Normal session is reported as a failure.'

$directory = Join-Path $root ('build\tests\support-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $directory -Force | Out-Null
$path = Join-Path $directory 'report.txt'
Save-AGSupportReport -Path $path -Report $spanish
Assert ([IO.File]::ReadAllText($path,[Text.Encoding]::UTF8) -ceq $spanish) 'Saved data differs from preview.'
$blocked = $false
try { Save-AGSupportReport -Path $path -Report $secret } catch { $blocked = $true }
Assert $blocked 'Saving replaced an existing file.'
Assert ([IO.File]::ReadAllText($path,[Text.Encoding]::UTF8) -ceq $spanish) 'Existing report was modified.'
Assert (@(Get-ChildItem -LiteralPath $directory -Force).Count -eq 1) 'Temporary file was left behind.'

foreach ($language in @('es-MX','en-US')) {
    $expected = if ($language -eq 'es-MX') { $spanish } else { $english }
    $form = New-AGSupportDialog -Language $language -Report $expected
    try {
        $preview = $form.Controls.Find('SupportPreview',$true)[0]
        Assert ($preview.ReadOnly -and $preview.Text -ceq $expected -and $preview.TabStop) 'Preview is not selectable and read-only.'
        Assert ($form.CancelButton.Name -eq 'close') 'Escape cannot close the dialog.'
        $form.PerformLayout()
        foreach ($name in @('save','issue','suggestion','repository','close')) {
            $button = $form.Controls.Find($name,$true)[0]
            Assert ($button -and $button.TabStop -and $button.Enabled) ('Missing keyboard action: ' + $name)
        }
    } finally { $form.Dispose() }
}

# Exercise the actual click handlers, with a browser stub. No network or real tray.
& $support {
    $script:openedSupportUris = New-Object 'System.Collections.Generic.List[string]'
    function script:Start-Process { param([string]$FilePath) $script:openedSupportUris.Add($FilePath) }
}
$fixtureVersion = Join-Path $directory 'product-version.txt'
[IO.File]::WriteAllText($fixtureVersion,'1.9.2')
[IO.File]::WriteAllText((Join-Path $directory 'agent.log'),$secret)
[IO.File]::WriteAllText((Join-Path $directory 'layout-editor.error.log'),$secret)
$probe = @{Error=$null;Checked=$false}
$timer = New-Object Windows.Forms.Timer
$timer.Interval = 100
$timer.Add_Tick({
    $timer.Stop()
    $dialog = @([Windows.Forms.Application]::OpenForms | Where-Object { $_.Controls.Find('SupportPreview',$true).Count })[0]
    try {
        Assert ($null -ne $dialog) 'Support window did not open.'
        Assert ((& $support { $script:openedSupportUris.Count }) -eq 0) 'Opening the diagnostic launched a browser.'
        $preview = $dialog.Controls.Find('SupportPreview',$true)[0].Text
        Assert ($preview.Contains('1.9.2') -and !$preview.Contains($secret)) 'Preview missed the installed version or included a fixture secret.'
        foreach ($name in @('issue','suggestion','repository')) {
            $dialog.Controls.Find($name,$true)[0].PerformClick()
        }
        $probe.Checked = $true
    } catch { $probe.Error = $_ }
    finally { if ($dialog) { $dialog.Close() } }
})
try {
    $timer.Start()
    Show-AGSupportDialog -Language en-US -AppRoot $directory -Monitor Inactive
} finally { $timer.Dispose() }
if ($probe.Error) { throw $probe.Error }
Assert $probe.Checked 'Dialog fixture did not run.'
$uris = @(& $support { $script:openedSupportUris.ToArray() })
Assert (($uris -join '|') -ceq 'https://github.com/alienmau/AlienGamer-Mode/issues/new?template=bug_report.yml|https://github.com/alienmau/AlienGamer-Mode/issues/new?template=feature_request.yml|https://github.com/alienmau/AlienGamer-Mode') 'GitHub actions should open only the fixed destinations.'
$agent = Get-Content -LiteralPath (Join-Path $root 'src\AlienGamerModeAgent.ps1') -Raw
Assert ($agent -match '\$supportItem\.Add_Click\(\{\s*Show-LocalSupport\s*\}\)' -and $agent -match 'function Show-LocalSupport[\s\S]*?Show-AGSupportDialog') 'Support is not wired into the tray.'
$setup = Get-Content -LiteralPath (Join-Path $root 'installer\AlienGamerMode.iss') -Raw
$install = Get-Content -LiteralPath (Join-Path $root 'installer\Install-AlienGamerMode.ps1') -Raw
Assert ($setup.Contains('-ProductVersion {#MyAppVersion}') -and $install.Contains("'product-version.txt'),`$ProductVersion")) 'Setup does not pass and persist its own version.'
Write-Output 'PASS: tray support, bilingual diagnostics, safe local save, no private data and explicit GitHub links.'
