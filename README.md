Project 2 — File Structure & Build Order
Directory Structure

aurora-manufacturing-hybrid/
├── README.md
├── .gitignore
│
├── terraform/
│   ├── azure/
│   │   ├── providers.tf
│   │   ├── variables.tf
│   │   ├── terraform.tfvars.example
│   │   ├── resource_group.tf
│   │   ├── network.tf
│   │   ├── vpn_gateway.tf
│   │   ├── local_gateway.tf
│   │   ├── vpn_connection.tf
│   │   └── outputs.tf
│   │
│   ├── aws/
│   │   ├── providers.tf
│   │   ├── variables.tf
│   │   ├── terraform.tfvars.example
│   │   ├── vpc.tf
│   │   ├── subnets.tf
│   │   ├── vpn_gateway.tf
│   │   ├── customer_gateway.tf
│   │   ├── vpn_connection.tf
│   │   ├── routing.tf
│   │   ├── security_groups.tf
│   │   ├── dynamodb.tf
│   │   └── outputs.tf
│   │
│   └── branch/
│       ├── providers.tf
│       ├── variables.tf
│       ├── terraform.tfvars.example
│       ├── network.tf
│       ├── vm.tf
│       ├── cloud-init.yaml
│       └── outputs.tf
│
├── branch-site/
│   ├── frr/
│   │   └── frr.conf
│   ├── strongswan/
│   │   ├── ipsec.conf
│   │   └── ipsec.secrets
│   ├── mosquitto/
│   │   └── mosquitto.conf
│   └── telemetry_sim.py
│
├── azure-gatekeeper/
│   ├── requirements.txt
│   ├── config.py
│   ├── main.py
│   └── forwarder.py
│
├── aws-ingestion/
│   ├── requirements.txt
│   ├── config.py
│   ├── main.py
│   ├── dynamo_client.py
│   ├── anomaly_check.py
│   └── llm_explainer.py
│
├── observability/
│   ├── netmiko/
│   │   ├── requirements.txt
│   │   ├── devices.py
│   │   └── poller.py
│   ├── prometheus/
│   │   ├── prometheus.yml
│   │   └── blackbox.yml
│   └── grafana/
│       └── dashboard.json
│
├── ai-tooling/
│   └── terraform-pr-review/
│       ├── review_agent.py
│       └── .github/workflows/tf-review.yml
│
└── captures/
    └── bgp_ipsec_handshake.pcapng
Build Order
Phase 1 — Networking foundation (get the tunnel working first)

