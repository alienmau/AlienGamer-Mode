$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
$root=Split-Path -Parent $PSScriptRoot
$ast=[Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'src\AlienGamerModeAgent.ps1'),[ref]$null,[ref]$null)
foreach($name in @('Clear-LayoutEditorReadyState','Complete-DisplayLayoutEditor')){
    $node=$ast.Find({param($n)$n-is[Management.Automation.Language.FunctionDefinitionAst]-and$n.Name-eq$name},$true)
    Invoke-Expression $node.Extent.Text
}
$script:kills=0;$script:messages=0;$script:disposed=0;$script:applied=0
function Write-AgentLog($Message){}
function Write-AgentDiagnostic($Message){if($Message-eq'APPLY complete'){$script:applied++}}
function Stop-AGOwnedProcess {param($Process,$TimeoutMs,$ForceReason)$script:kills++;$Process.HasExited=$true;$Process.ExitCode=-1;return $true}
function Test-MonitorActive {return $false}
function Show-AGMessage {param($Text,$Icon,$English)$script:messages++}
$script:language='es-MX';$script:tray=$null;$script:displayLayoutItem=[pscustomobject]@{Enabled=$false}
$process=[pscustomobject]@{HasExited=$false;MainWindowHandle=[IntPtr]::Zero;Id=777;ExitCode=0}
$process|Add-Member ScriptMethod Refresh {}
$process|Add-Member ScriptMethod WaitForExit {param($Timeout)if($null-eq$Timeout){throw 'Unbounded wait is forbidden.'};return $true}
$process|Add-Member ScriptMethod Dispose {$script:disposed++}
$script:layoutEditorProcess=$process;$script:layoutEditorStartedAt=(Get-Date).AddSeconds(-40)
$script:layoutEditorHasShownWindow=$true;$script:layoutEditorReadyPath=$null
# Saving closes the window before the child process has completely exited.
Complete-DisplayLayoutEditor
if($script:kills-or$script:messages-or$script:disposed-or$null-eq$script:layoutEditorProcess){throw 'Agent killed/rejected an editor that already opened and is closing normally.'}
$process.HasExited=$true
Complete-DisplayLayoutEditor
if($script:kills-or$script:messages-or$script:disposed-ne1-or$script:applied-ne1-or-not$script:displayLayoutItem.Enabled){throw 'Saved editor was not applied/disposed exactly once.'}
# The no-window startup watchdog must still recover a genuinely stuck child.
$process.HasExited=$false;$process.ExitCode=0
$script:layoutEditorProcess=$process;$script:layoutEditorStartedAt=(Get-Date).AddSeconds(-40)
$script:layoutEditorHasShownWindow=$false
Complete-DisplayLayoutEditor
if($script:kills-ne1-or$script:messages-ne1-or$script:disposed-ne2){throw 'Startup watchdog no longer handles a genuinely stuck editor.'}
'PASS: normal window-close/process-exit race, exactly-once apply/dispose and startup-only watchdog.'
# A termination/pipe flush that has not completed must preserve ownership for retry.
$process.HasExited=$false;$process.ExitCode=0
$process|Add-Member ScriptMethod WaitForExit {param($Timeout)if($null-eq$Timeout){throw 'Unbounded wait is forbidden.'};return $false} -Force
function Stop-AGOwnedProcess {param($Process,$TimeoutMs,$ForceReason)$script:kills++;return $false}
$script:layoutEditorProcess=$process;$script:layoutEditorStartedAt=(Get-Date).AddSeconds(-40)
$script:layoutEditorHasShownWindow=$false
Complete-DisplayLayoutEditor
if($script:kills-ne2-or$script:disposed-ne2-or$null-eq$script:layoutEditorProcess){throw 'Pending termination lost its process or blocked the bounded retry.'}
$process.HasExited=$true
Complete-DisplayLayoutEditor
if($script:disposed-ne2-or$null-eq$script:layoutEditorProcess){throw 'Pending stream flush lost process ownership.'}
'PASS: stalled termination and output flush use bounded waits and retain their process for retry.'
$process|Add-Member ScriptMethod WaitForExit {param($Timeout)if($null-eq$Timeout){throw 'Unbounded wait is forbidden.'};return $true} -Force
foreach($code in @(1,2,7)){
    $messagesBefore=$script:messages;$appliedBefore=$script:applied;$disposedBefore=$script:disposed
    $process.ExitCode=$code;$script:layoutEditorProcess=$process
    Complete-DisplayLayoutEditor
    if($script:applied-ne$appliedBefore-or$script:disposed-ne($disposedBefore+1)-or$script:layoutEditorProcess){throw 'Cancel/error applied changes or leaked its process.'}
    $expected=if($code-eq7){1}else{0}
    if(($script:messages-$messagesBefore)-ne$expected){throw 'Cancel/error notification is inconsistent.'}
}
$dataRoot=Join-Path $root ('build\tests\editor-readiness-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dataRoot|Out-Null
$marker=Join-Path $dataRoot ('layout-editor-ready-'+[guid]::NewGuid().ToString('N')+'.json')
$process.HasExited=$false;$script:layoutEditorProcess=$process;$script:layoutEditorStartedAt=Get-Date
$script:layoutEditorHasShownWindow=$false;$script:layoutEditorReadyPath=$marker
foreach($contents in @('{','{"processId":888,"ready":true}','{"processId":777,"ready":true}')){
    [IO.File]::WriteAllText($marker,$contents)
    Complete-DisplayLayoutEditor
    $expected=$contents-eq'{"processId":777,"ready":true}'
    if($script:layoutEditorHasShownWindow-ne$expected){throw 'Readiness accepted an incomplete/foreign signal or rejected its own signal.'}
}
Clear-LayoutEditorReadyState
if(Test-Path -LiteralPath $marker){throw 'Owned readiness marker was not removed.'}
$foreign=Join-Path $dataRoot 'preferences.json';[IO.File]::WriteAllText($foreign,'{}')
$script:layoutEditorReadyPath=$foreign;Clear-LayoutEditorReadyState
if(-not(Test-Path -LiteralPath $foreign)){throw 'Cleanup removed a non-readiness file.'}
'PASS: cancel/validation/error exits, partial/foreign readiness signals and narrowly scoped cleanup.'
