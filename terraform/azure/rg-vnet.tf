#------------- Resource Group -------------#
resource "azurerm_resource_group" "rg" {
    name = "${var.prefix}-rg"
    location = var.location
    tags = var.tags
}

#------------- VNET -------------#
//10.10.0.0/16 
resource "azurerm_virtual_network" "vnet" {
    name                = "${var.prefix}-vnet"
    location            = azurerm_resource_group.rg.location
    resource_group_name = azurerm_resource_group.rg.name
    address_space       = ["10.10.0.0/16"]
}