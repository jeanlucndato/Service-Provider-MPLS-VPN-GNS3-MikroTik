<div align="center">

# Service Provider MPLS L3VPN Lab

### Building an operator-grade MPLS VPN backbone with MikroTik RouterOS v7 in GNS3

![MPLS](https://img.shields.io/badge/MPLS-L3VPN-0A66C2?style=for-the-badge)
![BGP](https://img.shields.io/badge/MP--BGP-VPNv4-2E7D32?style=for-the-badge)
![OSPF](https://img.shields.io/badge/OSPF-Underlay-F57C00?style=for-the-badge)
![MikroTik](https://img.shields.io/badge/MikroTik-RouterOS%20v7-293239?style=for-the-badge)
![GNS3](https://img.shields.io/badge/GNS3-Lab-6A1B9A?style=for-the-badge)

**8 routers · 2 isolated customers · 8 customer sites · 6 iBGP VPNv4 sessions · 100% end-to-end connectivity**

</div>

![Lab topology](Screenshots/lab-topology.png)

---

## 🎯 Summary

This project reproduces the way a telecom operator sells **private WAN services** to businesses: one shared backbone, many customers, each with its own isolated network.

I designed, built, debugged and documented the full stack by hand:

- an **OSPF + LDP** core that carries MPLS labels
- **MP-BGP VPNv4** between the provider edge routers
- **VRF-based multi-tenancy** with route distinguishers and route targets
- **proof of isolation**: two customers share the same routers and never see each other's routes

> This is a lab environment, not a production deployment. Every router configuration is exported in this repository so the whole lab can be rebuilt.

## 📊 At a glance

| | |
|---|---|
| **Provider core** | 4 P routers in a full mesh |
| **Provider edge** | 4 PE routers, one per P router |
| **Customers** | 2 (CUST-A and CUST-B), 4 sites each |
| **Underlay** | OSPF area 0, /32 loopbacks, /30 point-to-point links |
| **Label distribution** | LDP, LSR ID bound to the loopback |
| **Overlay** | iBGP AS 65000, VPNv4, full mesh between PE1 to PE4 |
| **Platform** | MikroTik RouterOS 7.23.8 on GNS3 |

## 🗺️ Architecture

```mermaid
graph TD
    NAT((NAT)) --- P1

    subgraph Core["Provider core · OSPF + LDP (MPLS)"]
        P1 --- P2
        P1 --- P3
        P1 --- P4
        P2 --- P3
        P2 --- P4
        P3 --- P4
    end

    P1 --- PE1
    P2 --- PE2
    P3 --- PE3
    P4 --- PE4

    PE1 --- A1["CUST-A<br/>192.168.10.0/24"]
    PE1 --- B1["CUST-B<br/>192.168.30.0/24"]
    PE2 --- A2["CUST-A<br/>192.168.20.0/24"]
    PE2 --- B2["CUST-B<br/>192.168.40.0/24"]
    PE3 --- A3["CUST-A<br/>192.168.50.0/24"]
    PE3 --- B3["CUST-B<br/>192.168.70.0/24"]
    PE4 --- A4["CUST-A<br/>192.168.60.0/24"]
    PE4 --- B4["CUST-B<br/>192.168.80.0/24"]
```

### Addressing plan

| Router | Role | Loopback (/32) | Uplink |
|--------|------|----------------|--------|
| P1 | Core | 10.255.0.1 | Full mesh, NAT node attached |
| P2 | Core | 10.255.0.2 | Full mesh |
| P3 | Core | 10.255.0.6 | Full mesh |
| P4 | Core | 10.255.0.10 | Full mesh |
| PE1 | Edge | 10.255.0.26 | 10.10.10.26/30 to P1 (10.10.10.25) |
| PE2 | Edge | 10.255.0.34 | 10.10.10.34/30 to P2 (10.10.10.33) |
| PE3 | Edge | 10.255.0.30 | 10.10.10.30/30 to P3 (10.10.10.29) |
| PE4 | Edge | 10.255.0.38 | 10.10.10.38/30 to P4 (10.10.10.37) |

### Customer VPNs

| Customer | VRF | RD / RT | PE1 | PE2 | PE3 | PE4 |
|----------|-----|---------|-----|-----|-----|-----|
| A | CUST-A | 65000:100 | 192.168.10.0/24 | 192.168.20.0/24 | 192.168.50.0/24 | 192.168.60.0/24 |
| B | CUST-B | 65000:200 | 192.168.30.0/24 | 192.168.40.0/24 | 192.168.70.0/24 | 192.168.80.0/24 |

## 🔬 How a customer packet crosses the network

When a CUST-A host on PE1's site pings a CUST-A host on PE3's site:

1. **PE1** looks up the destination in the `CUST-A` VRF. The route was learned from PE3 over MP-BGP VPNv4, so PE1 knows the VPN label PE3 expects.
2. PE1 pushes **two labels**: the VPN label (identifies the customer VRF on PE3) and the LDP transport label (gets the packet to PE3's loopback).
3. The **P routers** swap only the transport label. They hold no customer routes at all, which is why a traceroute inside the VPN shows the core hops as timeouts.
4. The last P router removes the transport label, and **PE3** uses the VPN label to deliver the packet inside the `CUST-A` VRF.

This split is what lets an operator scale to thousands of customers without the core ever learning a single customer prefix.

## 🛠️ Build steps

| # | Phase | What was done |
|---|-------|---------------|
| 1 | Addressing | /30 links and one /32 loopback per router |
| 2 | OSPF underlay | Instance `CORE-OSPF`, area `BACKBONE` (0.0.0.0), loopbacks reachable everywhere |
| 3 | MPLS / LDP | LDP on core links and on the loopback, LSR ID = loopback |
| 4 | MP-BGP VPNv4 | iBGP AS 65000 on loopbacks, route-target filtering with `VPN-RT-OK`, filter chains `VPNV4-IN` and `VPNV4-OUT` |
| 5 | VRFs | `CUST-A` and `CUST-B` with their own RD and RT, connected routes exported into BGP VPN |
| 6 | Isolation test | Second customer added to prove no route leaks between VPNs |
| 7 | Scale-out | Same design extended to PE3 and PE4, full mesh of 6 iBGP sessions |

### Configuration excerpts

The exact configurations are in [`configurations/`](configurations/). Representative commands:

```routeros
# MPLS / LDP (PE1)
/mpls ldp set enabled=yes lsr-id=10.255.0.26 transport-addresses=10.255.0.26
/mpls ldp interface add interface=ether11
/mpls ldp interface add interface=loopback

# Customer VRF and its BGP VPN (PE1, CUST-A)
/ip vrf add name=CUST-A interfaces=br-custA
/routing bgp vpn add vrf=CUST-A route-distinguisher=65000:100 \
    import.route-targets=65000:100 export.route-targets=65000:100 \
    export.redistribute=connected label-allocation-policy=per-vrf
```

## ✅ Results

### Control plane: iBGP VPNv4 sessions

![BGP sessions](Screenshots/routing-bgp-session.png)

The PE routers hold established iBGP sessions and exchange VPNv4 prefixes.

### Data plane: VRF routing table

![VRF routing table](Screenshots/routing-table.png)

Each VRF holds the routes of all its customer's sites, learned over BGP VPNv4 through the MPLS core, plus the locally connected site.

### Test summary

| Test | Result |
|------|--------|
| Loopback to loopback across the core | ✅ Replies |
| CUST-A site to site (all 4 sites) | ✅ Replies |
| CUST-B site to site (all 4 sites) | ✅ Replies |
| CUST-A to CUST-B | ✅ **No route** (isolation confirmed) |
| CUST-B to CUST-A | ✅ **No route** (isolation confirmed) |
| Traceroute inside a VRF | ✅ Core hops hidden, as expected with MPLS |

## 🧪 Test it yourself

Run these on a PE router (PE1 in the examples). Each block says what you should see.

### 1. Underlay health: OSPF and LDP

```routeros
/routing ospf neighbor print
/ip route print where ospf
/mpls ldp neighbor print
/mpls forwarding-table print
```

Expected: OSPF neighbors in `Full`, all /32 loopbacks learned, LDP neighbors operational, label bindings in the forwarding table.

### 2. Control plane: BGP VPNv4

```routeros
/routing bgp session print
/routing bgp vpn print
```

Expected: sessions to the other PE routers established with VPNv4 prefixes, and one BGP VPN per VRF (65000:100 and 65000:200).

### 3. Customer routing tables

```routeros
/ip vrf print
/ip route print where routing-table=CUST-A
/ip route print where routing-table=CUST-B
```

Expected: each table contains only its own customer's prefixes.

### 4. Core connectivity (loopback to loopback)

```routeros
/ping 10.255.0.34 src-address=10.255.0.26 count=4
/ping 10.255.0.30 src-address=10.255.0.26 count=4
/ping 10.255.0.38 src-address=10.255.0.26 count=4
```

### 5. End-to-end connectivity inside each VPN

```routeros
# CUST-A
/ping 192.168.20.1 routing-table=CUST-A src-address=192.168.10.1 count=4
/ping 192.168.50.1 routing-table=CUST-A src-address=192.168.10.1 count=4
/ping 192.168.60.1 routing-table=CUST-A src-address=192.168.10.1 count=4

# CUST-B
/ping 192.168.40.1 routing-table=CUST-B src-address=192.168.30.1 count=4
/ping 192.168.70.1 routing-table=CUST-B src-address=192.168.30.1 count=4
/ping 192.168.80.1 routing-table=CUST-B src-address=192.168.30.1 count=4
```

Expected: replies on every command.

### 6. Customer isolation

```routeros
/ping 192.168.30.1 routing-table=CUST-A src-address=192.168.10.1 count=4
/ping 192.168.10.1 routing-table=CUST-B src-address=192.168.30.1 count=4
```

Expected: **no route** in both directions. Same routers, separate networks.

### 7. Label-switched path

```routeros
/tool traceroute 192.168.50.1 routing-table=CUST-A src-address=192.168.10.1
```

Expected: the core hops time out and the destination answers. The P routers switch labels and never look at the customer IP header.

### 8. Resilience (optional, not part of the recorded results)

Start a continuous ping on PE1, then disable one core link on a P router and watch the traffic reconverge over another path:

```routeros
# On PE1
/ping 192.168.50.1 routing-table=CUST-A src-address=192.168.10.1

# On a P router (replace with a real core interface)
/interface disable <core-interface>
/interface enable <core-interface>
```

## 🧯 Problems solved along the way

| Symptom | Root cause | Fix |
|---------|-----------|-----|
| iBGP session established but "no route" in the VRF | One side used `afi=ip` instead of `afi=vpnv4` | Set `afi=vpnv4` on both ends of the session |
| Normal ping works, loopback to loopback fails | The loopback interface was missing from `/mpls ldp interface` | Add it and recreate the loopback address |
| LDP neighbor stuck in a throttled state on a PE | The P-side interface and OSPF template for the PE link were missing | Add the interface to LDP and the /30 to OSPF on the P router |
| Duplicated routes in a VRF table | Duplicate entries under `/routing bgp vpn` | Keep one entry per VRF |

The method each time: check OSPF, then LDP, then BGP, then the VRF, one layer at a time.

## 💼 Skills demonstrated

| Area | Evidence in this repo |
|------|-----------------------|
| **Routing** | OSPF design, iBGP, address families, route filtering |
| **MPLS** | LDP, label switching, L3VPN architecture |
| **Multi-tenancy** | VRFs, RD/RT design, customer isolation |
| **Troubleshooting** | Layer-by-layer diagnosis, documented root causes |
| **Documentation** | Addressing plan, test procedure, reproducible exports |
| **Version control** | Structured Git repository with per-router configurations |

## 🔁 Reproduce the lab

1. Build the topology shown above in GNS3 with MikroTik RouterOS v7 routers.
2. Upload each router's file from `configurations/` to the matching router.
3. Run `/import file-name=<router>-full.rsc` on each one. Interface names must match the topology.
4. Follow the **Test it yourself** section to validate.

## 📁 Repository structure

```
.
├── README.md
├── Screenshots/
│   ├── lab-topology.png
│   ├── routing-bgp-session.png
│   └── routing-table.png
└── configurations/
    ├── P1/P1-full.rsc
    ├── P2/P2-full.rsc
    ├── P3/P3-full.rsc
    ├── P4/P4-full.rsc
    ├── PE1/PE1-full.rsc
    ├── PE2/PE2-full.rsc
    ├── PE3/PE3-full.rsc
    └── PE4/PE4-full.rsc
```

Exports were made with `/export hide-sensitive` on RouterOS 7.23.8.


## 👤 Author

**Ndato Jean-Luc**, networking and cybersecurity

- LinkedIn: www.linkedin.com/in/jeanluck-ndato
- GitHub: (https://github.com/jeanlucndato)

If this lab is useful to you, a star on the repository is always appreciated.