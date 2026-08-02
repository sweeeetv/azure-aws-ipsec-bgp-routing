#------------- Gateway subnet - required for vpn -------------#
resource "azurerm_subnet" "gateway_subnet" {
    //no workloads inside, required name "GatewaySubnet" for the vnet gateway. Cannot be used for any other resources.
    name                 = "GatewaySubnet"
    resource_group_name  = azurerm_resource_group.rg.name
    virtual_network_name = azurerm_virtual_network.vnet.name
    address_prefixes     = ["10.20.255.0/27"] //at least a /27 in size to accommodate the necessary IP addresses for the gateway's internal components and potential scaling. 
}

#------------- public ip -------------#
#Front door: VPN Gateway needs this IP so branch and AWS know where to send.
#A floating internet address created inside the RG. It does NOT attach to the VNet or the Subnet.
resource "azurerm_public_ip" "vpn_pip" {
  name                = "${var.prefix}-vpn-pip"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static" # Standard IPs MUST be Static in 2026
  sku                 = "Standard" # Basic is being retired
}


#------------- VPN Gateway - Azure router -------------#
#A managed pair of VMs acting as a router. abstracts away the complexities of configuring and managing individual VMs, LBs, and NICs. easy to manage.
resource "azurerm_virtual_network_gateway" "vnet_gateway" {
    name                = "${var.prefix}-vnet-gateway"
    location            = azurerm_resource_group.rg.location
    resource_group_name = azurerm_resource_group.rg.name
    #same underlying resource for both VPNs (Internet-based) and ExpressRoute (Private Fiber), the 2 native options for hybrid and cross-cloud connectivity in AZ. The type tells which to provision inside that gateway. 
    type                = "Vpn"#the other one is "ExpressRoute" for private fiber connections bypassing the public internet. 
    vpn_type            = "RouteBased" #the vgw will use dynamic routing protocols (like BGP) to determine the best path for traffic. This is more flexible and scalable than Policy-Based VPNs - static routing rules.
    active_active       = false //By default (Active-Passive, uses 1 IP), Azure provisions 2 VMs. One's up terminates the IPsec/IKE tunnels and routes traffic, while the other one standby.
    //AA - FAST failer - sub second. AP - 10+ seconds. also 1 connection can has 2 tunnels or IPs. More cpu to encrypt and decrypt IPsec packets.
    enable_bgp          = true
    sku                 = "VpnGw1AZ" //650 Mbps, 30 connections. VpnGw2 -> 1 gbps. VpnGw3AZ -> 10 Gbps. VpnGw4 -> 10 Gbps, all 30 connections. - can talk to 30 remote sites at the same time (e.g., 28 factories + 1 AWS VPC + 1 Branch). "AZ" here means az redundant.

    //so 1 connection between azure & branch, azure setups 2 tunnels, each to 1 vm, but only 1 tunnel is active in active_passive mode. for AA - MAX a fixed 2-VM pair, azure wont spin up more vms

    //ip is per vpn gateway instance, active-active -> 2 ips.


    //a virtual Network Interface (vNIC) binding on the gw’s VM instances.
    ip_configuration { // 1 ip config because of AP
        #(ARM) identifier for this IP interface.
        #BGP peering endpoints are tied directly to IP configurations by name.
        name                          = "${var.prefix}-vnet-gateway-ipconfig"
        #It grabs the IP from the pip above and plugs it into the router
        public_ip_address_id          = azurerm_public_ip.vpn_pip.id
        private_ip_address_allocation = "Dynamic" //Though "Dynamic" - the IP will not change as long as the gw exist. 
        subnet_id                     = azurerm_subnet.gateway_subnet.id //place the gw in the GatewaySubnet.
    }
    #Since enable_bgp is true, ASN must be defined here
    bgp_settings {
    asn = var.azure_asn
    peering_addresses {
        apipa_addresses = ["169.254.21.2"]
        ip_configuration_name = "${var.prefix}-vnet-gateway-ipconfig"
    }
    //To exchange routing tables over TCP port 179, the BGP daemons (FRR on Linux and Azure's BGP engine) must open a direct peering session.
    //While Azure can use an internal IP from its GatewaySubnet (e.g., 10.20.255.254), multi-cloud setups (AWS, Azure, FRR) standardly use APIPA addresses (169.254.x.x/30) on Virtual Tunnel Interfaces (VTIs).
    }
}

#------------- Local network gateway - aws profile  -------------#
#target -> AWS and its IP and ASN.
resource "azurerm_local_network_gateway" "aws_lng" {
  name                = "${var.prefix}-aws-lng"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  gateway_address     = var.aws_vpn_public_ip #later, AWS outputs

  bgp_settings {
    asn                 = 64512 # AWS ASN
    bgp_peering_address = var.aws_bgp_peer_ip #later, AWS outputs
  }
//aws cidr, azurre learns routes and sends traffic from/to here via vpn tunnel.
  address_space = ["10.30.0.0/16"]
}

#------------- vpn connection - actual IPsec tunnel -------------#
resource "azurerm_virtual_network_gateway_connection" "azure_to_aws" {
  name                = "${var.prefix}-azure-to-aws-conn"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  type                       = "IPsec" //or "ExpressRoute" for private fiber connections bypassing the public internet.
  virtual_network_gateway_id = azurerm_virtual_network_gateway.vnet_gateway.id
  local_network_gateway_id   = azurerm_local_network_gateway.aws_lng.id
  shared_key                 = "Project2_multisite_SecretKey_123" //the pre-shared key (PSK) used for authentication between Azure VPN Gateway and AWS VPN Gateway. It must match the PSK configured on the AWS side.
  enable_bgp                 = true
}