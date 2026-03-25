//10.20.0.0/16
//vpn gateway public ip address for tunnel configuration on Mac and AWS
output "vpn_gateway_public_ip" {
  value = azurerm_public_ip.vpn_pip.ip_address
  description = "The public IP address of the Azure VPN Gateway, used for tunnel configuration on Mac and AWS."
}


// The ID of the Azure VPN Gateway, used for referencing in other resources.
output "vpn_gateway_id" {
  value = azurerm_virtual_network_gateway.vnet_gateway.id
}
 
// The internal BGP peering IP address of the Azure VPN Gateway.
output "azure_bgp_peering_ip" {
  value       = azurerm_virtual_network_gateway.vnet_gateway.bgp_settings[0].peering_addresses[0].default_addresses[0]
  description = "The internal BGP peering IP address of the Azure VPN Gateway (Tunnel 1), used for BGP session establishment."
}

//vnet CIDR for routing configuration on Mac and AWS
output "vnet_cidr" {
  value = azurerm_virtual_network.vnet.address_space[0]
  description = "The CIDR block of the Azure Virtual Network, used for routing configuration on Mac and AWS."
}
//ASN for BGP configuration on Mac and AWS
output "azure_bgp_asn" {
  value = var.azure_asn
  description = "The ASN for the Azure virtual network gateway, used for BGP configuration on Mac and AWS."
}

//VNet Address Space for peering and documentation
output "vnet_address_space" {
  value = azurerm_virtual_network.vnet.address_space
}