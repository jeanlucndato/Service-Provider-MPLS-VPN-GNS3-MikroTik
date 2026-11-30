# PE2 - iBGP full-mesh extension (adds sessions to PE3 and PE4)
# Loopback: 10.255.0.34/32 | template: PE2-IBGP (already present on PE2)

/routing bgp connection
add name=PE2-to-PE3 instance=default local.address=10.255.0.34 local.role=ibgp remote.address=10.255.0.30 remote.as=65000 templates=PE2-IBGP
add name=PE2-to-PE4 instance=default local.address=10.255.0.34 local.role=ibgp remote.address=10.255.0.38 remote.as=65000 templates=PE2-IBGP

# Cleanup done manually on PE2 (kept as documentation, not executed):
#  - removed the duplicate PE2-to-PE1 connection (the one without remote.as)
#  - removed the duplicate VPNV4-IN / VPNV4-OUT accept rules placed after "reject;"
