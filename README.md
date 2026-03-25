multicloud_bgp/
├── README.md
├── configs/ # router configs, ipsec, frr, etc.
├── docs/ # diagrams, notes
├── scripts/ # helper scripts
└── terraform/  
 ├── modules/ # reusable components
│ └── vpn/
├── aws/
│ ├── main.tf
│ ├── variables.tf
│ ├── outputs.tf
│ ├── providers.tf
│ └── terraform.tfvars
└── azure/
├── main.tf
├── variables.tf
├── outputs.tf
├── providers.tf
└── terraform.tfvars

Gateway instance
└── Tunnel endpoint(s)
└── BGP session(s)
└── Peering IP(s)
