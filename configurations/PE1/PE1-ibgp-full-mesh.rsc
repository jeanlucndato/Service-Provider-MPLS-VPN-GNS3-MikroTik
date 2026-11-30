# PE1 - iBGP full-mesh extension (adds sessions to PE3 and PE4)
# Loopback: 10.255.0.26/32 | template: PE-IBGP (already present on PE1)

/routing bgp connection
add name=PE1-to-PE3 instance=default local.address=10.255.0.26 local.role=ibgp remote.address=10.255.0.30 remote.as=65000 templates=PE-IBGP
add name=PE1-to-PE4 instance=default local.address=10.255.0.26 local.role=ibgp remote.address=10.255.0.38 remote.as=65000 templates=PE-IBGP
