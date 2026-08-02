
//remember to run:
//terraform apply -var-file="../secret.tfvars"

variable "location" {
  description = "The Azure region where the resources will be created."
  type        = string
  default     = "australiasoutheast"
}

variable "azure_asn" {
  description = "The ASN for the Azure virtual network gateway."
  type        = number
  default     = 65515
}

variable "prefix" {
    type        = string
    default     = "P2-azure"
}  

variable "tags" {
    default     = {
      project = "multicloud"
      ID = "P2"
    }
} 

variable "aws_vpn_public_ip" {
    description = "aws public ip for vpn connection"
    type        = string
    default     = "3.104.32.121"
}

variable "aws_bgp_peer_ip" {
    description = "aws bgp peer ip for vpn connection"
    type        = string
    default     = "169.254.21.1" //must be link local not private add, since this is requried by aws and frr.
}