Import-Module (Join-Path $PSScriptRoot 'AlienGamer.Localization.psm1') -Scope Local
Import-Module (Join-Path $PSScriptRoot 'AlienGamer.Recovery.psm1') -Scope Local

function Get-AGSupportLink {
    param([ValidateSet('Repository','Issue','Suggestion')][string]$Destination)
    $repository = 'https://github.com/alienmau/AlienGamer-Mode'
    switch ($Destination) {
        'Repository' { $repository }
        'Issue' { "$repository/issues/new?template=bug_report.yml" }
        'Suggestion' { "$repository/issues/new?template=feature_request.yml" }
    }
}

function Get-AGSupportReport {
    param(
        [string]$Language,
        [string]$AppVersion,
        [string]$WindowsBuild,
        [string]$HWiNFOVersion,
        [string]$RainmeterVersion,
        [ValidateSet('None','MonitorStart','EditorOpen','EditorApply','AgentLoop')][string]$Failure = 'None',
        [ValidateSet('Active','Inactive')][string]$Monitor,
        $Incident,
        [datetime]$CapturedAt = [DateTime]::UtcNow
    )
    $translations = Get-AGTranslations -Language $Language
    $labels = $translations.support
    # Never export raw logs, error messages, configuration, paths or inventory.
    $versionPattern = '\A[0-9]{1,5}(?:\.[0-9]{1,5}){1,3}\z'
    $missing = $labels.unknown
    $safeVersion = { param($Value) if ($Value -cmatch $versionPattern) { $Value } else { $missing } }
    $recovery = ConvertTo-AGRecoveryIncident $Incident
    @(
        $labels.reportTitle
        'Schema: 1'
        ('UTC: ' + $CapturedAt.ToUniversalTime().ToString("yyyy-MM-dd'T'HH:mm:ss'Z'", [Globalization.CultureInfo]::InvariantCulture))
        ('AlienGamer Mode: ' + (& $safeVersion $AppVersion))
        ($labels.windowsBuild + ': ' + $(if ($WindowsBuild -cmatch '\A[0-9]{1,6}\z') { $WindowsBuild } else { $missing }))
        ('HWiNFO: ' + (& $safeVersion $HWiNFOVersion))
        ('Rainmeter: ' + (& $safeVersion $RainmeterVersion))
        ($labels.monitor + ': ' + $labels.$Monitor)
        ($labels.lastFailure + ': ' + $labels.$Failure)
        if ($recovery) {
            ''
            $labels.unexpectedClose
            $labels.unknownCause
            ($labels.previousVersion + ': ' + (& $safeVersion $recovery.version))
            ($labels.previousStart + ': ' + $recovery.startedAtUtc)
            ($labels.detectedAt + ': ' + $recovery.detectedAtUtc)
        }
    ) -join "`r`n"
}

function Get-AGSupportDependencyVersion([string]$Path) {
    try {
        if (-not [IO.File]::Exists($Path)) { return }
        $version = [Diagnostics.FileVersionInfo]::GetVersionInfo($Path)
        if ($version.FileMajorPart -gt 0) {
            '{0}.{1}.{2}.{3}' -f $version.FileMajorPart,$version.FileMinorPart,$version.FileBuildPart,$version.FilePrivatePart
        }
    } catch { }
}

function Save-AGSupportReport {
    param([Parameter(Mandatory)][string]$Path,[Parameter(Mandatory)][string]$Report)
    $target = [IO.Path]::GetFullPath($Path)
    $temporary = [IO.Path]::Combine([IO.Path]::GetDirectoryName($target), ('.aliengamer-' + [guid]::NewGuid().ToString('N') + '.tmp'))
    try {
        [IO.File]::WriteAllText($temporary,$Report,[Text.UTF8Encoding]::new($false))
        [IO.File]::Move($temporary,$target)
    } finally {
        if ([IO.File]::Exists($temporary)) { [IO.File]::Delete($temporary) }
    }
}

function Select-AGSupportReportPath($Owner,$Labels,[string]$InitialDirectory) {
    $picker = New-Object Windows.Forms.SaveFileDialog
    try {
        $picker.Title = $Labels.save
        $picker.Filter = $Labels.filter
        $picker.DefaultExt = 'txt'
        $picker.AddExtension = $true
        $picker.OverwritePrompt = $false
        $picker.RestoreDirectory = $true
        if ($InitialDirectory) { $picker.InitialDirectory = $InitialDirectory }
        $picker.FileName = 'AlienGamer-diagnostico-' + [DateTime]::Now.ToString('yyyyMMdd-HHmmss') + '.txt'
        if ($picker.ShowDialog($Owner) -eq 'OK') { return $picker.FileName }
    } finally { $picker.Dispose() }
}

