function Get-AGContentSecurityPolicy([string]$ContentType,[string]$Body) {
    $sources="'none'"
    if($ContentType-eq'text/html'){
        # Authorize only the exact script bytes shipped in this HTML, not any
        # inline code injected later. CSS inline styles are required by layout.
        $hashes=@(foreach($match in [regex]::Matches($Body,'(?is)<script\b[^>]*>(.*?)</script>')){
            $sha=[Security.Cryptography.SHA256]::Create()
            $scriptText=$match.Groups[1].Value.Replace("`r`n","`n").Replace("`r","`n")
            try{"'sha256-"+[Convert]::ToBase64String($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($scriptText)))+"'"}finally{$sha.Dispose()}
        })
        if($hashes.Count){$sources=($hashes|Select-Object -Unique)-join' '}
    }
    # blob: is limited to media, allowing the user's local MP3 without granting
    # blob scripts, remote audio, third-party requests or arbitrary file access.
    return "default-src 'self'; connect-src 'self'; style-src 'self' 'unsafe-inline'; script-src $sources; media-src 'self' blob:; img-src 'self' data:; object-src 'none'; form-action 'self'; base-uri 'none'; frame-ancestors 'none'"
}
function Test-AGHttpHost($Request,[string]$Address,[int]$Port,[switch]$Loopback) {
    $hostValue=[string]$Request.Headers['host']
    $allowed=@($Address+':'+$Port)
    if($Loopback){$allowed+=@('localhost:'+$Port)}
    return $hostValue.ToLowerInvariant()-cin$allowed
}
Export-ModuleMember -Function Get-AGContentSecurityPolicy,Test-AGHttpHost
