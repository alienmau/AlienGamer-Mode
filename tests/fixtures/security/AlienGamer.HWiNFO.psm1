# Security integration fixture: never opens real HWiNFO memory or sensors.
function Get-HWiNFOInventory {return @()}
Export-ModuleMember -Function Get-HWiNFOInventory
