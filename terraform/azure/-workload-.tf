# ==============================================================================
# WORKLOAD ARCHITECTURE (COMMENTED OUT FOR LAB SAVINGS)
# These blocks demonstrate where the actual business value lives in the network.
# ==============================================================================

# ############################################
# # Subnets — where the servers live
# ############################################
# 
# # 1. Corporate Subnet (Private) - For Entra ID/Internal Tools
# resource "azurerm_subnet" "corp_subnet" {
#   name                 = "CorporateSubnet"
#   resource_group_name  = azurerm_resource_group.rg.name
#   virtual_network_name = azurerm_virtual_network.vnet.name
#   address_prefixes     = ["10.20.10.0/24"]
# }
# 
# # 2. Web Subnet (Public/DMZ) - For the Hotel Booking Website
# resource "azurerm_subnet" "web_subnet" {
#   name                 = "WebSubnet"
#   resource_group_name  = azurerm_resource_group.rg.name
#   virtual_network_name = azurerm_virtual_network.vnet.name
#   address_prefixes     = ["10.20.20.0/24"]
# }

# ############################################
# # Network Security Group (NSG) — Azure Firewall
# ############################################
# resource "azurerm_network_security_group" "corp_nsg" {
#   name                = "corp-nsg"
#   location            = azurerm_resource_group.rg.location
#   resource_group_name = azurerm_resource_group.rg.name
# 
#   # Allow internal traffic from AWS Analytics and Branch Office
#   security_rule {
#     name                       = "Allow-Private-Network"
#     priority                   = 100
#     direction                  = "Inbound"
#     access                     = "Allow"
#     protocol                   = "*"
#     source_port_range          = "*"
#     destination_port_range     = "*"
#     source_address_prefixes    = ["10.10.0.0/24", "10.30.0.0/16"] # Branch and AWS
#     destination_address_prefix = "*"
#   }
# }
# 
# # Attach the firewall to the Corporate Subnet
# resource "azurerm_subnet_network_security_group_association" "corp_nsg_attach" {
#   subnet_id                 = azurerm_subnet.corp_subnet.id
#   network_security_group_id = azurerm_network_security_group.corp_nsg.id
# }

# ############################################
# # Virtual Machines — The actual hotel systems
# ############################################
# 
# # 1. The Internal Identity Server (Only talks to AWS and Branch)
# resource "azurerm_network_interface" "corp_nic" {
#   name                = "corp-server-nic"
#   location            = azurerm_resource_group.rg.location
#   resource_group_name = azurerm_resource_group.rg.name
#   ip_configuration {
#     name                          = "internal"
#     subnet_id                     = azurerm_subnet.corp_subnet.id
#     private_ip_address_allocation = "Dynamic"
#   }
# }
# 
# # (Imagine a Linux/Windows VM attached to corp_nic here)
# 
# # 2. The Public Booking Website
# # This needs its own specific Public IP to face the internet
# resource "azurerm_public_ip" "web_pip" {
#   name                = "web-server-pip"
#   location            = azurerm_resource_group.rg.location
#   resource_group_name = azurerm_resource_group.rg.name
#   allocation_method   = "Static"
#   sku                 = "Standard"
# }
# 
# resource "azurerm_network_interface" "web_nic" {
#   name                = "web-server-nic"
#   location            = azurerm_resource_group.rg.location
#   resource_group_name = azurerm_resource_group.rg.name
#   ip_configuration {
#     name                          = "public"
#     subnet_id                     = azurerm_subnet.web_subnet.id
#     private_ip_address_allocation = "Dynamic"
#     public_ip_address_id          = azurerm_public_ip.web_pip.id
#   }
# }