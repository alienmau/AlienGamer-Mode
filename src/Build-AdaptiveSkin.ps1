param(
    [string]$ProfilePath = (Join-Path $PSScriptRoot '..\build\AlienGamerMode.profile.json'),
    [string]$TemplatePath = (Join-Path $PSScriptRoot 'skin\AlienGamerMode.Template.ini'),
    [string]$OutputDirectory = (Join-Path $PSScriptRoot '..\build\Skin\AlienGamerMode'),
    [string]$InstallRoot = $PSScriptRoot
)

$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'AlienGamer.Localization.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'AlienGamer.MultiDisplay.psm1') -Force
$profile = Get-Content -LiteralPath $ProfilePath -Raw | ConvertFrom-Json
$language = Resolve-AGLanguage $(if ($profile.language) { [string]$profile.language } else { 'es-MX' })
$ui = Get-AGTranslations -Language $language
$text = (Get-Content -LiteralPath $TemplatePath -Raw -Encoding UTF8) -replace '\r\n?',"`n"
# Los metros del temporizador van al final del archivo para quedar por encima
# del fondo y de los bloques de sensores, con su zona de clic al frente.
$timerSections = [regex]::Match($text,'(?ms)^\[SessionTimer\].*?(?=^\[MeterBackground\])')
if ($timerSections.Success) {
    $text = $text.Remove($timerSections.Index,$timerSections.Length).TrimEnd() + "`r`n`r`n" + $timerSections.Value
}
$waveShapes=2..160 | ForEach-Object { "Shape$_=Line 130,130,130,130 | StrokeWidth 3 | Stroke Color 0,0,0,0" }
$text=$text.Replace(';__TIMER_WAVE_SHAPES__',($waveShapes -join "`r`n"))
$layout = if ($profile.PSObject.Properties['layout']) { $profile.layout } else { $null }
$referenceWidth = if ($layout -and $layout.canvas -and $layout.canvas.width) { [double]$layout.canvas.width } else { 1711.0 }
$referenceHeight = if ($layout -and $layout.canvas -and $layout.canvas.height) { [double]$layout.canvas.height } else { 1023.0 }
$monitor = $profile.monitor
if (-not $monitor) { throw 'El perfil no contiene un monitor de destino.' }
$scale = [Math]::Min([double]$monitor.width / $referenceWidth, [double]$monitor.height / $referenceHeight)
$offsetX = [Math]::Floor(([double]$monitor.width - $referenceWidth * $scale) / 2)
$offsetY = [Math]::Floor(([double]$monitor.height - $referenceHeight * $scale) / 2)
$matrix = ('{0:0.######};0;0;{0:0.######};{1};{2}' -f $scale, $offsetX, $offsetY)

$moduleDefaults = Get-AGModuleDefinitions
function Get-LayoutModule([string]$Name) {
    if (-not $layout -or -not $layout.modules) { return $null }
    $property=$layout.modules.PSObject.Properties[$Name]
    if($property){return $property.Value}
    return $null
}
$timerLayout=Get-LayoutModule 'timer'
$timerEnabled=if($timerLayout -and [bool]$timerLayout.visible){'1'}else{'0'}
$text=[regex]::Replace($text,'(?ms)(^\[SessionTimer\].*?^Language=[^\r\n]+)',{param($m)$m.Groups[1].Value+"`r`nEnabled=$timerEnabled"},1)
function Get-SectionModule([string]$SectionName) {
    if($SectionName -match '^(?:MeterTitle|MeterSignature|MeterSubtitle)$'){return 'header'}
    if($SectionName -match '^(?:ClockDigit[1-6]|ClockColons)$'){return 'clock'}
    if($SectionName -match '^Timer'){return 'timer'}
    if($SectionName -match '^(?:MeterRecordButton|MeterRecordingDot|MeterRecordLabel|MeterOffButton|MeterOffLabel)$'){return 'controls'}
    if($SectionName -match '^(?:Block_RAM|Tab_RAM|Outline_RAM|BG2_RAM|MeterTempGroup|Ring_MeasureRAM|Value_MeasureRAM|Label_MeasureRAM)$'){return 'ram'}
    if($SectionName -match '^(?:Block_VRAM|Tab_VRAM|Outline_VRAM|MeterVRAMGroup|Ring_VRAM|Value_VRAM|Label_VRAM)$'){return 'vram'}
    if($SectionName -match '^(?:Block_USE|Tab_USE|Outline_(?:GPUUSE|CPUUSE)|BG2_(?:GPUUSE|CPUUSE)|MeterUseGroup|Ring_(?:GPU_USE|CPU_USE)|Value_(?:GPU_USE|CPU_USE)|Label_(?:GPU_USE|CPU_USE))$'){return 'system'}
    if($SectionName -match '^(?:Block_TEMP|Tab_TEMP|Outline_(?:SSD|GPU|CPU|MAX)|BG2_(?:SSD|GPU|CPU|MAX)|MeterTempGroup3|(?:Ring|Value|Label)_(?:GPU_TEMP|CPU_TEMP|SSD_TEMP|CORE_MAX)|PowerLimit_(?:CPU|GPU))$'){return 'temperatures'}
    if($SectionName -match '^(?:GameStatusBackground|FPSLabel|FPSValue|FrameTimeLabel|FrameTimeValue|FrameTimeStatus|FrameTimeHelpCircle|FrameTimeHelpText|AlertCPUText|AlertGPUText|AlertPowerText|AlertCPUBackground|AlertGPUBackground|AlertPowerBackground|AlertCPUActive|AlertGPUActive|AlertPowerActive)$'){return 'performance'}
    if($SectionName -match '^(?:Block_CORES|Tab_CORES|MeterCoresTitle|MeterCoresLegend|(?:CorePowerGlow|Outline_CORE|Ring_CORETEMP|Value_CORETEMP|Label_CORETEMP)\d+)$'){return 'processors'}
    return $null
}
function Get-ModuleMatrix([string]$Name) {
    $module=Get-LayoutModule $Name
    if(-not $module){return $matrix}
    $default=$moduleDefaults[$Name]
    $moduleWidth=if($module.PSObject.Properties['width']){[double]$module.width}else{[double]$default.width}
    $moduleHeight=if($module.PSObject.Properties['height']){[double]$module.height}else{[double]$default.height}
    $localScale=[Math]::Min($moduleWidth/[double]$default.width,$moduleHeight/[double]$default.height)
    $renderScale=$scale*$localScale
    $tx=$offsetX+([double]$module.x*$scale)-([double]$default.x*$renderScale)
    $ty=$offsetY+([double]$module.y*$scale)-([double]$default.y*$renderScale)
    return ('{0:0.######};0;0;{0:0.######};{1};{2}' -f $renderScale,$tx,$ty)
}
function Get-ModuleShiftMatrix([string]$Name,[double]$ShiftX,[double]$ShiftY) {
    $module=Get-LayoutModule $Name
    $default=$moduleDefaults[$Name]
    if(-not $module){return ('{0:0.######};0;0;{0:0.######};{1};{2}' -f $scale,($offsetX+$ShiftX),($offsetY+$ShiftY))}
    $moduleWidth=if($module.PSObject.Properties['width']){[double]$module.width}else{[double]$default.width}
    $moduleHeight=if($module.PSObject.Properties['height']){[double]$module.height}else{[double]$default.height}
    $localScale=[Math]::Min($moduleWidth/[double]$default.width,$moduleHeight/[double]$default.height)
    $renderScale=$scale*$localScale
    $tx=$offsetX+([double]$module.x*$scale)-([double]$default.x*$renderScale)+$ShiftX
    $ty=$offsetY+([double]$module.y*$scale)-([double]$default.y*$renderScale)+$ShiftY
    return ('{0:0.######};0;0;{0:0.######};{1};{2}' -f $renderScale,$tx,$ty)
}

