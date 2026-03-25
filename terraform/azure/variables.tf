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
    description = "to name resources."
    type        = string
    default     = "multicloud-azure"
}  

variable "tags" {
    default     = {
      project = "multicloud-bgp"
      company = "aurora-hotels"
    }
} 