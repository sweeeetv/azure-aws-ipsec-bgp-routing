// Outputs for AWS VPN Connection, including the public IP of the AWS VPN Gateway and the internal BGP peer IP for Tunnel 1.
output "aws_vpn_public_ip" {
  description = "The Public IP of the AWS VPN Gateway (Tunnel 1)"
  value       = aws_vpn_connection.az_aws_vpn.tunnel1_address
}

// The internal BGP IP of the AWS router (Tunnel 1).
output "aws_bgp_peer_ip" {
  description = "The internal BGP IP of the AWS router (Tunnel 1)"
  value       = aws_vpn_connection.az_aws_vpn.tunnel1_vgw_inside_address
}