$backgroundEffect = if ($profile.appearance -and $profile.appearance.backgroundEffect) { $profile.appearance.backgroundEffect } else { $null }
$backgroundEnabled = if ($null -ne $backgroundEffect -and $null -ne $backgroundEffect.enabled) { [bool]$backgroundEffect.enabled } else { $true }
$backgroundMode = if ($backgroundEffect -and [string]$backgroundEffect.mode -in @('manual','thermal')) { [string]$backgroundEffect.mode } else { 'manual' }
$backgroundParticleCount = if ($backgroundEffect -and $null -ne $backgroundEffect.particleCount) { [Math]::Max(8, [Math]::Min(48, [int]$backgroundEffect.particleCount)) } else { 26 }
$backgroundSpeed = if ($backgroundEffect -and $null -ne $backgroundEffect.speed) { [Math]::Max(0.2, [Math]::Min(1.5, [double]$backgroundEffect.speed)) } else { 0.65 }
$backgroundSizeScale = if ($backgroundEffect -and $null -ne $backgroundEffect.sizeScale) { [Math]::Max(0.7, [Math]::Min(1.6, [double]$backgroundEffect.sizeScale)) } else { 1.0 }
$backgroundColor = if ($backgroundEffect -and ([string]$backgroundEffect.color) -match '^\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*$') {
    '{0},{1},{2}' -f [Math]::Min(255,[int]$Matches[1]), [Math]::Min(255,[int]$Matches[2]), [Math]::Min(255,[int]$Matches[3])
} else { '255,112,20' }
$backgroundFps = if ($backgroundEffect -and $null -ne $backgroundEffect.updateFps) { [Math]::Max(2, [Math]::Min(10, [int]$backgroundEffect.updateFps)) } else { 10 }
$backgroundGpuProtection = if ($backgroundEffect -and $null -ne $backgroundEffect.gpuProtectionThreshold) { [Math]::Max(70, [Math]::Min(98, [int]$backgroundEffect.gpuProtectionThreshold)) } else { 88 }
$backgroundThermalMinimum = if ($backgroundEffect -and $null -ne $backgroundEffect.thermalMinimumParticles) { [Math]::Max(4, [Math]::Min(16, [int]$backgroundEffect.thermalMinimumParticles)) } else { 8 }
$backgroundThermalMaximum = if ($backgroundEffect -and $null -ne $backgroundEffect.thermalMaximumParticles) { [Math]::Max($backgroundThermalMinimum, [Math]::Min(40, [int]$backgroundEffect.thermalMaximumParticles)) } else { 32 }
$backgroundThermalSpeed = if ($backgroundEffect -and $null -ne $backgroundEffect.thermalBaseSpeed) { [Math]::Max(0.2, [Math]::Min(1.2, [double]$backgroundEffect.thermalBaseSpeed)) } else { 0.75 }
$backgroundThermalSize = if ($backgroundEffect -and $null -ne $backgroundEffect.thermalSizeScale) { [Math]::Max(0.7, [Math]::Min(1.3, [double]$backgroundEffect.thermalSizeScale)) } else { 1.0 }
$backgroundDivider = [Math]::Max(1, [Math]::Round(10 / $backgroundFps))
$processorPanelVisible = if ($profile.features -and $null -ne $profile.features.processorPanelVisible) { [bool]$profile.features.processorPanelVisible } else { $true }
$performancePanelVisible = if ($profile.features -and $null -ne $profile.features.performancePanelVisible) { [bool]$profile.features.performancePanelVisible } else { $true }
$clockVisible = if ($profile.features -and $null -ne $profile.features.clock) { [bool]$profile.features.clock } else { $true }
$compactOverlay = if ($profile.features -and $null -ne $profile.features.compactOverlay) { [bool]$profile.features.compactOverlay } else { $false }
if($compactOverlay){$processorPanelVisible=$false;$performancePanelVisible=$true;$clockVisible=$false}

