param([Parameter(Mandatory)][string]$ResultPath)
$ErrorActionPreference='Stop'
$directory=Join-Path $env:LOCALAPPDATA 'AlienGamerMode'
$config=Get-Content (Join-Path $directory 'AlienGamerMode.json') -Raw|ConvertFrom-Json
$token=[string]$config.mobileView.token
$logs=@{}
foreach($name in @('agent.log','agent-diagnostic.log','layout-editor.error.log','layout-editor.trace.log')){
    $path=Join-Path $directory $name
    if(Test-Path $path){
        $tail=(Get-Content -LiteralPath $path -Tail 30)-join"`n"
        if($token){$tail=$tail.Replace($token,'[QR REDACTED]')}
        $logs[$name]=$tail-replace '/m/[a-fA-F0-9]{32,64}/','/m/[QR REDACTED]/'
    }
}
@{logs=$logs;desktopEnabled=@($config.displayViews|Where-Object enabled).Count;mobileEnabled=$config.mobileView.enabled;views=@($config.displayViews|ForEach-Object {@{id=$_.id;enabled=$_.enabled}})}|ConvertTo-Json -Depth 7|Set-Content -LiteralPath $ResultPath -Encoding UTF8
