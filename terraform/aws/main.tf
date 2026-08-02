############################################
# VPC — AWS private network for analytics
############################################
resource "aws_vpc" "analytics_vpc" {
  cidr_block           = "10.30.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags = merge(var.tags, {
    Name = "${var.prefix}-vpc"
  })
} 

############################################
# Subnet 1 — where the analytics server lives
############################################
//in real world, more than 1 subnet needed, at least 2 across different AZs.
resource "aws_subnet" "analytics_subnet" {
  vpc_id                  = aws_vpc.analytics_vpc.id
  cidr_block              = "10.30.10.0/24"
  availability_zone       = "${var.aws_region}a"
  map_public_ip_on_launch = false # Instances launched into this subnet will not automatically receive a public IP. - best practice
  tags = merge(var.tags, {
    Name = "${var.prefix}-subnet"
  })
}
//////////////////? a second subnet later//////////////////////////

# # EC2 Instance — analytics server
# resource "aws_instance" "analytics_server" {
#   ami           = "ami-0c02fb55956c7d316" # Amazon Linux 2 (region-dependent)
#   instance_type = "t2.micro"
#   subnet_id     = aws_subnet.analytics_subnet.id
#   vpc_security_group_ids = [
#     aws_security_group.analytics_sg.id
#   ]
#   tags = {
#     Name = "analytics-server"
#   }
# }

############################################
# Virtual Private Gateway (VGW)
# AWS-side VPN router, virtual "door" attached to VPC
############################################
resource "aws_vpn_gateway" "vitual_private_gw" {
  //the "doorway" for VPC to connect to external networks via VPN.
  vpc_id          = aws_vpc.analytics_vpc.id //which vpc this attaches to.
  amazon_side_asn = "64512" 
  //type            = "ipsec.1" default and the only supported type for aws.
  tags = merge(var.tags, {
    Name = "${var.prefix}-vpn-gw"
  })
}



############################################
#CGW (Equivalent to Azure Local Network Gateway)
############################################
# This resource doesn't "build" anything physical. It is just a configuration file, tells AWS: "The router you are connecting to is Azure, here is its IP and ASN."
resource "aws_customer_gateway" "cgw" {
  bgp_asn    = var.azure_bgp_asn # Azure's ASN
  ip_address = var.azure_public_ip #enter the public IP of the Azure VPN Gateway here, which is created in the Azure Terraform code. This is how AWS knows where to send the encrypted packets.
  type       = "ipsec.1"
  tags = merge(var.tags, {
    Name = "${var.prefix}-azure-hub-cgw"
  })
}




############################################
# VPN Connection — actual tunnels.
############################################
# The Site-to-Site VPN Connections binds the VGW and CGW together to form the actual IPsec tunnel.
resource "aws_vpn_connection" "az_aws_vpn" {
  vpn_gateway_id      = aws_vpn_gateway.vitual_private_gw.id //link to the VGW - aws
  customer_gateway_id = aws_customer_gateway.cgw.id //link to the CGW - azure
  type                = "ipsec.1"
  static_routes_only  = false # Setting to false forces dynamic routing (BGP)
  //Azure-supported APIPA range ($169.254.21.0$ to $169.254.22.255$).
  tunnel1_inside_cidr = "169.254.21.0/30"
  tunnel2_inside_cidr = "169.254.22.0/30"
  # Manually set the keys so they match Azure
  tunnel1_preshared_key = "AuroraHotelsSuperSecretKey_123"
  tunnel2_preshared_key = "AuroraHotelsSuperSecretKey_123"
  
  tags = merge(var.tags, {
      Name = "${var.prefix}-vpn-connection-vgw-cgw"
    })
}


###############################################
#route table needed or the default rt will be used.
###############################################
resource "aws_route_table" "private_rt" {
  vpc_id = aws_vpc.analytics_vpc.id

  tags = merge(var.tags, {
    Name = "${var.prefix}-private-rt"
  })
}

###############################################
#associate the route table with this vpc's private subnet 
###############################################
resource "aws_route_table_association" "analytics_assoc" {
  subnet_id      = aws_subnet.analytics_subnet.id
  route_table_id = aws_route_table.private_rt.id
}
# ############################################
# # Route propagation — allow AWS to learn
# # routes from Azure via BGP
# ############################################
resource "aws_vpn_gateway_route_propagation" "propagation" {
   vpn_gateway_id = aws_vpn_gateway.vitual_private_gw.id
   route_table_id = aws_route_table.private_rt.id # Propagate to the custom private route table 
 }


# ############################################
# # Security Group — firewall for EC2
# ############################################
resource "aws_security_group" "analytics_sg" {
  description = "Allow private traffic from Azure and Branch"
  vpc_id      = aws_vpc.analytics_vpc.id
  ##########################################
  # Allow ICMP (ping) from private networks
  ##########################################
  tags = merge(var.tags, {
    Name = "${var.prefix}-sg"
  })
  ingress {
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = [
      "10.10.0.0/24", # Branch network
      "10.20.0.0/16"  # Azure network
    ]
  }
    ##########################################
  # Allow SSH for management
  ##########################################

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [
      "10.10.0.0/24",
      "10.20.0.0/16"
    ]
  }

  ##########################################
  # Allow all outbound traffic
  ##########################################

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}








# ############################################
# # Subnet — where the analytics server lives
# ############################################

# resource "aws_subnet" "analytics_subnet" {
#   vpc_id                  = aws_vpc.analytics_vpc.id
#   cidr_block              = "10.30.10.0/24"
#   availability_zone       = "${var.aws_region}a"
#   map_public_ip_on_launch = false

#   tags = {
#     Name = "analytics-subnet"
#   }
# }





