//Vnet -> Subnet -> Public IP -> Virtual Network Gateway


########## Resource Group — the logical folder ###########
resource "azurerm_resource_group" "rg" {
    name = "${var.prefix}-rg"
    location = var.location
    tags = var.tags
}


########## Vnet - corporate network ###########
//Vnet CIDR: 10.20.0.0/16 
resource "azurerm_virtual_network" "vnet" {
    name                = "${var.prefix}-vnet"
    location            = azurerm_resource_group.rg.location
    resource_group_name = azurerm_resource_group.rg.name
    address_space       = ["10.20.0.0/16"]
}
 
########## Gateway subnet - required by Azure ###########
resource "azurerm_subnet" "gateway_subnet" {
    //You cannot place VMs, NVAs, NSG or any workloads inside
    #Azure requires a specific subnet named "GatewaySubnet" for the virtual network gateway. This subnet is dedicated to the VPN Gateway and cannot be used for any other resources.
    name                 = "GatewaySubnet"
    resource_group_name  = azurerm_resource_group.rg.name
    virtual_network_name = azurerm_virtual_network.vnet.name
    #at least a /27 in size, which Azure requires for gateway overhead.
    address_prefixes     = ["10.20.255.0/27"] //This subnet is reserved for the VPN Gateway and must be at least a /27 in size to accommodate the necessary IP addresses for the gateway's internal components and potential scaling. By defining this subnet, we ensure that the VPN Gateway has sufficient IP address space to operate effectively within our virtual network.
}


########## Public IP — the front door for the tunnel ###########
#Mac, Azure, and AWS are in completely different physical locations. To connect them, the IPsec tunnel must travel across the actual public internet. Azure VPN Gateway needs this Public IP so Mac and AWS know exactly where to send the encrypted packets. It acts as the front door.
#A floating internet address created inside the RG. It does NOT attach to the VNet or the Subnet.
resource "azurerm_public_ip" "vpn_pip" {
  name                = "${var.prefix}-vpn-pip"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  #cheaper, ip is assigned when the resource is created, and can be deleted when the resource is deleted. 
  allocation_method   = "Static" # Standard IPs MUST be Static in 2026
  sku                 = "Standard" # Basic is being retired
}


 
########### VPN Gateway - Azure router ###########
#A managed pair of VMs acting as a router. Azure handles all the heavy lifting of provisioning, scaling, and maintaining the underlying infrastructure. The VPN Gateway is a fully managed service that abstracts away the complexities of configuring and managing individual VMs, load balancers, and network interfaces. It provides a simplified interface for creating and managing VPN connections without requiring users to directly interact with the underlying virtual machines or network components.
resource "azurerm_virtual_network_gateway" "vnet_gateway" {
    name                = "${var.prefix}-vnet-gateway"
    location            = azurerm_resource_group.rg.location
    resource_group_name = azurerm_resource_group.rg.name

    #Azure uses the same underlying resource for both VPNs (Internet-based) and ExpressRoute (Private Fiber), which are the 2 primary native options for hybrid and cross-cloud connectivity in AZ. The type argument tells Azure which specific software stack and hardware to provision inside that gateway. 
    type                = "Vpn"
    vpn_type            = "RouteBased"
    active_active       = false
    enable_bgp          = true
    sku                 = "VpnGw1" //or VpnGw1AZ. because it maybe retired?? VpnGw1 is the entry-level SKU that supports BGP and up to 10 Gbps of aggregate throughput. It can handle up to 30 tunnels. a good balance of features and cost-effectiveness. VpnGw1 -> 650 Mbps, 30 tunnels. VpnGw1AZ -> 1.25 Gbps, 30 tunnels. VpnGw2 -> 1 Gbps, 30 tunnels. VpnGw2AZ -> 1.5 Gbps, 30 tunnels. VpnGw3 -> 10 Gbps, 30 tunnels. VpnGw3AZ -> 10 Gbps, 30 tunnels. VpnGw4 -> 10 Gbps, 30 tunnels. 
    //ip is per vpn gateway instance, active-active -> 2 ips, not per tunnel. 1 vpn gateway can handle 30 tunnels, based on the sku.
    //for vpngw1 -> both Active-Active (AA) and Active-Standby (AS) are rated around ~650 Mbps aggregate. AA does NOT double it to 1300 Mbps.But the important nuance is how achievable that number is.
    ip_configuration {
        name                          = "${var.prefix}-vnet-gateway-ipconfig"
        ## THIS IS THE LINK: It grabs the IP from the pip above and plugs it into the router
        public_ip_address_id          = azurerm_public_ip.vpn_pip.id
        private_ip_address_allocation = "Dynamic" //Even though it's called "Dynamic," the IP will not change as long as the Gateway resource exists. It is "dynamically assigned once and held forever."
        subnet_id                     = azurerm_subnet.gateway_subnet.id //This is the link between the Gateway and the Subnet. It tells Azure to place the VPN Gateway inside the GatewaySubnet, which is a special subnet that Azure requires for VPN Gateways. By specifying the subnet_id, we ensure that the VPN Gateway is correctly associated with the GatewaySubnet, allowing it to function properly and securely within our virtual network.
    }
    # CRITICAL: Since enable_bgp is true, ASN must be defined here
    bgp_settings {
    asn = var.azure_asn
    }
}


# ########## Local network gateway - aws profile ###############
# # Tells Azure: "The router you are connecting to is AWS, here is its IP and ASN."
# resource "azurerm_local_network_gateway" "aws_lng" {
#   name                = "${var.prefix}-aws-lng"
#   location            = azurerm_resource_group.rg.location
#   resource_group_name = azurerm_resource_group.rg.name
#   gateway_address     = var.aws_vpn_public_ip #later, AWS outputs

#   bgp_settings {
#     asn                 = 64512 # AWS ASN
#     bgp_peering_address = var.aws_bgp_peer_ip #later, AWS outputs
#   }
# }


# ########## vpn connection - actual IPsec tunnel ###############
# resource "azurerm_virtual_network_gateway_connection" "azure_to_aws" {
#   name                = "${var.prefix}-azure-to-aws-conn"
#   location            = azurerm_resource_group.rg.location
#   resource_group_name = azurerm_resource_group.rg.name
#   type                       = "IPsec"
#   virtual_network_gateway_id = azurerm_virtual_network_gateway.vnet_gateway.id
#   local_network_gateway_id   = azurerm_local_network_gateway.aws_lng.id
#   shared_key                 = "AuroraHotelsSuperSecretKey123!" 
#   enable_bgp                 = true
# }