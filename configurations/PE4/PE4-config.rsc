# PE4 - MikroTik ISP MPLS VPN lab (RouterOS 7.23.8)
# Role: Provider Edge, uplink to P4 (PE4 ether12 <-> P4 ether15)
# Loopback: 10.255.0.38/32 | iBGP AS 65000 | VRFs: CUST-A, CUST-B
# Note: OSPF instance/area names (CORE-OSPF / BACKBONE) follow the lab; adapt if different.

/system identity set name=PE4

# --- Interfaces ---
/interface bridge
add name=loopback comment="Loopback for OSPF/LDP/iBGP"
add name=br-custA comment="CUST-A customer side"
add name=br-custB comment="CUST-B customer side"

# --- Addressing ---
/ip address
add address=10.10.10.38/30 interface=ether12 comment="to P4 ether15"
add address=10.255.0.38/32 interface=loopback network=10.255.0.38
add address=192.168.60.1/24 interface=br-custA
add address=192.168.80.1/24 interface=br-custB

# --- IGP (OSPF) ---
/routing ospf instance
add name=CORE-OSPF router-id=10.255.0.38
/routing ospf area
add name=BACKBONE area-id=0.0.0.0 instance=CORE-OSPF
/routing ospf interface-template
add area=BACKBONE networks=10.10.10.36/30
add area=BACKBONE networks=10.255.0.38/32 passive

# --- MPLS / LDP ---
/mpls ldp
add lsr-id=10.255.0.38 transport-addresses=10.255.0.38
/mpls ldp interface
add interface=ether12
add interface=loopback

# --- VRFs ---
/ip vrf
add name=CUST-A interfaces=br-custA
add name=CUST-B interfaces=br-custB

# --- BGP VPNv4 route filtering ---
/routing filter community-ext-list
add communities=rt:65000:100 list=VPN-RT-OK
add communities=rt:65000:200 list=VPN-RT-OK
/routing filter rule
add chain=VPNV4-IN rule="if (afi vpnv4 && bgp-ext-communities any-list VPN-RT-OK) { accept; }"
add chain=VPNV4-IN rule="reject;"
add chain=VPNV4-OUT rule="if (afi vpnv4) { accept; }"
add chain=VPNV4-OUT rule="reject;"

# --- iBGP (full mesh over loopbacks) ---
/routing bgp instance
add name=default as=65000 router-id=10.255.0.38
/routing bgp template
add name=PE4-IBGP as=65000 afi=vpnv4 input.filter=VPNV4-IN output.filter-chain=VPNV4-OUT
/routing bgp connection
add name=PE4-to-PE1 instance=default local.address=10.255.0.38 local.role=ibgp remote.address=10.255.0.26 remote.as=65000 templates=PE4-IBGP
add name=PE4-to-PE2 instance=default local.address=10.255.0.38 local.role=ibgp remote.address=10.255.0.34 remote.as=65000 templates=PE4-IBGP
add name=PE4-to-PE3 instance=default local.address=10.255.0.38 local.role=ibgp remote.address=10.255.0.30 remote.as=65000 templates=PE4-IBGP

# --- BGP/MPLS VPN (per-VRF RD/RT) ---
/routing bgp vpn
add name=bgp-mpls-vpn-1 vrf=CUST-A instance=default route-distinguisher=65000:100 import.route-targets=65000:100 export.route-targets=65000:100 export.redistribute=connected label-allocation-policy=per-vrf
add name=bgp-mpls-vpn-2 vrf=CUST-B instance=default route-distinguisher=65000:200 import.route-targets=65000:200 export.route-targets=65000:200 export.redistribute=connected label-allocation-policy=per-vrf