# La interfaz anima a 10 FPS, pero sensores y cálculos conservan su cadencia
# original. ClockScript queda a 10 FPS y evita reconstruir dígitos sin cambios.
$text = [regex]::Replace($text, '(?m)^UpdateDivider=(\d+)$', {
    param($match)
    'UpdateDivider=' + ([int]$match.Groups[1].Value * 10)
})
$text = [regex]::Replace($text, '(?ms)(^\[ClockScript\].*?^UpdateDivider=)\d+', '${1}1', 1)
$text = [regex]::Replace($text, '(?ms)(^\[SessionTimer\].*?^UpdateDivider=)\d+', '${1}1', 1)
$text = [regex]::Replace($text, '(?ms)(^\[SessionTimer\].*?^Language=)[^\r\n]+', { param($m) $m.Groups[1].Value + $language }, 1)
$text = [regex]::Replace($text, '(?ms)(^\[BackgroundScript\].*?^UpdateDivider=)\d+', { param($m) $m.Groups[1].Value + $backgroundDivider }, 1)
$text = [regex]::Replace($text, '(?ms)(^\[SMOOTH_[^\]]+\].*?^UpdateDivider=)\d+', '${1}1')

$text = $text -replace '(?m)^WindowX=.*$', ('WindowX={0}' -f [int]$monitor.x)
$text = $text -replace '(?m)^WindowY=.*$', ('WindowY={0}' -f [int]$monitor.y)
$text = $text -replace '(?m)^WindowWidth=.*$', ('WindowWidth={0}' -f [int]$monitor.width)
$text = $text -replace '(?m)^WindowHeight=.*$', ('WindowHeight={0}' -f [int]$monitor.height)
$text = $text -replace '(?m)^KeepOnScreen=.*$', 'KeepOnScreen=0'
$text = $text -replace '(?m)^OnRefreshAction=.*$', ('OnRefreshAction=[!Move {0} {1}][!DeactivateConfig "illustro\Clock"][!DeactivateConfig "illustro\Disk"][!DeactivateConfig "illustro\System"][!DeactivateConfig "illustro\Welcome"][!DeactivateConfig "HWiNFO"]' -f [int]$monitor.x, [int]$monitor.y)
$bridgePort = [int]$profile.bridgePort
$text = [regex]::Replace($text, '(?ms)(^\[HWiNFO_BRIDGE\].*?^URL=http://127\.0\.0\.1:)\d+/', {
    param($match)
    $match.Groups[1].Value + $bridgePort + '/'
}, 1)
$recorderPath = Join-Path $InstallRoot 'AlienGamerEventRecorder.ps1'
$text = $text -replace '(?m)^EventRecorderPath=.*$', ('EventRecorderPath=' + $recorderPath)
$commandPath = Join-Path $InstallRoot 'AlienGamerModeCommand.ps1'
$text = $text -replace '(?m)^CommandPath=.*$', ('CommandPath=' + $commandPath)
$launcherPath = Join-Path $InstallRoot 'AlienGamerModeLauncher.vbs'
$text = $text -replace '(?m)^LauncherPath=.*$', ('LauncherPath=' + $launcherPath)
$text = $text -replace '(?m)^BridgeUrl=.*$', ('BridgeUrl=http://127.0.0.1:' + [int]$profile.bridgePort + '/v2/status')
$backgroundSize = "0,0,$([int]$monitor.width),$([int]$monitor.height)"
$text = [regex]::Replace($text, '(?ms)(^\[MeterBackground\].*?^Shape=Rectangle )0,0,1711,1023', {
    param($match)
    $match.Groups[1].Value + $backgroundSize
}, 1)

$model = ("$($profile.computer.manufacturer) $($profile.computer.model)").Trim().ToUpperInvariant()
if (-not $model) { $model = $profile.computer.name.ToUpperInvariant() }
$subtitleSuffix = [string]$ui.skin.subtitle
$appTitle = if ($profile.labels.appTitle) { [string]$profile.labels.appTitle } else { 'ALIENGAMER MODE' }
$signature = if ($profile.labels.signature) { [string]$profile.labels.signature } else { 'by Alienmau' }
$text = [regex]::Replace($text, '(?ms)(^\[MeterTitle\].*?^Text=)[^\r\n]*', { param($m) $m.Groups[1].Value + $appTitle }, 1)
$text = [regex]::Replace($text, '(?ms)(^\[MeterSignature\].*?^Text=)[^\r\n]*', { param($m) $m.Groups[1].Value + $signature }, 1)
$text = [regex]::Replace($text, '(?ms)(^\[MeterSubtitle\].*?^Text=)[^\r\n]*', { param($m) $m.Groups[1].Value + $model + '  /  ' + $subtitleSuffix }, 1)
$storageLabel = if ($profile.storageLabel -eq 'UNIDAD') { [string]$ui.skin.storageFallback } else { [string]$profile.storageLabel }
$text = $text -replace '(?m)^Text=SSD$', ('Text={0}' -f $storageLabel)

