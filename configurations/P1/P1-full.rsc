# ==============================================================================
# P1 - Provider core router (also NAT/WAN gateway via ether1)
# Lab: MikroTik ISP MPLS L3VPN (GNS3) | RouterOS 7.23.8 | Loopback 10.255.0.1/32
# ==============================================================================

/interface bridge
add name=lo0 protocol-mode=none

/interface ethernet
set [ find default-name=ether1 ] comment="to WAN (NAT1)"
set [ find default-name=ether2 ] comment="to P2"
set [ find default-name=ether3 ] comment="to P3"
set [ find default-name=ether4 ] comment="to P4"
set [ find default-name=ether5 ] comment="to PE1"

/routing ospf instance
add name=CORE-OSPF router-id=10.255.0.1

/routing ospf area
add instance=CORE-OSPF name=BACKBONE

/ip address
add address=10.10.10.1/30 comment="to P2" interface=ether2 network=10.10.10.0
add address=10.10.10.5/30 comment="to P3" interface=ether3 network=10.10.10.4
add address=10.10.10.13/30 comment="to P4" interface=ether4 network=10.10.10.12
add address=10.10.10.25/30 comment="to PE1" interface=ether5 network=10.10.10.24
add address=10.255.0.1/32 comment=loopback interface=lo0 network=10.255.0.1

/ip dhcp-client
add interface=ether1 name=client1

/mpls ldp
add disabled=no lsr-id=10.255.0.1 transport-addresses=10.255.0.1

/mpls ldp interface
add interface=ether2
add interface=ether3
add interface=ether4
add interface=ether5
add interface=lo0

/routing ospf interface-template
add area=BACKBONE networks=10.10.10.0/30
add area=BACKBONE networks=10.10.10.4/30
add area=BACKBONE networks=10.10.10.12/30
add area=BACKBONE networks=10.10.10.24/30
add area=BACKBONE networks=192.168.122.0/24
add area=BACKBONE networks=10.255.0.1/32 passive

/system identity
set name=P1

/tool romon
set enabled=yes
