//10.10.0.0/16

output "vpn_gateway_public_ip" {
  value = azurerm_public_ip.vpn_pip.ip_address
  description = "The public IP address of the Azure VPN Gateway."
}

output "vpn_gateway_id" {
  value = azurerm_virtual_network_gateway.vnet_gateway.id
}

output "azure_bgp_peering_ip" {
  value       = azurerm_virtual_network_gateway.vnet_gateway.bgp_settings[0].peering_addresses[0].default_addresses[0] //default_addresses[0] is list to support dual stack nw ip4 + ipv6 so default_addresses[1] is the ipv6 address. no [2]. peering_addresses[0] is the active instance, so if it is AA, then there will be a peering_addresses[1].
  description = "The internal BGP peering IP address of the Azure VPN Gateway (Tunnel 1), used for BGP session establishment."
 //default_addresses will never contain an APIPA (169.254.x.x) address.eturn only RFC1918 VNet Private IPs
 // returns the apipa ip:
 //value = azurerm_virtual_network_gateway.vnet_gateway.bgp_settings[0].peering_addresses[0].custom_bip_addresses[0]
}
output "vnet_cidr" {
  value = azurerm_virtual_network.vnet.address_space[0]
  description = "The CIDR block of the Azure Virtual Network."
}

//ASN 
output "azure_bgp_asn" {
  value = var.azure_asn
  description = "The ASN for the Azure virtual network gateway."
}

//VNet Address Space for peering and documentation
output "vnet_address_space" {
  value = azurerm_virtual_network.vnet.address_space
}