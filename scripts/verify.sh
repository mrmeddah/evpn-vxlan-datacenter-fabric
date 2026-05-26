#!/bin/bash
# verify.sh
# Comprehensive verification of the EVPN/VXLAN fabric.
# Run individual sections from the appropriate node (Spine or Leaf).

echo "============================================"
echo "  EVPN/VXLAN Fabric Verification Commands"
echo "============================================"
echo ""

echo "--- 1. OSPF Underlay ---"
echo "Run on any node:"
echo "  vtysh -c \"show ip ospf neighbor\""
echo "  vtysh -c \"show ip route ospf\""
echo ""

echo "--- 2. BGP Sessions ---"
echo "Run on Spine:"
echo "  vtysh -c \"show bgp summary\""
echo ""

echo "--- 3. EVPN Route Table (full) ---"
echo "Run on Spine:"
echo "  vtysh -c \"show bgp l2vpn evpn\""
echo ""

echo "--- 4. EVPN Type 2 Routes (MAC/IP) ---"
echo "Run on Spine:"
echo "  vtysh -c \"show bgp l2vpn evpn route type macip\""
echo ""

echo "--- 5. EVPN Type 3 Routes (IMET/Multicast) ---"
echo "Run on Spine:"
echo "  vtysh -c \"show bgp l2vpn evpn route type multicast\""
echo ""

echo "--- 6. VNI Status ---"
echo "Run on any Leaf:"
echo "  vtysh -c \"show bgp l2vpn evpn vni\""
echo ""

echo "--- 7. VXLAN / Bridge FDB ---"
echo "Run on any Leaf:"
echo "  bridge fdb show dev vxlan10"
echo "  ip -d link show vxlan10"
echo "  ip link show master br10"
echo ""

echo "--- 8. Connectivity Tests ---"
echo "Run on Leaf-1:"
echo "  ip netns exec vm1 ping -c 4 172.16.10.12    # to Leaf-2"
echo "  ip netns exec vm1 ping -c 4 172.16.10.13    # to Leaf-3"
echo "  ip netns exec vm1 arp -n"
echo ""

echo "--- 9. Wireshark Filters ---"
echo "  BGP Control Plane:  tcp.port == 179"
echo "  VXLAN Data Plane:   udp.port == 4789"
echo "  Tip: Right-click VXLAN packet > Decode As > VXLAN"
echo ""

echo "============================================"
echo "  Expected: 0% packet loss on all pings,"
echo "  3 OSPF neighbors on Spine,"
echo "  Type 2 + Type 3 routes from all Leaves."
echo "============================================"