function Set-MeterText([string]$Section,[string]$Value) {
    $script:text = [regex]::Replace($script:text, '(?ms)(^\[' + [regex]::Escape($Section) + '\].*?^Text=)[^\r\n]*', { param($m) $m.Groups[1].Value + $Value }, 1)
}
function Set-MeterTooltip([string]$Section,[string]$Value) {
    $script:text = [regex]::Replace($script:text, '(?ms)(^\[' + [regex]::Escape($Section) + '\].*?^ToolTipText=)[^\r\n]*', { param($m) $m.Groups[1].Value + $Value }, 1)
}
Set-MeterText 'MeterUseGroup' ([string]$ui.skin.systemUse)
Set-MeterText 'MeterTempGroup3' ([string]$ui.skin.temperatures)
Set-MeterText 'PowerLimit_CPU' ([string]$ui.skin.powerLimit)
Set-MeterText 'PowerLimit_GPU' ([string]$ui.skin.powerLimit)
Set-MeterText 'MeterCoresTitle' ([string]$ui.skin.processorsLoad)
Set-MeterText 'FrameTimeStatus' ([string]$ui.skin.notAvailable)
Set-MeterText 'MeterRecordLabel' ([string]$ui.skin.recordEvent)
Set-MeterTooltip 'FrameTimeHelpCircle' ([string]$ui.skin.frameTimeHelp)
Set-MeterTooltip 'FrameTimeHelpText' ([string]$ui.skin.frameTimeHelp)
Set-MeterTooltip 'MeterRecordButton' ([string]$ui.skin.recordTooltip)
Set-MeterTooltip 'MeterOffButton' ([string]$ui.skin.offTooltip)
Set-MeterTooltip 'MeterOffLabel' ([string]$ui.skin.offTooltip)
Set-MeterTooltip 'TimerConfigureHit' ([string]$ui.skin.timerConfigureTooltip)
$text = $text.Replace('Text "N/D"', ('Text "' + [string]$ui.skin.notAvailable + '"'))
$text = $text.Replace('Text "¡EXCELENTE!"', ('Text "' + [string]$ui.skin.excellent + '"'))
$text = $text.Replace('Text "FLUIDO"', ('Text "' + [string]$ui.skin.smooth + '"'))
$text = $text.Replace('Text "ATENCIÓN"', ('Text "' + [string]$ui.skin.attention + '"'))
$text = $text.Replace('Text "BAJA FLUIDEZ"', ('Text "' + [string]$ui.skin.lowFluidity + '"'))
if ($profile.appearance) {
    $colorMap = [ordered]@{ Bg='background'; PCore='performanceCore'; ECore='efficiencyCore'; Green='genericCore'; NvidiaGreen='nvidiaGreen' }
    foreach ($entry in $colorMap.GetEnumerator()) {
        $value = $profile.appearance.($entry.Value)
        if ($value) { $text = [regex]::Replace($text, '(?m)^' + $entry.Key + '=.*$', ($entry.Key + '=' + $value), 1) }
    }
}
$text = [regex]::Replace($text, '(?m)^BackgroundEffectEnabled=.*$', ('BackgroundEffectEnabled=' + $(if ($backgroundEnabled) { '1' } else { '0' })), 1)
$text = [regex]::Replace($text, '(?m)^BackgroundEffectMode=.*$', ('BackgroundEffectMode=' + $backgroundMode), 1)
$text = [regex]::Replace($text, '(?m)^BackgroundParticleCount=.*$', ('BackgroundParticleCount=' + $backgroundParticleCount), 1)
$text = [regex]::Replace($text, '(?m)^BackgroundParticleSpeed=.*$', ('BackgroundParticleSpeed=' + $backgroundSpeed.ToString('0.00', [Globalization.CultureInfo]::InvariantCulture)), 1)
$text = [regex]::Replace($text, '(?m)^BackgroundParticleSize=.*$', ('BackgroundParticleSize=' + $backgroundSizeScale.ToString('0.00', [Globalization.CultureInfo]::InvariantCulture)), 1)
$text = [regex]::Replace($text, '(?m)^BackgroundParticleColor=.*$', ('BackgroundParticleColor=' + $backgroundColor), 1)
$text = [regex]::Replace($text, '(?m)^BackgroundGpuProtection=.*$', ('BackgroundGpuProtection=' + $backgroundGpuProtection), 1)
$text = [regex]::Replace($text, '(?m)^BackgroundThermalMinimum=.*$', ('BackgroundThermalMinimum=' + $backgroundThermalMinimum), 1)
$text = [regex]::Replace($text, '(?m)^BackgroundThermalMaximum=.*$', ('BackgroundThermalMaximum=' + $backgroundThermalMaximum), 1)
$text = [regex]::Replace($text, '(?m)^BackgroundThermalSpeed=.*$', ('BackgroundThermalSpeed=' + $backgroundThermalSpeed.ToString('0.00', [Globalization.CultureInfo]::InvariantCulture)), 1)
$text = [regex]::Replace($text, '(?m)^BackgroundThermalSize=.*$', ('BackgroundThermalSize=' + $backgroundThermalSize.ToString('0.00', [Globalization.CultureInfo]::InvariantCulture)), 1)

