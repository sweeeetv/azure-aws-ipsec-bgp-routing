
//remember to run:
//terraform apply -var-file="../secret.tfvars"

variable "aws_region" {
  description = "AWS region to deploy resources in"
  type        = string
  default     = "ap-southeast-2" //sydney
}


//The public endpoint of the Azure VPN Gateway.
//The address AWS will build tunnels toward.
variable "azure_public_ip" {
  description = "Public IP address of the Azure VPN Gateway (Local Network Gateway in Azure)"
  type        = string
  default     = "4.198.114.122"
} 

variable "azure_bgp_asn" {
  description = "Azure's BGP ASN"
  type        = string
  default     = "65515"
}

variable "azure_cidr" {
  description = "Azure VNet CIDR"
  type        = string
  default     = "10.20.0.0/16"
}

variable "prefix" {
  type    = string
  default = "aurora"
}


variable "tags" {
  description = "A map of tags to assign to all resources"
  type        = map(string)
  default = {
    Business = "aurora-hotel-analytics"
    Project     = "multicloud-bgp"
    Environment = "dev" 
  }
}
