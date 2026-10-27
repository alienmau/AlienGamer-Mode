$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $root 'src\AlienGamer.MultiDisplay.psm1') -Force
$directory=Join-Path $root ('build\tests\layout-save-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $directory|Out-Null
$ConfigPath=Join-Path $directory 'config.json'
$ast=[Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'src\Show-AlienGamerLayoutEditor.ps1'),[ref]$null,[ref]$null)
foreach($name in @('Set-Property','Get-Module','Test-MobileOutputEnabled','Save-Configuration')){
    $node=$ast.Find({param($n)$n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name},$true)
    Invoke-Expression $node.Extent.Text
}
function Write-EditorTrace($Message){}
function Get-GeometryIssue($View){return ''}
function T($Name){return $Name}
foreach($desktopEnabled in @($false,$true)){
    $config=Get-Content (Join-Path $root 'config\AlienGamerMode.default.json') -Raw|ConvertFrom-Json
    $views=New-Object 'System.Collections.Generic.List[object]'
    $views.Add((New-AGDisplayView -Enabled $desktopEnabled))
    $views[0].background.mode='thermal'
    $disk=$config|ConvertTo-Json -Depth 24|ConvertFrom-Json
    $disk.mobileView.enabled=$true
    $disk.mobileView.token='fixture-updated-token'
    Set-Property $disk 'hardwareRevision' 'changed-after-editor-opened'
    $disk.language='en-US'
    $disk|ConvertTo-Json -Depth 24|Set-Content -LiteralPath $ConfigPath -Encoding UTF8
    # Thermal -> custom color, with mobile-only and desktop+mobile outputs.
    $views[0].background.mode='manual';$views[0].background.color='0,112,20'
    Save-Configuration
    $saved=Get-Content -LiteralPath $ConfigPath -Raw|ConvertFrom-Json
    if($saved.hardwareRevision-ne'changed-after-editor-opened'-or$saved.language-ne'en-US'){throw 'Layout save overwrote newer non-layout configuration.'}
    if($saved.displayViews[0].background.mode-ne'manual'-or$saved.displayViews[0].background.color-ne'0,112,20'){throw 'Custom background was not saved.'}
    if($saved.displayViews[0].enabled-ne$desktopEnabled-or$saved.mobileView.token-ne'fixture-updated-token'){throw 'Output/mobile preference changed.'}
    # A failed disk read must not replace the configuration with an old snapshot.
    [IO.File]::WriteAllText($ConfigPath,'{invalid json')
    $rejected=$false;try{Save-Configuration}catch{$rejected=$true}
    if(-not$rejected-or[IO.File]::ReadAllText($ConfigPath)-ne'{invalid json'){throw 'Unreadable configuration was overwritten.'}
}
'PASS: background thermal/custom save, mobile-only/both, newer hardware/language preservation, failed-read safety.'
