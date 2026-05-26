# EVPN/VXLAN Datacenter Fabric Lab

A complete EVPN/VXLAN Spine-Leaf datacenter fabric built from scratch with Linux, FRRouting, and GNS3. No vendor appliances, no black boxes. Just open-source tools and raw protocol mechanics.
![Topology](diagrams/architecture.png)

## What This Project Does

Builds a functional overlay network that:

- Extends L2 segments across an L3 routed underlay using VXLAN (RFC 7348)
- Replaces flood-and-learn with a BGP EVPN control plane (RFC 7432)
- Uses a Spine-Leaf architecture with a centralized BGP Route Reflector
- Runs entirely on Linux nodes with FRRouting (no Cisco/Arista/Juniper)

Every endpoint can reach every other endpoint across the fabric with zero flooding, verified by live Wireshark captures and FDB inspection.

## Architecture

```
                    ┌──────────────┐
                    │    SPINE     │
                    │  10.0.0.254  │
                    │ Route Reflector
                    └──┬───┬───┬──┘
                       │   │   │
            ┌──────────┘   │   └──────────┐
            │              │              │
      ┌─────┴─────┐ ┌─────┴─────┐ ┌─────┴─────┐
      │  LEAF-1   │ │  LEAF-2   │ │  LEAF-3   │
      │  10.0.0.1 │ │  10.0.0.2 │ │  10.0.0.3 │
      │   VTEP    │ │   VTEP    │ │   VTEP    │
      └─────┬─────┘ └─────┬─────┘ └─────┬─────┘
            │              │              │
      ┌─────┴─────┐ ┌─────┴─────┐ ┌─────┴─────┐
      │    PC1    │ │    PC2    │ │    PC3    │
      │172.16.10.11│172.16.10.12│ │172.16.10.13│
      └───────────┘ └───────────┘ └───────────┘

      ◄──────── VNI 10 (L2 Overlay) ────────►
```

![GNS3 Lab Topology](diagrams/topology_gns3.png)

## Why EVPN/VXLAN

Traditional datacenter networks (VLAN/STP) hit hard limits at scale:

| Problem | VLAN/STP | EVPN/VXLAN |
|---------|----------|------------|
| Segment limit | 4,094 VLANs | ~16M VNIs (24-bit) |
| Redundant links | Blocked by STP | All active (ECMP) |
| MAC learning | Flood-and-learn (BUM storms) | Proactive via BGP |
| VM mobility | Manual VLAN reconfiguration | BGP Type 2 re-advertisement |
| Multi-tenancy | Limited by VLAN count | VNI per tenant, overlapping IPs |

![Classic vs VXLAN](diagrams/classic_vs_vxlan.png)

## Prerequisites

