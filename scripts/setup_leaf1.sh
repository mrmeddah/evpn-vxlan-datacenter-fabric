#!/bin/bash
# setup_leaf1.sh
# Configures Leaf-1 as a VTEP: bridge, VXLAN interface, and simulated endpoint.
# Run as root on the Leaf-1 node.

set -e

echo "[*] Configuring Leaf-1 (VTEP 10.0.0.1)..."

# 1. Create Linux bridge for VNI 10
ip link add br10 type bridge
ip link set br10 up

# 2. Create VXLAN interface
#    - VNI 10, standard VXLAN port 4789
#    - local = VTEP loopback address
#    - nolearning = delegate MAC learning to EVPN control plane
ip link add vxlan10 type vxlan id 10 dstport 4789 \
    local 10.0.0.1 nolearning
ip link set vxlan10 up

# 3. Attach VXLAN interface to the bridge
ip link set vxlan10 master br10

# 4. Create simulated endpoint (network namespace acting as a VM)
ip netns add vm1
ip link add veth0 type veth peer name veth1
ip link set veth1 netns vm1
ip link set veth0 master br10
ip link set veth0 up
ip netns exec vm1 ip addr add 172.16.10.11/24 dev veth1
ip netns exec vm1 ip link set veth1 up
ip netns exec vm1 ip link set lo up

echo "[+] Leaf-1 configured successfully."
echo "    Bridge:    br10"
echo "    VXLAN:     vxlan10 (VNI 10, local 10.0.0.1)"
echo "    Endpoint:  vm1 (172.16.10.11/24)"
