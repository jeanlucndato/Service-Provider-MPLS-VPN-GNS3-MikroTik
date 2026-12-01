# ==============================================================================
# PE2 - Provider Edge router
# Lab: MikroTik ISP MPLS L3VPN (GNS3) | RouterOS 7.23.8 | Loopback 10.255.0.34/32
# ==============================================================================

/interface bridge
add name=br-custA
add name=br-custB
add name=loopback

/interface ethernet
set [ find default-name=ether1 ] name=ether11
set [ find default-name=ether2 ] name=ether12
set [ find default-name=ether3 ] name=ether13
set [ find default-name=ether4 ] name=ether14
set [ find default-name=ether5 ] name=ether15
set [ find default-name=ether6 ] name=ether16
set [ find default-name=ether7 ] name=ether17
set [ find default-name=ether8 ] name=ether18
set [ find default-name=ether9 ] name=ether19
set [ find default-name=ether10 ] name=ether20

/ip vrf
add interfaces=br-custA name=CUST-A
add interfaces=br-custB name=CUST-B

/routing bgp instance
add as=65000 name=default router-id=10.255.0.34

/routing bgp template
add afi=vpnv4 as=65000 input.filter=VPNV4-IN name=PE2-IBGP \
    output.filter-chain=VPNV4-OUT

/routing ospf instance
add name=CORE-OSPF router-id=10.255.0.34

/routing ospf area
add instance=CORE-OSPF name=BACKBONE

/ip address
add address=10.10.10.34/30 comment="to P2" interface=ether11 network=10.10.10.32
add address=10.255.0.34/32 comment=loopback interface=loopback network=10.255.0.34
add address=192.168.20.1/24 comment=CUST-A interface=br-custA network=192.168.20.0
add address=192.168.40.1/24 comment=CUST-B interface=br-custB network=192.168.40.0

/mpls ldp
add disabled=no lsr-id=10.255.0.34 transport-addresses=10.255.0.34

/mpls ldp interface
add interface=all

/routing bgp connection
add instance=default local.address=10.255.0.34 .role=ibgp name=PE2-to-PE1 \
    remote.address=10.255.0.26 .as=65000 templates=PE2-IBGP
add instance=default local.address=10.255.0.34 .role=ibgp name=PE2-to-PE3 \
    remote.address=10.255.0.30 .as=65000 templates=PE2-IBGP
add instance=default local.address=10.255.0.34 .role=ibgp name=PE2-to-PE4 \
    remote.address=10.255.0.38 .as=65000 templates=PE2-IBGP

/routing bgp vpn
add export.redistribute=connected .route-targets=65000:100 \
    import.route-targets=65000:100 instance=default label-allocation-policy=\
    per-vrf name=bgp-mpls-vpn-1 route-distinguisher=65000:100 vrf=CUST-A
add export.redistribute=connected .route-targets=65000:200 \
    import.route-targets=65000:200 instance=default label-allocation-policy=\
    per-vrf name=bgp-mpls-vpn-2 route-distinguisher=65000:200 vrf=CUST-B

/routing filter community-ext-list
add communities=rt:65000:100 list=VPN-RT-OK
add communities=rt:65000:200 list=VPN-RT-OK

/routing filter rule
add chain=VPNV4-IN rule=\
    "if (afi vpnv4 && bgp-ext-communities any-list VPN-RT-OK) { accept; }"
add chain=VPNV4-IN rule="reject;"
add chain=VPNV4-OUT rule="if (afi vpnv4) { accept; }"
add chain=VPNV4-OUT rule="reject;"

/routing ospf interface-template
add area=BACKBONE networks=10.10.10.32/30
add area=BACKBONE networks=10.255.0.34/32 passive

/system identity
set name=PE2

/tool romon
set enabled=yes
