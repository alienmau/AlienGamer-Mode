$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
$root=Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $root 'src\AlienGamer.Process.psm1') -Force
$ast=[Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'src\AlienGamerModeAgent.ps1'),[ref]$null,[ref]$null)
foreach($name in @('Clear-LayoutEditorReadyState','Complete-DisplayLayoutEditor')){
    $node=$ast.Find({param($n)$n-is[Management.Automation.Language.FunctionDefinitionAst]-and$n.Name-eq$name},$true)
    Invoke-Expression $node.Extent.Text
}
$dataRoot=Join-Path $root ('build\tests\editor-toggle-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dataRoot|Out-Null
$configPath=Join-Path $dataRoot 'config.json';$discoveryPath=Join-Path $dataRoot 'discovery.json'
Copy-Item (Join-Path $root 'build\tests\enfoque\config.json') $configPath
Copy-Item (Join-Path $root 'build\tests\enfoque\discovery.json') $discoveryPath
$script:messages=0;$script:applied=0;$script:tray=$null;$script:language='es-MX'
$script:displayLayoutItem=[pscustomobject]@{Enabled=$true}
function Write-AgentLog($Message){}
function Write-AgentDiagnostic($Message){if($Message-eq'APPLY complete'){$script:applied++}}
function Test-MonitorActive {return $false} # Never rebuild or activate real skins.
function Show-AGMessage {param($Text,$Icon,$English)$script:messages++;throw $Text}
foreach($enabled in @($false,$true)){
    $config=Get-Content $configPath -Raw|ConvertFrom-Json
    foreach($view in $config.displayViews){$view.enabled=$false}
    $config.displayViews[0].enabled=$enabled;$config.mobileView.enabled=$true;$config.mobileView.token='a'*48
    $config|ConvertTo-Json -Depth 24|Set-Content -LiteralPath $configPath -Encoding UTF8
    $script:layoutEditorReadyPath=Join-Path $dataRoot ('layout-editor-ready-'+[guid]::NewGuid().ToString('N')+'.json')
    $readyPath=$script:layoutEditorReadyPath
    $script:layoutEditorHasShownWindow=$false;$script:layoutEditorStartedAt=Get-Date
    $script:layoutEditorErrorPath=Join-Path $dataRoot ('stderr-'+$enabled+'.log')
    $arguments='-NoProfile -STA -ExecutionPolicy Bypass -File "'+(Join-Path $root 'src\Show-AlienGamerLayoutEditor.ps1')+'" -ConfigPath "'+$configPath+'" -DiscoveryPath "'+$discoveryPath+'" -ReadyPath "'+$readyPath+'" -AutoSaveTest'
    $script:layoutEditorProcess=Start-AGHiddenProcess 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' -ArgumentList $arguments -RedirectStandardError $script:layoutEditorErrorPath -PassThru
    $deadline=(Get-Date).AddSeconds(20);$readyObserved=$false
    try{
        while($script:layoutEditorProcess-and(Get-Date)-lt$deadline){
            if(Test-Path $readyPath){$readyObserved=$true;$script:layoutEditorStartedAt=(Get-Date).AddSeconds(-40)}
            Complete-DisplayLayoutEditor
            Start-Sleep -Milliseconds 30
        }
        if($script:layoutEditorProcess-or-not$readyObserved-or$script:messages){throw 'Real editor failed its save/readiness lifecycle.'}
        $saved=Get-Content $configPath -Raw|ConvertFrom-Json
        if($saved.displayViews[0].enabled-ne$enabled-or-not$saved.mobileView.enabled){throw 'Off/on cycle changed the wrong outputs.'}
        if(Test-Path $readyPath){throw 'Readiness marker was not cleaned.'}
    }finally{if($script:layoutEditorProcess){if(-not$script:layoutEditorProcess.HasExited){$script:layoutEditorProcess.Kill()};$script:layoutEditorProcess.Dispose();$script:layoutEditorProcess=$null}}
}
if($script:applied-ne2){throw 'Both save cycles were not applied exactly once.'}
# A repair restart preserves a running shared timer; normal launches still reset.
$resumeNode=$ast.Find({param($n)$n-is[Management.Automation.Language.IfStatementAst]-and$n.Extent.Text.StartsWith('if(-not$ResumeSession)')},$true)
if(-not$resumeNode){throw 'Resume-session timer guard missing.'}
$script:resetCalls=0
function Invoke-AGSharedTimer {param($Directory,$Action)if($Action-eq'reset'){$script:resetCalls++}}
$ResumeSession=$true;Invoke-Expression $resumeNode.Extent.Text
if($script:resetCalls){throw 'Repair restart reset the timer.'}
$ResumeSession=$false;Invoke-Expression $resumeNode.Extent.Text
if($script:resetCalls-ne1){throw 'Normal launch no longer restores the configured duration.'}
'PASS: actual editor off/save/on/save, readiness signal, no false watchdog error, cleanup, exactly-once apply and timer-preserving repair restart. Isolated fixtures only.'