$particleMeters = New-Object Text.StringBuilder
foreach ($particleIndex in 1..48) {
    [void]$particleMeters.AppendLine(@"
[Particle$particleIndex]
Meter=Image
ImageName=#@#ParticleGlow.png
X=-100
Y=-100
W=12
H=12
ImageTint=#BackgroundParticleColor#
ImageAlpha=0
PreserveAspectRatio=1
Group=AmbientParticles
DynamicVariables=1
"@)
}
$text = $text.Replace(';__PARTICLE_METERS__', $particleMeters.ToString().TrimEnd())

$coreCount = @($profile.cores).Count
$hasCorePower = @($profile.cores | Where-Object { $_.powerLimit.available }).Count -gt 0
$totalFields = 14 + $coreCount
if ($hasCorePower) {
    $totalFields += $coreCount
    $text = $text.Replace("URL=http://127.0.0.1:$bridgePort/`n", "URL=http://127.0.0.1:$bridgePort/skin/core-power`n")
    $text = $text.Replace("[Variables]`n", "[Variables]`nCorePowerData=0`n")
    $text = $text.Replace("Timeout=3`n", @"
Timeout=3
FinishAction=[!SetVariable CorePowerData 1]
OnConnectErrorAction=[!SetVariable CorePowerData 0]
OnRegExpErrorAction=[!SetVariable CorePowerData 0]

"@)
}
$capture = '(-?[0-9]+(?:\.[0-9]+)?)'
$regexp = '(?si)^' + ((1..$totalFields | ForEach-Object { $capture }) -join '\|') + '$'
$text = [regex]::Replace($text, '(?m)^RegExp=.*$', ('RegExp=' + $regexp), 1)

$tailIndex = 7 + $coreCount
$tailNames = @('VRAM_USED_MB','VRAM_FREE_MB','FPS_GAME','FRAME_TIME','CPU_THERMAL_ALERT','GPU_THERMAL_ALERT','CPU_POWER_ALERT','GPU_POWER_ALERT')
for ($i = 0; $i -lt $tailNames.Count; $i++) {
    $sectionPattern = '(?ms)(^\[' + [regex]::Escape($tailNames[$i]) + '\].*?^StringIndex=)\d+'
    $stringIndex = $tailIndex + $i
    $text = [regex]::Replace($text, $sectionPattern, { param($m) $m.Groups[1].Value + $stringIndex }, 1)
}

$physical = [int]$profile.cpu.physicalCores
$logical = [int]$profile.cpu.logicalProcessors
$monitored = $coreCount
$pPhysical = [int]$profile.displaySummary.performancePhysicalCores
$ePhysical = [int]$profile.displaySummary.efficiencyPhysicalCores
$legend = if ($pPhysical + $ePhysical -gt 0) {
    "$physical $($ui.skin.physicalCores) / $logical $($ui.skin.threads)  |  $pPhysical $($ui.skin.performanceCores)  |  $ePhysical $($ui.skin.efficiencyCores)"
} else {
    "$physical $($ui.skin.physicalCores) / $logical $($ui.skin.threads)  |  $monitored $($ui.skin.logicalProcessors)"
}
$text = [regex]::Replace($text, '(?ms)(^\[MeterCoresLegend\].*?^Text=)[^\r\n]*', { param($m) $m.Groups[1].Value + $legend }, 1)

$coreSectionPattern = '(?ms)^\[(?:CORETEMP|COREUSE|Outline_CORE|BG_CORETEMP|Ring_CORETEMP|Value_CORETEMP|Label_CORETEMP|Use_CORETEMP)\d+\].*?(?=^\[|\z)'
$text = [regex]::Replace($text, $coreSectionPattern, '')

foreach ($measureName in @('GPU_TEMP','GPU_USE','CPU_TEMP','CPU_USE','SSD_TEMP','CORE_MAX','VRAM_USED_MB','VRAM_FREE_MB','FPS_GAME',
    'Display_GPU_TEMP','Display_CPU_TEMP','Display_SSD_TEMP','Display_CORE_MAX')) {
    $sectionPattern = '(?ms)(^\[' + $measureName + '\].*?)(?=^\[|\z)'
    $text = [regex]::Replace($text, $sectionPattern, {
        param($match)
        if ($match.Value -match '(?m)^Substitute=') { return $match.Value }
        return $match.Value.TrimEnd("`r","`n") + "`r`nSubstitute=`"-1`":`"$($ui.skin.notAvailable)`"`r`n`r`n"
    }, 1)
}

if ($coreCount -gt 0) {
    $rows = if ($coreCount -le 12) { 1 } elseif ($coreCount -le 24) { 2 } elseif ($coreCount -le 36) { 3 } else { 4 }
    $cols = [Math]::Ceiling($coreCount / $rows)
    $left = 40.0; $right = 1670.0; $top = 655.0; $bottom = 995.0
    $cellW = ($right - $left) / $cols
    $cellH = ($bottom - $top) / $rows
    $size = [Math]::Floor([Math]::Min(100, [Math]::Max(52, [Math]::Min($cellW - 12, $cellH - 38))))
    $radius = [Math]::Floor($size * 0.43)
    $lineStart = [Math]::Floor($radius * 0.78)
    $generated = New-Object Text.StringBuilder
    for ($i = 0; $i -lt $coreCount; $i++) {
        $core = $profile.cores[$i]
        $row = [Math]::Floor($i / $cols)
        $col = $i % $cols
        $x = [Math]::Round($left + $col * $cellW + ($cellW - $size) / 2)
        $rowOffset = if ($row -eq 0) { 35 } else { 5 }
        $y = [Math]::Round($top + $row * $cellH + $rowOffset)
        $cx = [Math]::Round($x + $size / 2)
        $cy = [Math]::Round($y + $size / 2)
        # Keep the caption clear of the ring when the processor grid is dense.
        $labelInside = $size -ge 96
        $valueY = if ($labelInside) { $cy - 4 } else { $cy }
        $labelY = if ($labelInside) { $cy + 9 } else { $y + $size + 15 }
        $valueSize = if ($size -lt 70) { 10 } else { 12 }
        $unitSize = if ($size -lt 70) { 7 } else { 8 }
        $color = if ($core.type -eq 'performance') { '#PCore#' } elseif ($core.type -eq 'efficiency') { '#ECore#' } else { '#Green#' }
        $prefix = if ($core.type -eq 'performance') { 'P-CORE' } elseif ($core.type -eq 'efficiency') { 'E-CORE' } else { 'CORE' }
        $index = [int]$core.logicalIndex
        $stringIndex = 7 + $i
        if ($hasCorePower -and $core.powerLimit.available) {
            $limitIndex = 15 + $coreCount + $i
            $center = [Math]::Round($size / 2)
            [void]$generated.AppendLine(@"

[COREPOWER$i]
Measure=WebParser
URL=[HWiNFO_BRIDGE]
StringIndex=$limitIndex
MinValue=0
MaxValue=1

[CorePowerGlow$i]
Meter=Shape
X=$x
Y=$y
Shape=Ellipse $center,$center,$radius,$radius | Fill Color 0,0,0,0 | StrokeWidth 18 | Stroke Color 255,176,32,32
Shape2=Ellipse $center,$center,$radius,$radius | Fill Color 0,0,0,0 | StrokeWidth 11 | Stroke Color 255,176,32,110
Hidden=((#CorePowerData# <> 1) || ([COREPOWER$i] <> 1))
ToolTipText=$($ui.skin.powerLimit)
DynamicVariables=1
UpdateDivider=10
"@)
        }
        [void]$generated.AppendLine(@"

[COREUSE$i]
Measure=WebParser
URL=[HWiNFO_BRIDGE]
StringIndex=$stringIndex
DynamicVariables=1
MinValue=0
MaxValue=100
UpdateDivider=10
AverageSize=3

[SMOOTH_COREUSE$i]
Measure=Script
ScriptFile=#@#RingAnimator.lua
TargetMeasure=COREUSE$i
Smoothing=0.38
MinValue=0
MaxValue=100
UpdateDivider=1

[Outline_CORE$i]
Meter=Shape
Shape=Ellipse $([Math]::Round($size/2)),$([Math]::Round($size/2)),$radius,$radius | Fill Color 0,0,0,0 | StrokeWidth 6 | Stroke Color 125,135,155,180
X=$x
Y=$y

[Ring_CORETEMP$i]
Meter=Roundline
MeasureName=SMOOTH_COREUSE$i
X=$x
Y=$y
W=$size
H=$size
StartAngle=4.7124
RotationAngle=6.2832
LineLength=$radius
LineStart=$lineStart
LineColor=$color
Solid=1
AntiAlias=1

[Value_CORETEMP$i]
Meter=String
MeasureName=COREUSE$i
X=$cx
Y=$valueY
StringAlign=CenterCenter
Text=%1%
InlineSetting=Size | $unitSize
InlinePattern=%$
NumOfDecimals=1
FontFace=Segoe UI Semibold
FontSize=$valueSize
FontColor=#Text#
AntiAlias=1

[Label_CORETEMP$i]
Meter=String
X=$cx
Y=$labelY
StringAlign=CenterCenter
Text=$prefix $index
FontFace=Segoe UI
StringStyle=Bold
FontSize=9
FontColor=255,255,255,255
AntiAlias=1
"@)
    }
    $text += $generated.ToString()
}

# Mark optional visual modules before applying the common responsive transform.
$processorMeters = '^(?:Block_CORES|Tab_CORES|MeterCoresTitle|MeterCoresLegend|(?:CorePowerGlow|Outline_CORE|Ring_CORETEMP|Value_CORETEMP|Label_CORETEMP)\d+)$'
$performanceMeters = '^(?:GameStatusBackground|FPSLabel|FPSValue|FrameTimeLabel|FrameTimeValue|FrameTimeStatus|FrameTimeHelpCircle|FrameTimeHelpText|AlertCPUText|AlertGPUText|AlertPowerText|AlertCPUBackground|AlertGPUBackground|AlertPowerBackground|AlertCPUActive|AlertGPUActive|AlertPowerActive)$'
$clockMeters = '^(?:ClockDigit[1-6]|ClockColons)$'
$compactDx = -315
$compactDy = -101
$text = [regex]::Replace($text, '(?ms)^\[([^\]]+)\](.*?)(?=^\[|\z)', {
    param($match)
    $block = $match.Value
    $sectionName = $match.Groups[1].Value
    $moduleGroup = $null
    $moduleVisible = $true
    if ($sectionName -match $processorMeters) { $moduleGroup = 'ProcessorPanel'; $moduleVisible = $processorPanelVisible }
    elseif ($sectionName -match $performanceMeters) { $moduleGroup = 'PerformancePanel'; $moduleVisible = $performancePanelVisible }
    elseif ($sectionName -match $clockMeters) { $moduleGroup = 'ClockPanel'; $moduleVisible = $clockVisible }
    $layoutModuleName=Get-SectionModule $sectionName
    if($layoutModuleName){
        $layoutModule=Get-LayoutModule $layoutModuleName
        if($layoutModule){$moduleVisible=[bool]$layoutModule.visible}
        elseif($layoutModuleName -eq 'timer'){$moduleVisible=$false}
        $layoutGroup='Module_'+$layoutModuleName
        if($moduleGroup){$moduleGroup+='|'+$layoutGroup}else{$moduleGroup=$layoutGroup}
    }
    if($compactOverlay -and $sectionName -match $performanceMeters -and $block -match '(?m)^Meter='){
        if($sectionName -eq 'GameStatusBackground'){$block=$block.TrimEnd("`r","`n")+"`r`nX=$compactDx`r`nY=$compactDy`r`n"}
        else{
            $block=[regex]::Replace($block,'(?m)^X=(-?\d+(?:\.\d+)?)$',{param($m)'X='+([double]$m.Groups[1].Value+$compactDx)},1)
            $block=[regex]::Replace($block,'(?m)^Y=(-?\d+(?:\.\d+)?)$',{param($m)'Y='+([double]$m.Groups[1].Value+$compactDy)},1)
        }
    }
    if ($moduleGroup -and $block -match '(?m)^Meter=') {
        if ($block -match '(?m)^Group=') { $block = [regex]::Replace($block, '(?m)^Group=[^\r\n]*', { param($m) $m.Value + '|' + $moduleGroup }, 1) }
        else { $block = $block.TrimEnd("`r","`n") + "`r`nGroup=$moduleGroup`r`n" }
        if (-not $moduleVisible) {
            if ($block -match '(?m)^Hidden=') { $block = [regex]::Replace($block, '(?m)^Hidden=.*$', 'Hidden=1', 1) }
            else { $block = $block.TrimEnd("`r","`n") + "`r`nHidden=1`r`n" }
        }
        if($compactOverlay){
            if($block -match '(?m)^Group='){$block=[regex]::Replace($block,'(?m)^Group=[^\r\n]*',{param($m)$m.Value+'|CompactOnly'},1)}else{$block=$block.TrimEnd("`r","`n")+"`r`nGroup=CompactOnly`r`n"}
        }
        return $block.TrimEnd("`r","`n") + "`r`n`r`n"
    }
    if($compactOverlay -and $block -match '(?m)^Meter=' -and $sectionName -ne 'MeterBackground'){
        if($block -match '(?m)^Hidden='){$block=[regex]::Replace($block,'(?m)^Hidden=.*$','Hidden=1',1)}else{$block=$block.TrimEnd("`r","`n")+"`r`nHidden=1`r`n"}
    }
    if($compactOverlay -and $sectionName -eq 'MeterBackground'){
        if($block -match '(?m)^Hidden='){$block=[regex]::Replace($block,'(?m)^Hidden=.*$','Hidden=1',1)}else{$block=$block.TrimEnd("`r","`n")+"`r`nHidden=1`r`n"}
    }
    return $block
})

# Transform every visual meter as one responsive canvas. The full-screen black
# background remains fixed; content gets a shared group for safe OLED shifting.
$text = [regex]::Replace($text, '(?ms)^\[([^\]]+)\](.*?)(?=^\[|\z)', {
    param($match)
    $block = $match.Value
    $sectionName = $match.Groups[1].Value
    if ($block -match '(?m)^Meter=' -and $sectionName -ne 'MeterBackground') {
        if ($block -match '(?m)^Group=') { $block = [regex]::Replace($block, '(?m)^Group=[^\r\n]*', { param($m) $m.Value + '|OLEDShift' }, 1) }
        else { $block = $block.TrimEnd("`r","`n") + "`r`nGroup=OLEDShift`r`n" }
        $sectionModule=Get-SectionModule $sectionName
        $sectionMatrix=if($sectionModule){Get-ModuleMatrix $sectionModule}else{$matrix}
        if ($block -notmatch '(?m)^TransformationMatrix=') { $block = $block.TrimEnd("`r","`n") + "`r`nTransformationMatrix=$sectionMatrix`r`n" }
        return $block.TrimEnd("`r","`n") + "`r`n`r`n"
    }
    return $block
})

$shift0 = ('{0:0.######};0;0;{0:0.######};{1};{2}' -f $scale, $offsetX, $offsetY)
$shift1 = ('{0:0.######};0;0;{0:0.######};{1};{2}' -f $scale, ($offsetX + 2), ($offsetY + 1))
$shift2 = ('{0:0.######};0;0;{0:0.######};{1};{2}' -f $scale, $offsetX, ($offsetY + 2))
$shift3 = ('{0:0.######};0;0;{0:0.######};{1};{2}' -f $scale, ($offsetX - 2), ($offsetY + 1))
$moduleNames=@('header','clock','timer','controls','ram','vram','system','temperatures','performance','processors')
function Get-PixelShiftAction([string]$BaseMatrix,[double]$ShiftX,[double]$ShiftY) {
    $commands=New-Object 'System.Collections.Generic.List[string]'
    $commands.Add('[!SetOptionGroup OLEDShift TransformationMatrix "'+$BaseMatrix+'"]')
    foreach($moduleName in $moduleNames){
        $moduleMatrix=Get-ModuleShiftMatrix $moduleName $ShiftX $ShiftY
        $commands.Add('[!SetOptionGroup Module_'+$moduleName+' TransformationMatrix "'+$moduleMatrix+'"]')
    }
    $commands.Add('[!UpdateMeterGroup OLEDShift]');$commands.Add('[!Redraw]')
    return ($commands -join '')
}
$shiftAction0=Get-PixelShiftAction $shift0 0 0
$shiftAction1=Get-PixelShiftAction $shift1 2 1
$shiftAction2=Get-PixelShiftAction $shift2 0 2
$shiftAction3=Get-PixelShiftAction $shift3 -2 1
$pixelSection = @"
[PixelShift]
Measure=Calc
Formula=Counter % 4
Counter=0
UpdateDivider=1200
IfCondition=(PixelShift = 0)
IfTrueAction=$shiftAction0
IfCondition2=(PixelShift = 1)
IfTrueAction2=$shiftAction1
IfCondition3=(PixelShift = 2)
IfTrueAction3=$shiftAction2
IfCondition4=(PixelShift = 3)
IfTrueAction4=$shiftAction3

"@
$text = [regex]::Replace($text, '(?ms)^\[PixelShift\].*?(?=^\[|\z)', $pixelSection, 1)

# TransformationMatrix cambia la posición dibujada, pero Rainmeter puede conservar
# el área de ratón en las coordenadas originales. Estas capas se agregan al final,
# por encima de todos los medidores, usando coordenadas físicas ya escaladas.
$controlsLayout=Get-LayoutModule 'controls'
$controlsVisible=if($controlsLayout){[bool]$controlsLayout.visible}else{$true}
$controlsDefinition=$moduleDefaults.controls
$controlsLocalScale=if($controlsLayout){
    $cw=if($controlsLayout.PSObject.Properties['width']){[double]$controlsLayout.width}else{[double]$controlsDefinition.width}
    $ch=if($controlsLayout.PSObject.Properties['height']){[double]$controlsLayout.height}else{[double]$controlsDefinition.height}
    [Math]::Min($cw/[double]$controlsDefinition.width,$ch/[double]$controlsDefinition.height)
}else{1.0}
$controlsX=if($controlsLayout){[double]$controlsLayout.x}else{[double]$controlsDefinition.x}
$controlsY=if($controlsLayout){[double]$controlsLayout.y}else{[double]$controlsDefinition.y}
$offHitX = [Math]::Round(($controlsX+100*$controlsLocalScale) * $scale + $offsetX)
$offHitY = [Math]::Round(($controlsY+10*$controlsLocalScale) * $scale + $offsetY)
$offHitW = [Math]::Ceiling(105 * $controlsLocalScale * $scale)
$offHitH = [Math]::Ceiling(40 * $controlsLocalScale * $scale)
$recordHitX = [Math]::Round($controlsX * $scale + $offsetX)
$recordHitY = [Math]::Round(($controlsY+70*$controlsLocalScale) * $scale + $offsetY)
$recordHitW = [Math]::Ceiling(205 * $controlsLocalScale * $scale)
$recordHitH = [Math]::Ceiling(40 * $controlsLocalScale * $scale)
$compactHitHidden = if($compactOverlay -or -not $controlsVisible){'Hidden=1'}else{''}
$text += @"

[HitArea_Record]
Meter=Shape
X=$recordHitX
Y=$recordHitY
W=$recordHitW
H=$recordHitH
Shape=Rectangle 0,0,$recordHitW,$recordHitH | Fill Color 0,0,0,1 | StrokeWidth 0
LeftMouseUpAction=["C:\Windows\System32\wscript.exe" //B //NoLogo "#LauncherPath#" "record-toggle" "#BridgeUrl#" "#CURRENTCONFIG#"]
MouseOverAction=[!SetVariable RecordHover 1]
MouseLeaveAction=[!SetVariable RecordHover 0]
MouseActionCursor=1
ToolTipText=$($ui.skin.recordTooltip)
DynamicVariables=1
RightMouseUpAction=["C:\Windows\System32\wscript.exe" //B //NoLogo "#LauncherPath#" "mark-incident" "#BridgeUrl#" "#CURRENTCONFIG#"]
$compactHitHidden

[HitArea_Off]
Meter=Shape
X=$offHitX
Y=$offHitY
W=$offHitW
H=$offHitH
Shape=Rectangle 0,0,$offHitW,$offHitH | Fill Color 0,0,0,1 | StrokeWidth 0
LeftMouseUpAction=["C:\Windows\System32\wscript.exe" //B //NoLogo "#LauncherPath#" "stop"]
MouseOverAction=[!SetVariable OffHover 1]
MouseLeaveAction=[!SetVariable OffHover 0]
MouseActionCursor=1
ToolTipText=$($ui.skin.offTooltip)
DynamicVariables=1
$compactHitHidden
"@

# Rainmeter calcula la zona de ratón antes de TransformationMatrix. Los cuatro
# controles del temporizador necesitan por ello zonas físicas como OFF/Grabar.
$timerDefinition=$moduleDefaults.timer
$timerScale=if($timerLayout){
    [Math]::Min([double]$timerLayout.width/[double]$timerDefinition.width,[double]$timerLayout.height/[double]$timerDefinition.height)
}else{1.0}
$timerX=if($timerLayout){[double]$timerLayout.x}else{[double]$timerDefinition.x}
$timerY=if($timerLayout){[double]$timerLayout.y}else{[double]$timerDefinition.y}
$timerHitHidden=if($timerEnabled-eq'1'-and-not$compactOverlay){''}else{'Hidden=1'}
foreach($hit in @(
    [pscustomobject]@{name='Configure';dx=40;dy=30;w=180;h=180;action='["C:\Windows\System32\wscript.exe" //B //NoLogo "#LauncherPath#" "timer-config" "#CURRENTCONFIG#"]';tooltip=[string]$ui.skin.timerConfigureTooltip;hover=''},
    [pscustomobject]@{name='Play';dx=40;dy=255;w=46;h=46;action='[!CommandMeasure SessionTimer "StartPause()"]';tooltip='';hover='TimerPlayHover'},
    [pscustomobject]@{name='Extra';dx=107;dy=255;w=46;h=46;action='[!CommandMeasure SessionTimer "AddTime()"]';tooltip='';hover='TimerExtraHover'},
    [pscustomobject]@{name='End';dx=174;dy=255;w=46;h=46;action='[!CommandMeasure SessionTimer "EndTimer()"]';tooltip='';hover='TimerEndHover'}
)){
    $hitX=[int][Math]::Round(($timerX+$hit.dx*$timerScale)*$scale+$offsetX)
    $hitY=[int][Math]::Round(($timerY+$hit.dy*$timerScale)*$scale+$offsetY)
    $hitW=[int][Math]::Ceiling($hit.w*$timerScale*$scale)
    $hitH=[int][Math]::Ceiling($hit.h*$timerScale*$scale)
    $hoverActions=if($hit.hover){"MouseOverAction=[!SetVariable $($hit.hover) 1]`r`nMouseLeaveAction=[!SetVariable $($hit.hover) 0]`r`n"}else{''}
    $tooltip=if($hit.tooltip){"ToolTipText=$($hit.tooltip)`r`n"}else{''}
    $text+="`r`n[HitArea_Timer$($hit.name)]`r`nMeter=Shape`r`nX=$hitX`r`nY=$hitY`r`nW=$hitW`r`nH=$hitH`r`nShape=Rectangle 0,0,$hitW,$hitH | Fill Color 0,0,0,1 | StrokeWidth 0`r`nLeftMouseUpAction=$($hit.action)`r`n$hoverActions$tooltip"+"MouseActionCursor=1`r`nDynamicVariables=1`r`n$timerHitHidden`r`n"
}

if (-not (Test-Path $OutputDirectory)) { New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null }
$resources = Join-Path $OutputDirectory '@Resources'
if (-not (Test-Path $resources)) { New-Item -ItemType Directory -Path $resources -Force | Out-Null }
$outputIni = Join-Path $OutputDirectory 'AlienGamerMode.ini'
# Rainmeter interpreta de forma consistente sus skins Unicode como UTF-16 LE.
# UTF-8 provocaba secuencias visibles como "Â¡" y "ATENCIÃ“N".
($text -replace '\r\n?',"`n").TrimEnd("`n") + "`n" | Set-Content -LiteralPath $outputIni -Encoding Unicode -NoNewline
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'skin\MatrixClock.lua') -Destination (Join-Path $resources 'MatrixClock.lua') -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'skin\RingAnimator.lua') -Destination (Join-Path $resources 'RingAnimator.lua') -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'skin\BackgroundAnimator.lua') -Destination (Join-Path $resources 'BackgroundAnimator.lua') -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'skin\SessionTimer.lua') -Destination (Join-Path $resources 'SessionTimer.lua') -Force
$particleAssetCandidates = @(
    (Join-Path $InstallRoot 'assets\ParticleGlow.png'),
    (Join-Path $PSScriptRoot '..\assets\ParticleGlow.png')
)
$particleAsset = $particleAssetCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $particleAsset) { throw 'Falta el recurso gráfico ParticleGlow.png.' }
Copy-Item -LiteralPath $particleAsset -Destination (Join-Path $resources 'ParticleGlow.png') -Force
$signatureCandidates = @(
    (Join-Path $InstallRoot 'assets\AlienmauSignature.png'),
    (Join-Path $PSScriptRoot '..\assets\AlienmauSignature.png')
)
$signatureAsset = $signatureCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $signatureAsset) { throw 'Falta el recurso gráfico AlienmauSignature.png.' }
Copy-Item -LiteralPath $signatureAsset -Destination (Join-Path $resources 'AlienmauSignature.png') -Force

[pscustomobject]@{
    output = $outputIni
    monitor = $monitor.deviceName
    scale = $scale
    offsetX = $offsetX
    offsetY = $offsetY
    coreCount = $coreCount
    totalBridgeFields = $totalFields
}