terraform/azure/providers.tf
terraform/azure/variables.tf
terraform/azure/resource_group.tf
terraform/azure/network.tf
terraform/aws/providers.tf
terraform/aws/variables.tf
terraform/aws/vpc.tf
terraform/aws/subnets.tf
terraform/azure/vpn_gateway.tf (deploy this — takes 30-45 min, start it and move on)
terraform/aws/vpn_gateway.tf
terraform/aws/customer_gateway.tf
terraform/aws/vpn_connection.tf (needs Azure gateway's public IP as output)
terraform/azure/local_gateway.tf (needs AWS tunnel outputs)
terraform/azure/vpn_connection.tf
terraform/aws/routing.tf
terraform/aws/security_groups.tf
terraform/azure/outputs.tf, terraform/aws/outputs.tf
Verify: Azure↔AWS ping/BGP working (your existing milestone)
Phase 2 — Third site

terraform/branch/providers.tf
terraform/branch/variables.tf
terraform/branch/network.tf
terraform/branch/vm.tf
terraform/branch/cloud-init.yaml
branch-site/strongswan/ipsec.conf
branch-site/strongswan/ipsec.secrets
branch-site/frr/frr.conf
terraform/branch/outputs.tf
Verify: all three sites reach each other, BGP routes propagate
Phase 3 — Data plane (apps, in traffic order)

aws-ingestion/requirements.txt
aws-ingestion/config.py
aws-ingestion/dynamo_client.py
terraform/aws/dynamodb.tf
aws-ingestion/main.py
azure-gatekeeper/requirements.txt
azure-gatekeeper/config.py
azure-gatekeeper/forwarder.py
azure-gatekeeper/main.py
branch-site/mosquitto/mosquitto.conf
branch-site/telemetry_sim.py
Verify: telemetry flows branch → Azure → AWS → DynamoDB
Phase 4 — Intelligence layer

aws-ingestion/anomaly_check.py
aws-ingestion/llm_explainer.py
Verify: flagged anomaly produces LLM explanation end-to-end
Phase 5 — Observability

observability/netmiko/requirements.txt
observability/netmiko/devices.py
observability/netmiko/poller.py
observability/prometheus/blackbox.yml
observability/prometheus/prometheus.yml
observability/grafana/dashboard.json
Capture and save captures/bgp_ipsec_handshake.pcapng
Phase 6 — AI-in-workflow (infra side) + docs, last

ai-tooling/terraform-pr-review/review_agent.py
ai-tooling/terraform-pr-review/.github/workflows/tf-review.yml
README.md
.gitignore






## BGP structure 
  ┌─────────────────────────────────────────────────────────┐
  │      IPsec Tunnel (ESP / IKEv2) - negotiate over public │
  │  ┌───────────────────────────────────────────────────┐  │
  │  │ Virtual Tunnel Interface (VTI) 1 at each endpoin  │  │
  │  │  ┌─────────────────────────────────────────────┐  │  │
  │  │  │  eBGP Session over TCP 179 (APIPA IPs)      │  │  │
  │  │  └─────────────────────────────────────────────┘  │  │
  │  └───────────────────────────────────────────────────┘  │
  └─────────────────────────────────────────────────────────┘
## The routing engine for this project:
- branch: FRRouting (FRR) on Linux
- azure vnet: vpn gateway bgp daemon
- aws vpc: aws vgw/vpn router fleet

## The Three eBGP Peering Relationships
```
                   ┌─────────────────────────────┐
                   │     Azure VNet (DMZ)        │
                   │    ASN: 65515 (VpnGw)       │
                   │    Subnet: 10.20.0.0/16     │
                   └──────┬───────────────┬──────┘
                          │               │
            eBGP Peer 1   │               │   eBGP Peer 3
        (169.254.21.0/30) │               │ (169.254.23.0/30) (link local)
                          │               │
  ┌───────────────────────┴──────┐   ┌────┴────────────────────────┐
  │   Branch Site (FRR Linux)    │   │      AWS VPC (Analytics)    │
  │   ASN: 65001                 ├───┤      ASN: 64512 (VGW)       │
  │   Subnet: 10.10.0.0/16       │   │      Subnet: 10.30.0.0/16   │
  └──────────────────────────────┘   └─────────────────────────────┘
                            eBGP Peer 2
                         (169.254.22.0/30)
```

## IPs on the connection between VNET and branch:
┌───────────────────────────────────────────────────────────────┐
│                      AZURE VNET (10.20.0.0/16)                │
│                                                               │
│   ┌───────────────────────────────────────────────────────┐   │
│   │ GatewaySubnet (10.20.255.0/27)                        │   │
│   │ Azure BGP Host IP: 10.20.255.254                      │   │
│   └────────────────────────────────┬──────────────────────┘   │
└────────────────────────────────────┼──────────────────────────┘
                                     │
           ==========================╧==========================
           IPsec Tunnel Path (VTI Link: 169.254.21.0/30)
           • Azure Tunnel End:  169.254.21.1
           • Branch Tunnel End: 169.254.21.2
           ==========================┬==========================
                                     │
┌────────────────────────────────────┴──────────────────────────┐
│                    FACTORY BRANCH (10.10.0.0/16)              │
│                                                               │
│   FRR Linux Router IP: 10.10.0.1                              │
└───────────────────────────────────────────────────────────────┘