function New-AGSupportDialog {
    param([string]$Language,[string]$Report,[switch]$UnexpectedCloseNotice,[switch]$LocalTest)
    Import-Module (Join-Path $PSScriptRoot 'AlienGamer.UI.psm1') -Scope Local
    $labels = (Get-AGTranslations -Language $Language).support
    $form = New-Object Windows.Forms.Form
    $form.Text = if ($LocalTest) { $labels.title + ' [Recovery Test]' } else { $labels.title }
    $form.StartPosition = 'CenterScreen'
    $form.AutoScaleMode = 'Dpi'
    $form.ClientSize = New-Object Drawing.Size(600,430)
    $form.MinimumSize = New-Object Drawing.Size(500,400)
    $form.MinimizeBox = $false
    $form.ShowInTaskbar = [bool]$LocalTest

    $layout = New-Object Windows.Forms.TableLayoutPanel
    $layout.Dock = 'Fill'
    $layout.Padding = New-Object Windows.Forms.Padding(18)
    $layout.ColumnCount = 1
    $layout.RowCount = 5
    foreach ($type in @('AutoSize','AutoSize','Percent','AutoSize','AutoSize')) {
        $style = New-Object Windows.Forms.RowStyle
        $style.SizeType = $type
        if ($type -eq 'Percent') { $style.Height = 100 }
        [void]$layout.RowStyles.Add($style)
    }
    $form.Controls.Add($layout)
    $heading = New-Object Windows.Forms.Label
    $heading.Name = 'SupportHeading'
    $heading.Text = if ($UnexpectedCloseNotice) { $labels.unexpectedClose } else { $labels.reportTitle }
    $heading.AutoSize = $true
    $layout.Controls.Add($heading,0,0)
    $notice = New-Object Windows.Forms.TextBox
    $notice.Text = $labels.notice
    $notice.ReadOnly = $true
    $notice.Multiline = $true
    $notice.BorderStyle = 'None'
    $notice.Dock = 'Top'
    $notice.Height = 48
    $notice.TabStop = $false
    $layout.Controls.Add($notice,0,1)
    $preview = New-Object Windows.Forms.TextBox
    $preview.Name = 'SupportPreview'
    $preview.Text = $Report
    $preview.AccessibleName = $labels.reportTitle
    $preview.ReadOnly = $true
    $preview.Multiline = $true
    $preview.ScrollBars = 'Vertical'
    $preview.Dock = 'Fill'
    $layout.Controls.Add($preview,0,2)

    $actions = New-Object Windows.Forms.FlowLayoutPanel
    $actions.Dock = 'Fill'
    $actions.AutoSize = $true
    $actions.AutoSizeMode = 'GrowAndShrink'
    $layout.Controls.Add($actions,0,3)
    $saveStatus = New-Object Windows.Forms.Label
    $saveStatus.Name = 'SaveStatus'
    $saveStatus.AutoSize = $true
    $saveStatus.AccessibleRole = 'StatusBar'
    $layout.Controls.Add($saveStatus,0,4)
    $keys = if ($LocalTest) { @('save','close') } else { @('save','issue','suggestion','repository','close') }
    foreach ($key in $keys) {
        $button = New-Object Windows.Forms.Button
        $button.Name = $key
        $button.Text = $labels.$key
        $button.AutoSize = $true
        $button.MinimumSize = New-Object Drawing.Size(0,34)
        $actions.Controls.Add($button)
    }
    $close = $form.Controls.Find('close',$true)[0]
    $close.DialogResult = 'Cancel'
    $form.CancelButton = $close
    Set-AGWindowTheme $form
    Set-AGPrimaryButton ($form.Controls.Find('save',$true)[0])
    return $form
}

function Show-AGSupportDialog {
    param(
        [string]$Language,[string]$AppRoot,[string]$HWiNFOPath,[string]$RainmeterPath,
        [ValidateSet('Active','Inactive')][string]$Monitor,
        [ValidateSet('None','MonitorStart','EditorOpen','EditorApply','AgentLoop')][string]$Failure = 'None',
        $Incident,
        [switch]$UnexpectedCloseNotice,
        [switch]$LocalTest
    )
    $labels = (Get-AGTranslations -Language $Language).support
    $version = try { [IO.File]::ReadAllText((Join-Path $AppRoot 'product-version.txt')).Trim() } catch { '' }
    $build = try { (Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -Name CurrentBuildNumber).CurrentBuildNumber } catch { '' }
    $report = Get-AGSupportReport -Language $Language -AppVersion $version -WindowsBuild $build `
        -HWiNFOVersion (Get-AGSupportDependencyVersion $HWiNFOPath) -RainmeterVersion (Get-AGSupportDependencyVersion $RainmeterPath) `
        -Monitor $Monitor -Failure $Failure -Incident $Incident
    $form = New-AGSupportDialog -Language $Language -Report $report -UnexpectedCloseNotice:$UnexpectedCloseNotice -LocalTest:$LocalTest
    $saveFolder = if ($LocalTest) { $AppRoot }
    $form.Controls.Find('save',$true)[0].Add_Click({
        $status = $form.Controls.Find('SaveStatus',$true)[0]
        $status.Text = ''
        try {
            $target = Select-AGSupportReportPath $form $labels $saveFolder
            if ($target) {
                Save-AGSupportReport -Path $target -Report $report
                $status.Text = $labels.saved
            }
        } catch {
            $status.Text = $labels.saveError
        }
    })
    foreach ($destination in @('Issue','Suggestion','Repository')) {
        $button = $form.Controls.Find($destination.ToLowerInvariant(),$true)[0]
        if (!$button) { continue }
        $button.Tag = $destination
        $button.Add_Click({
            param($sender,$eventArgs)
            try { Start-Process -FilePath (Get-AGSupportLink -Destination $sender.Tag) -ErrorAction Stop }
            catch { [void][Windows.Forms.MessageBox]::Show($form,$labels.browserError,$labels.title) }
        })
    }
    try { [void]$form.ShowDialog() } finally { $form.Dispose() }
}

Export-ModuleMember -Function Get-AGSupportLink,Get-AGSupportReport,Save-AGSupportReport,New-AGSupportDialog,Show-AGSupportDialog