| Tool | Version | Purpose |
|------|---------|---------|
| [GNS3](https://gns3.com/) | 2.2+ | Network simulation |
| [Alpine Linux](https://alpinelinux.org/) | 3.x (virt) | Base OS for nodes (qemu) |
| [FRRouting](https://frrouting.org/) | 8.x+ | BGP/OSPF routing suite |
| iproute2 | any | VXLAN/bridge/namespace setup |
| Wireshark | any | Packet analysis (optional) |

### GNS3 Node Setup

Each node uses Alpine Linux (virtual edition) with FRRouting installed:

```bash
# Inside each Alpine node
apk update
apk add frr
rc-update add frr default
```

Enable BGP and OSPF daemons in `/etc/frr/daemons`:

```
bgpd=yes
ospfd=yes
zebra=yes
```

## Quick Start

### 1. Import the GNS3 topology

Open `gns3/EVPN-VXLAN.gns3` in GNS3. You will need to re-link the Alpine Linux qemu image for each node (SPINE, LEAF-1, LEAF-2, LEAF-3).

### 2. Deploy FRRouting configs

Copy the config files to each node:

```bash
# On Spine
scp configs/spine/frr.conf root@<spine-ip>:/etc/frr/frr.conf
rc-service frr restart

# On Leaf-1
scp configs/leaf-1/frr.conf root@<leaf1-ip>:/etc/frr/frr.conf
rc-service frr restart

# Repeat for Leaf-2 and Leaf-3
```

### 3. Set up the overlay on each Leaf

```bash
# On Leaf-1
bash scripts/setup_leaf1.sh

# On Leaf-2
bash scripts/setup_leaf2.sh

# On Leaf-3
bash scripts/setup_leaf3.sh
```

### 4. Verify the fabric

```bash
# Check OSPF underlay
vtysh -c "show ip ospf neighbor"

# Check BGP EVPN sessions
vtysh -c "show bgp summary"

# Check EVPN routes
vtysh -c "show bgp l2vpn evpn"

# Test connectivity
ip netns exec vm1 ping -c 4 172.16.10.12
```

See `scripts/verify.sh` for the full verification checklist.

## IP Addressing

| Node | Loopback | Physical Link | Endpoint IP |
|------|----------|---------------|-------------|
| Spine (RR) | 10.0.0.254/32 | eth1: 192.168.1.1/30, eth2: 192.168.2.1/30, eth3: 192.168.3.1/30 | N/A |
| Leaf-1 (VTEP) | 10.0.0.1/32 | eth0: 192.168.1.2/30 | 172.16.10.11/24 |
| Leaf-2 (VTEP) | 10.0.0.2/32 | eth0: 192.168.2.2/30 | 172.16.10.12/24 |
| Leaf-3 (VTEP) | 10.0.0.3/32 | eth0: 192.168.3.2/30 | 172.16.10.13/24 |

Full addressing plan: [docs/addressing.md](docs/addressing.md)

## How It Works

### Control Plane (BGP EVPN)

1. Each Leaf establishes an iBGP session (AS 65000) with the Spine (Route Reflector)
2. Leaves send **Type 3 IMET routes**: "I participate in VNI 10"
3. Leaves send **Type 2 MAC/IP routes**: "MAC X is behind me on VNI 10"
4. The Spine reflects all routes to all peers
5. FRR's `zebra` daemon programs the Linux kernel FDB via Netlink

![Flood-and-Learn vs EVPN](diagrams/flood_vs_bgp.png)

### Data Plane (VXLAN)

1. VM sends a frame to bridge `br10`
2. Bridge consults FDB (pre-populated by EVPN)
3. `vxlan10` encapsulates: original frame + VXLAN header (VNI 10) + UDP/4789 + outer IP
4. Packet is routed through the OSPF underlay to the destination VTEP
5. Remote VTEP decapsulates and delivers to the local bridge

![Datapath](diagrams/datapath.png)

## Verification Evidence

<details>
<summary>OSPF Neighbors (Spine)</summary>

![OSPF](screenshots/ospf_neighbors.png)
</details>

<details>
<summary>BGP Summary (Spine)</summary>

![BGP](screenshots/bgp_summary.png)
</details>

<details>
<summary>EVPN Route Table</summary>

![EVPN Routes](screenshots/evpn_routes.png)
</details>

<details>
<summary>Type 2 MAC/IP Routes</summary>

![Type 2](screenshots/evpn_type2_macip.png)
</details>

<details>
<summary>Type 3 IMET Routes</summary>

![Type 3](screenshots/evpn_type3_imet.png)
</details>

<details>
<summary>FDB Entries (Leaf-1)</summary>

![FDB](screenshots/fdb_entries.png)
</details>

<details>
<summary>Cross-Fabric Ping Test</summary>

![Ping](screenshots/ping_test.png)
</details>

## Project Structure

```
.
├── README.md                   # This file
├── LICENSE                     # MIT
├── configs/                    # FRRouting configuration files
│   ├── spine/frr.conf          # Route Reflector
│   ├── leaf-1/frr.conf         # VTEP 1
│   ├── leaf-2/frr.conf         # VTEP 2
│   └── leaf-3/frr.conf         # VTEP 3
├── scripts/                    # Setup and verification
│   ├── setup_leaf1.sh          # Bridge + VXLAN + namespace
│   ├── setup_leaf2.sh
│   ├── setup_leaf3.sh
│   └── verify.sh               # Full verification checklist
├── diagrams/                   # Architecture diagrams
├── screenshots/                # Terminal output evidence
├── gns3/                       # GNS3 project file
│   └── EVPN-VXLAN.gns3
└── docs/
    └── addressing.md           # Full IP addressing plan
```

## Security Notes

VXLAN provides **no native encryption or authentication**. In production:

- Use IPsec or MACsec on the underlay
- Enable BGP MD5 authentication or TCP-AO
- Enforce microsegmentation at the hypervisor or leaf level
- Restrict management plane access with ACLs

## References

- RFC 7348: VXLAN
- RFC 7432: BGP MPLS-Based Ethernet VPN (EVPN)
- RFC 8365: A Network Virtualization Overlay Solution Using EVPN
- Dinesh Dutt, *Cloud Native Data Center Networking*, O'Reilly Media, 2019
- [FRRouting Documentation](https://docs.frrouting.org/)

## License

MIT
