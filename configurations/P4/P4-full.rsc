# ==============================================================================
# P4 - Provider core router
# Lab: MikroTik ISP MPLS L3VPN (GNS3) | RouterOS 7.23.8 | Loopback 10.255.0.10/32
# ==============================================================================

/interface bridge
add name=lo0 protocol-mode=none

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

/routing ospf instance
add name=CORE-OSPF router-id=10.255.0.10

/routing ospf area
add instance=CORE-OSPF name=BACKBONE

/ip address
add address=10.10.10.10/30 comment="to P3" interface=ether12 network=10.10.10.8
add address=10.10.10.17/30 comment="to P2" interface=ether13 network=10.10.10.16
add address=10.10.10.14/30 comment="to P1" interface=ether14 network=10.10.10.12
add address=10.10.10.37/30 comment="to PE4" interface=ether15 network=10.10.10.36
add address=10.255.0.10/32 comment=loopback interface=lo0 network=10.255.0.10

/mpls ldp
add disabled=no lsr-id=10.255.0.10 transport-addresses=10.255.0.10

/mpls ldp interface
add interface=ether12
add interface=ether13
add interface=ether14
add interface=ether15
add interface=lo0

/routing ospf interface-template
add area=BACKBONE networks=10.10.10.8/30
add area=BACKBONE networks=10.10.10.12/30
add area=BACKBONE networks=10.10.10.16/30
add area=BACKBONE networks=10.10.10.36/30
add area=BACKBONE networks=10.255.0.10/32 passive

/system identity
set name=P4

/tool romon
set enabled=yes
