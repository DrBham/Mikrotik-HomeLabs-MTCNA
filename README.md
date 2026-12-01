<div align="center">

# MikroTik MTCNA Home Labs

**Hands-on RouterOS labs covering MTCNA topics, built in GNS3 and on a hAP lite**

![RouterOS](https://img.shields.io/badge/MikroTik-RouterOS%20CHR-2563eb?style=flat-square)
![GNS3](https://img.shields.io/badge/GNS3-Virtual%20Lab-0f766e?style=flat-square)
![Completed](https://img.shields.io/badge/Completed-LAB--01%20to%20LAB--09-16a34a?style=flat-square)
![Planned](https://img.shields.io/badge/Planned-LAB--10%20to%20LAB--14-ca8a04?style=flat-square)

</div>

## Overview

Fourteen hands-on MikroTik RouterOS labs for practising the topics of the MTCNA course outline (2026). LAB-01 to LAB-09 are completed: they grow one network step by step, from a single router with one LAN to two sites linked by static routing, then add a bridged LAN with ARP control and day-to-day management with backups, and bandwidth limits with queues. LAB-10 to LAB-14 are step-by-step guides for the remaining topics (advanced firewall and NAT, PPPoE and VPN, tools, wireless, and device management on real hardware) and are being worked through one by one.

Each lab follows the same workflow: **learn → configure → verify → troubleshoot → document**. Lab write-ups record the goal, topology, configuration, test results, and lessons learned.

## Lab Environment

| Tool | Role |
|---|---|
| **GNS3** | Topology design and node connections |
| **MikroTik CHR (RouterOS)** | Routers for addressing, DHCP, NAT, firewall, and routing |
| **Oracle VirtualBox** | Virtualization and host-only management network |
| **WinBox** | RouterOS administration |
| **VPCS** | Simulated clients for connectivity tests |
| **MikroTik hAP lite (RB941-2nD)** | Real hardware for the planned wireless lab |

## Labs

| Lab | Topic | Skills | Status |
|---|---|---|---|
| [LAB-01 — RouterOS Foundation](LAB-01%20RouterOS%20Foundation/) | Interfaces and IPv4 addressing | LAN setup, subnetting, connected routes, ICMP | Completed |
| [LAB-02 — WAN & DHCP Client](LAB-02%20WAN%20%26%20DHCP%20Client/) | Simulated ISP and dynamic WAN | DHCP client, WAN lease, default route, DNS simulation | Completed |
| [LAB-03 — NAT & Internet Access](LAB-03%20NAT%20%26%20Internet%20Access/) | Source NAT | Masquerade, NAT counters, connection tracking | Completed¹ |
| [LAB-04 — Firewall Fundamental](LAB-04%20Firewall%20Fundamental/) | Stateful filtering | Input/forward/output chains, connection states, rule order | Completed |
| [LAB-05 — DHCP Server & LAN Client Management](LAB-05%20DHCP%20Server%20%26%20LAN%20Client%20Management/) | Dynamic LAN addressing | DHCP pool, network, leases, DORA, troubleshooting | Completed |
| [LAB-06 — Routing Fundamental](LAB-06%20Routing%20Fundamental/) | HQ–Branch integration | Static routes, forward policy, NAT exemption, two-way testing | Completed² |
| [LAB-07 — Bridging and ARP](LAB-07%20Bridging%20and%20ARP/) | Switched LAN | Bridge ports, MAC learning, ARP `reply-only`, static ARP | Completed |
| [LAB-08 — RouterOS Management and Backup](LAB-08%20RouterOS%20Management%20and%20Backup/) | Device management | Users and groups, services, NTP, scripts and scheduler, backup and restore | Completed |
| [LAB-09 — QoS and Bandwidth Management](LAB-09%20QoS%20and%20Bandwidth%20Management/) | Traffic shaping | Simple queues, burst, PCQ | Completed |

¹ LAB-03 verifies NAT and connectivity to the **simulated ISP**, not access to the public Internet.
² Two-way connectivity was validated, then extended with DNS for both LANs, a reserved transit address, a BRANCH firewall, and management hardening on all routers.

### Planned labs

These step-by-step guides fill the remaining MTCNA topics. Each one is written but **not yet performed**; its status changes to Completed once screenshots and an export are added.

| Lab | Topic | Skills | Status |
|---|---|---|---|
| [LAB-10 — Advanced Firewall and Port Forwarding](LAB-10%20Advanced%20Firewall%20and%20Port%20Forwarding/) | Firewall | Interface lists, address lists, logging, src-nat, dst-nat, redirect, FastTrack | Planned |
| [LAB-11 — PPPoE, VPN and Routing Choices](LAB-11%20PPPoE%20and%20Tunnels/) | Access, VPN, routing | PPP profile and secrets, PPPoE client, L2TP remote-access VPN, IP Cloud, Back to Home, distance, ECMP | Planned |
| [LAB-12 — Network Tools and Troubleshooting](LAB-12%20Network%20Tools%20and%20Troubleshooting/) | Operations | Netwatch, MAC ping, Profiler, IP Scan, Torch, sniffer, logging, SNMP, supout.rif, break-fix scenarios | Planned |
| [LAB-13 — Wireless with hAP lite](LAB-13%20Wireless%20with%20hAP%20lite/) | Wireless (real hardware) | AP and station modes, WPA2/WPA3 check, access list, client isolation, WPS, registration table | Planned |
| [LAB-14 — Device Management with hAP lite](LAB-14%20Device%20Management%20with%20hAP%20lite/) | Device management (real hardware) | Default config, Quick Set, WebFig, MAC-WinBox, RoMON, upgrades, RouterBOOT, device-mode, Netinstall | Planned |

## MTCNA Outline Coverage

Mapping of the MTCNA course outline (last edited 29 September 2026) to the labs. ✅ completed · 🟡 planned guide · ⚪ not possible in this lab setup.

| Module | Topics | Labs |
|---|---|---|
| 1. Introduction | WinBox, identity, IP services, logins, packages, backup vs export, restore, reset, Safe Mode, CHR licence | ✅ LAB-01, LAB-06, LAB-08 |
| | Default configuration, Quick Set, WebFig, MAC-WinBox, MAC-Telnet, RoMON, CLI principles, IPv6 defaults, RouterOS and RouterBOOT upgrade, device-mode, editing an export, Netinstall, Flashfig, licence levels | 🟡 LAB-14 |
| | Console cable | ⚪ hAP lite has no console port (theory in LAB-14) |
| 2. Bridging | Bridge, ports, IP on the bridge | ✅ LAB-07 |
| | Bridging a wireless network | 🟡 LAB-13 |
| | Station bridge | ⚪ needs two MikroTik wireless devices |
| 3. DHCP | DHCP client and server, leases, pool and ranges, ARP modes and table, DNS | ✅ LAB-02, LAB-05, LAB-06, LAB-07 |
| 4. Routing | Static and default routes, route flags | ✅ LAB-02, LAB-06 |
| | Administrative distance, longest prefix match, ECMP | 🟡 LAB-11 |
| 5. Wireless | 802.11 concepts, packages, AP and station, security, access list, client isolation, WPA2/WPA3, management frames, WPS, scan, registration table | 🟡 LAB-13 |
| 6. Firewall | Connection tracking, filter, input and forward, masquerade | ✅ LAB-03, LAB-04 |
| | Interface lists, address lists, src-nat, dst-nat, redirect, FastTrack, Fast Path, logging | 🟡 LAB-10 |
| 7. QoS | Simple queue, target, max-limit, burst, queue types, PCQ rate | ✅ LAB-09 |
| | Destinations, limit-at, PCQ queue size | 🟡 LAB-09 part B |
| 8. Tunnels | PPP settings, profile, secrets, active connections, PPPoE client and service name, L2TP VPN, IP Cloud, Back to Home | 🟡 LAB-11 |
| 9. Tools | Resources, clock, NTP, bandwidth test, MAC-server | ✅ LAB-08, LAB-09, LAB-06 |
| | Netwatch, ping and MAC ping, traceroute, Profiler, IP Scan, traffic monitor, Torch, graphs, SNMP and MIB, packet sniffer, logging, history, supout.rif | 🟡 LAB-12 |
| | Health, Speed Test, e-mail | 🟡 LAB-14 / LAB-12 (need hardware or Internet) |

Extras beyond the outline: scripts and scheduler (LAB-08) and break-fix troubleshooting scenarios (LAB-12).

## Topology

**LAB-01 to LAB-05:** one HQ router with a LAN and a WAN uplink to a simulated ISP.

```text
Laptop / WinBox (host-only management)
            |
         CHR-HQ-1
         /      \
   LAN ether2   WAN ether3 (DHCP client)
       |               |
      PC1         CHR-ISP-1
 192.168.10.0/24  192.168.100.0/24
```

Across these labs, HQ gains a static LAN, a DHCP client on the WAN, source NAT (masquerade), a basic stateful firewall, and finally a DHCP server for the LAN.

**LAB-06:** a Branch router joins the same transit network, and both LANs are connected with static routes.

```text
                  CHR-ISP-1
                 192.168.100.1
                       |
                     Switch
                    /      \
             CHR-HQ-1      CHR-BRANCH-1
             WAN .254      WAN .253
               |              |
            HQ LAN         BRANCH LAN
        192.168.10.0/24  192.168.20.0/24
               |              |
              PC1            PC2
```

## Results

| Test | Result |
|---|---|
| PC1 → PC2 (HQ to Branch, LAB-06) | 10/10 ICMP replies in the final test |
| PC2 → PC1 (Branch to HQ, LAB-06) | 10/10 ICMP replies in the final test |
| PC1 DHCP lease from HQ (LAB-05) | `192.168.10.100/24`, gateway and DNS `192.168.10.1` |
| Source NAT on HQ WAN (LAB-03) | PC1 reaches the simulated ISP through masquerade |

## Repository Structure

Each lab folder holds the evidence for that lab: a write-up, screenshots, and RouterOS `.rsc` exports. For example:

```text
LAB-04 Firewall Fundamental/
├── README.md        # Goal, configuration, tests, lessons learned
├── Topology.png     # GNS3 topology
├── *.png            # Screenshots of addressing, routing, firewall, and tests
└── LAB-04.rsc       # RouterOS configuration export
```

Start with LAB-01 to follow the labs in order, or open LAB-06 for the complete two-site setup.

## Scope

- **Simulated ISP:** the ISP router has no real upstream, so NAT and default-route tests prove connectivity to the simulated ISP only, not to the public Internet.
- **Dynamic WAN address:** HQ receives `.254` by DHCP. The Branch static route points to that address, so the ISP reserves it for HQ.
- **Not covered yet:** firewall extras, tunnels and VPN, tools, wireless and hardware management; guides are in the planned labs above. See the coverage table below.
- **Published files:** configurations are shared as `.rsc` exports. Binary `.backup` files and credentials are not included.
- **Credentials:** exports do not contain users or passwords. After importing a configuration into your own CHR, log in as `admin` and set your own password.

This is a simulation-based home lab. It is not a production deployment and does not claim coverage of the full MTCNA syllabus.

## Disclaimer

This is an independent study project. It is not affiliated with or endorsed by MikroTik, and it contains no official MikroTik training material. All topologies, configurations, and screenshots were made by me. MikroTik, RouterOS, and MTCNA are trademarks of MikroTik.

## Final Project

The topics from these labs are combined in the final project, published in its own repository: **[Small Office Multi-Site Network Deployment](https://github.com/DrBham/Small-Office-Multi-Site-Network-Deployment)**.
