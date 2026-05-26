# IP Addressing Plan

## Underlay (OSPF Area 0)

| Link | Subnet | Node | Interface | IP |
|------|--------|------|-----------|-----|
| Spine ↔ Leaf-1 | 192.168.1.0/30 | Spine | eth1 | 192.168.1.1 |
| | | Leaf-1 | eth0 | 192.168.1.2 |
| Spine ↔ Leaf-2 | 192.168.2.0/30 | Spine | eth2 | 192.168.2.1 |
| | | Leaf-2 | eth0 | 192.168.2.2 |
| Spine ↔ Leaf-3 | 192.168.3.0/30 | Spine | eth3 | 192.168.3.1 |
| | | Leaf-3 | eth0 | 192.168.3.2 |

## Loopbacks (VTEP / Router IDs)

| Node | Loopback IP | Role |
|------|-------------|------|
| Spine | 10.0.0.254/32 | Route Reflector |
| Leaf-1 | 10.0.0.1/32 | VTEP |
| Leaf-2 | 10.0.0.2/32 | VTEP |
| Leaf-3 | 10.0.0.3/32 | VTEP |

## Overlay (VNI 10)

| Endpoint | Leaf | Namespace | IP |
|----------|------|-----------|-----|
| vm1 | Leaf-1 | vm1 | 172.16.10.11/24 |
| vm1 | Leaf-2 | vm1 | 172.16.10.12/24 |
| vm1 | Leaf-3 | vm1 | 172.16.10.13/24 |

## BGP

| Parameter | Value |
|-----------|-------|
| ASN | 65000 (iBGP) |
| Address Family | L2VPN EVPN (AFI 25, SAFI 70) |
| VNI | 10 |
| Route Target | 65000:10 |
| VXLAN Port | UDP/4789 |
