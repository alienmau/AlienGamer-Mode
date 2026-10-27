$script:reads=0
function Get-HWiNFOInventory {
    $script:reads++
    [IO.File]::WriteAllText((Join-Path $PSScriptRoot 'inventory-count.txt'),[string]$script:reads)
    # Synthetic inventory, no shared memory, driver or HWiNFO process touched.
    [pscustomobject]@{Key='fixture:cpu';Unit='%';Value=25}
}
Export-ModuleMember -Function Get-HWiNFOInventory
