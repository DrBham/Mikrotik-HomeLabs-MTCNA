<div align="center">

# MikroTik MTCNA Home Labs

**Hands-on MikroTik RouterOS labs that build a small two-site office network step by step, following the MTCNA course outline (2026)**

![RouterOS](https://img.shields.io/badge/MikroTik-RouterOS%207.21.5-2563eb?style=flat-square)
![GNS3](https://img.shields.io/badge/GNS3-2.2.61-0f766e?style=flat-square)
![Completed](https://img.shields.io/badge/Completed-LAB--01%20to%20LAB--14-16a34a?style=flat-square)

</div>

![Lab network: ISP, HQ with PC1 and PC3, BRANCH with PC2](<LAB-08 RouterOS Management and Backup/Topology.png>)

## 📝 Plain summary

A company network needs routers that hand out addresses, reach the Internet, keep intruders out, connect offices, and share bandwidth fairly. These labs build such a network one topic at a time. Most labs run on one laptop with virtual MikroTik routers; the wireless and device-management labs (LAB-13, LAB-14) and parts of LAB-11 and LAB-12 use a real MikroTik hAP lite router. Each lab explains the idea in plain words, shows every setting with a screenshot, and proves the result with a test.

## ✨ Highlights

- Two offices (HQ and BRANCH) reach each other through static routes: 10 of 10 pings in each direction (LAB-06).
- Office PCs get their address and DNS automatically and resolve test names through the routers (LAB-05, LAB-06).
- A stateful firewall on both routers lets needed traffic in and drops everything else (LAB-04, LAB-06).
- A wiped router was brought back in full from a backup, users included (LAB-08).
- The provider router gives each of two customers at most 128 kbps, within a 512 kbps total, with PCQ: measured 104 and 119 kbps (LAB-09).
- A laptop outside the office reached the router only through an encrypted L2TP/IPsec VPN tunnel: 4 timeouts before, 4/4 replies over the VPN (LAB-11, hAP lite).
- Six faults were broken on purpose one at a time, then found with RouterOS tools and repaired (LAB-12).
- Wi-Fi on the hAP lite was measured from −39 dBm next to the router to −81 dBm two rooms away; client isolation blocked phone-to-phone traffic while both phones still reached the router (LAB-13).

## 📑 Lab index

Every lab page stands on its own: plain summary, topology, theory, rebuild steps, configuration with screenshots, results, troubleshooting, limitations, lessons learned and glossary.

| # | Lab | What it covers | Status | Evidence |
|---|---|---|---|---|
| 01 | [RouterOS Foundation](LAB-01%20RouterOS%20Foundation/) | Interfaces, IPv4 addressing, connected routes, ping | ✅ Done | recorded |
| 02 | [WAN & DHCP Client](LAB-02%20WAN%20%26%20DHCP%20Client/) | Simulated ISP, DHCP client on the WAN, default route, DNS | ✅ Done | recorded |
| 03 | [NAT & Internet Access](LAB-03%20NAT%20%26%20Internet%20Access/) | Source NAT (masquerade), connection tracking | ✅ Done | recorded |
| 04 | [Firewall Fundamental](LAB-04%20Firewall%20Fundamental/) | Stateful filter, input and forward chains, rule order | ✅ Done | recorded |
| 05 | [DHCP Server & LAN Client Management](LAB-05%20DHCP%20Server%20%26%20LAN%20Client%20Management/) | DHCP pool, server, network, leases | ✅ Done | recorded |
| 06 | [Routing Fundamental](LAB-06%20Routing%20Fundamental/) | Static routes between two sites, NAT exemption, DNS, hardening | ✅ Done | recorded |
| 07 | [Bridging and ARP](LAB-07%20Bridging%20and%20ARP/) | Bridge ports, MAC learning, ARP `reply-only`, static ARP | ✅ Done | recorded |
| 08 | [RouterOS Management and Backup](LAB-08%20RouterOS%20Management%20and%20Backup/) | Users and groups, NTP, scheduled backup, restore | ✅ Done | recorded |
| 09 | [QoS and Bandwidth Management](LAB-09%20QoS%20and%20Bandwidth%20Management/) | Simple queues, burst, PCQ, destinations, limit-at | ✅ Done | recorded |
| 10 | [Advanced Firewall and Port Forwarding](LAB-10%20Advanced%20Firewall%20and%20Port%20Forwarding/) | Interface and address lists, logging, src-nat, dst-nat, redirect, FastTrack | ✅ Done | recorded |
| 11 | [PPPoE, VPN and Routing Choices](LAB-11%20PPPoE%20and%20Tunnels/) | PPPoE, L2TP/IPsec VPN, distance, longest prefix, ECMP, IP Cloud and Quick Set VPN on the hAP lite | ✅ Done | recorded |
| 12 | [Network Tools and Troubleshooting](LAB-12%20Network%20Tools%20and%20Troubleshooting/) | Netwatch, Torch, sniffer, SNMP, logging, break-fix scenarios | ✅ Done | recorded |
| 13 | [Wireless with hAP lite](LAB-13%20Wireless%20with%20hAP%20lite/) | Access point and station modes, Wi-Fi security, access list, client isolation | ✅ Done | recorded |
| 14 | [Device Management with hAP lite](LAB-14%20Device%20Management%20with%20hAP%20lite/) | Default config, Quick Set, upgrades, device-mode, Netinstall | ✅ Done | recorded |

**Evidence:** `recorded` means screenshots and RouterOS exports from the actual lab run, stored in each lab folder. `traced` means a written guide whose commands have not been run yet.

## 📋 MTCNA outline coverage

Mapping of the MTCNA course outline (last edited 29 September 2026) to the labs. ✅ Done · ⚪ Not possible in this lab setup.

| Module | Topics | Labs |
|---|---|---|
| 1. Introduction | WinBox, identity, IP services, logins, packages, backup vs export, restore, reset, Safe Mode, CHR licence | ✅ LAB-01, LAB-06, LAB-08 |
| | Default configuration, Quick Set, WebFig, MAC-WinBox, mobile app, SSH, RoMON, CLI principles, IPv6 defaults, RouterOS and RouterBOOT upgrade, device-mode, licence levels, editing an export, Netinstall | ✅ LAB-14 |
| | About MikroTik, SwOS, product groups, sources of information (theory) | ✅ LAB-01 |
| | Command history (theory) | ✅ LAB-14 step 4b (↑ recall, Ctrl+R search) |
| | MAC-Telnet, RoMON across routers | ⚪ needs a second RouterOS device; RoMON is also blocked by device-mode `home` (LAB-14) |
| | Flashfig | ⚪ needs several new devices (theory in LAB-14) |
| | Console cable | ⚪ hAP lite has no console port (theory in LAB-14) |
| 2. Bridging | Bridge, ports, IP on the bridge | ✅ LAB-07 |
| | Bridging a wireless network | ✅ LAB-13 |
| | Station bridge | ⚪ needs two MikroTik wireless devices |
| 3. DHCP | DHCP client and server, leases, pool and ranges, ARP modes and table, DNS | ✅ LAB-02, LAB-05, LAB-06, LAB-07 |
| 4. Routing | Static and default routes, route flags | ✅ LAB-02, LAB-06 |
| | Administrative distance, longest prefix match, ECMP | ✅ LAB-11 |
| | Routing single process (theory) | ✅ LAB-06 |
| 5. Wireless | 802.11 concepts, frequencies, data rates, chains, TX power, RX sensitivity, country rules, packages, AP and station, security, access list, client isolation, WPA2/WPA3, management frames, WPS, scan, registration table | ✅ LAB-13 (TX power and chains: step 6b) |
| 6. Firewall | Connection tracking, filter, input and forward, masquerade | ✅ LAB-03, LAB-04 |
| | Interface lists, address lists, src-nat, dst-nat, redirect, FastTrack, Fast Path, logging | ✅ LAB-10 |
| 7. QoS | Simple queue, target, max-limit, burst, queue types, PCQ rate | ✅ LAB-09 |
| | Destinations, limit-at, PCQ queue size | ✅ LAB-09 |
| 8. Tunnels | PPP settings, profile, secrets, active connections, PPPoE client, service name, profile matching, use cases, L2TP VPN | ✅ LAB-11 |
| | IP Cloud, Quick Set VPN | ✅ LAB-11 part C (hAP lite) |
| | Back to Home principles | ✅ LAB-11 part C (theory) |
| | Back to Home hands-on | ⚪ needs an ARM, ARM64 or TILE device; the hAP lite is SMIPS (checked in LAB-11 part C) |
| 9. Tools | Resources, clock, NTP, bandwidth test, MAC-server | ✅ LAB-06, LAB-08, LAB-09 |
| | Netwatch, ping and MAC ping, traceroute, Profiler, IP Scan, traffic monitor, Torch, graphs, SNMP and MIB, packet sniffer, logging, history, supout.rif, autosupout.rif and viewer (theory), readable configuration | ✅ LAB-12 |
| | Network diagrams | ✅ every lab page has one |
| | Health | ⚪ hAP lite has no sensors; Resources recorded in LAB-14 |
| | E-mail | ✅ LAB-12 step 13 (hAP lite) |
| | Speed Test | ⚪ needs a second RouterOS device; also blocked by device-mode `home` |

Extras beyond the outline: scripts and scheduler (LAB-08) and break-fix troubleshooting scenarios (LAB-12).

## 🗺️ Topology

**LAB-01 to LAB-05:** one HQ router with a LAN and a WAN uplink to a simulated ISP. Across these labs HQ gains a static LAN, a DHCP client on the WAN, source NAT, a stateful firewall and a DHCP server.

```text
 CHR-ISP-1    ether2  192.168.100.1/24
                  |
 CHR-HQ-1     ether3  DHCP client, 192.168.100.254/24
              ether1  management: laptop with WinBox, 192.168.56.0/24
              ether2  192.168.10.1/24
                  |
 PC1          e0      192.168.10.10 static; 192.168.10.100 by DHCP from LAB-05
```

**LAB-06 onward:** a BRANCH router joins the transit network and both LANs are linked by static routes. PC1 is on HQ `ether2` and PC3 on HQ `ether4`; LAB-07 joins both ports in `bridge-lan`, so they share one LAN. The picture at the top of this page shows the same topology in GNS3.

```text
                    CHR-ISP-1
             ether2 192.168.100.1/24
                        |
                     Switch1
           +------------+------------+
           |                         |
ether3 192.168.100.253    ether3 192.168.100.254
     CHR-BRANCH-1                CHR-HQ-1
ether2 192.168.20.1/24      ether2      ether4
           |                   |           |
          PC2                 PC1         PC3

                           LAB-07: ether2 + ether4 = bridge-lan,
                           192.168.10.1/24
```

## 📊 Key results

All results are `recorded` from the lab runs. Click a lab number to open its page with the screenshots.

| Lab | Test | Result |
|:---:|---|---|
| [05](LAB-05%20DHCP%20Server%20%26%20LAN%20Client%20Management/) | PC1 DHCP lease | `192.168.10.100/24`, gateway and DNS `192.168.10.1` |
| [06](LAB-06%20Routing%20Fundamental/) | PC1 → PC2 and PC2 → PC1 across sites | 10/10 replies each way |
| [06](LAB-06%20Routing%20Fundamental/) | PC1 and PC2 resolve `isp.lab` through their routers | Resolved to `192.168.100.1` |
| [07](LAB-07%20Bridging%20and%20ARP/) | PC3 with a self-chosen address | Blocked by ARP `reply-only` until a static entry was added |
| [08](LAB-08%20RouterOS%20Management%20and%20Backup/) | HQ rebuilt from `auto-backup.backup` after a reset | Addresses, 12 firewall rules and users back |
| [09](LAB-09%20QoS%20and%20Bandwidth%20Management/) | Two customers under PCQ (128 kbps each, 512 kbps total) | BRANCH 104 / 103 kbps up / down, HQ 119 kbps down |
| [10](LAB-10%20Advanced%20Firewall%20and%20Port%20Forwarding/) | PC1 put in the `BLOCKED` address list | ISP 5/5 timeouts, own gateway 5/5 replies |
| [11](LAB-11%20PPPoE%20and%20Tunnels/) | Laptop on the WAN side → hAP lite `192.168.88.1` | 4 timeouts before the VPN; 4/4 replies over L2TP/IPsec, average 7 ms |
| [12](LAB-12%20Network%20Tools%20and%20Troubleshooting/) | Six faults injected on HQ, one at a time | 6 of 6 diagnosed and undone |
| [13](LAB-13%20Wireless%20with%20hAP%20lite/) | Wi-Fi signal: next to the router → two rooms away | −39 dBm, Rx 65 Mbps → −81 dBm, Rx 6.5 Mbps |
| [14](LAB-14%20Device%20Management%20with%20hAP%20lite/) | hAP lite RouterOS upgrade, then Netinstall | 7.20.7 → 7.25.2; Netinstall status Done |

## 🧰 Lab environment

| Tool | Role |
|---|---|
| **GNS3 2.2.61** | Topology design and node connections |
| **MikroTik CHR, RouterOS 7.21.5** | Virtual routers (ISP, HQ, BRANCH) |
| **Oracle VirtualBox** | Runs the CHR virtual machines and the host-only management network |
| **WinBox 4** | Graphical RouterOS administration |
| **VPCS** | Simulated client PCs for DHCP and ping tests |
| **MikroTik hAP lite (RB941-2nD)** | Real router, RouterOS 7.20.7 upgraded to 7.25.2 in LAB-14: wireless (LAB-13), device management (LAB-14), IP Cloud and Quick Set VPN (LAB-11 part C), e-mail alerts (LAB-12) |
| **Windows laptop and two phones** | Windows L2TP/IPsec VPN client (LAB-11), Wi-Fi clients for the wireless tests (LAB-13) |

## 🗂️ Repository structure

```text
LAB-04 Firewall Fundamental/
├── README.md        # The lab write-up
├── Topology.png     # GNS3 topology
├── *.png            # Screenshots, named <device> - <what it shows>.png
└── LAB-04.rsc       # RouterOS configuration export
```

Start with LAB-01 to follow the labs in order, or open LAB-06 for the complete two-site setup.

**GNS3 project:** `GNS3/Home Labs/Home Labs.gns3` holds the final topology (CHR-ISP-1, CHR-HQ-1, CHR-BRANCH-1, a switch and PC1 to PC3). It holds no router images: the routers are VirtualBox VMs named `CHR-ISP`, `CHR-HQ` and `CHR-BRANCH`, so create VMs with those names from the free CHR image before opening it, then import each lab's `.rsc` export.

## ⚠️ Limitations

- **Simulated ISP:** in the GNS3 labs the ISP router has no real upstream, so Internet tests reach the simulated ISP only. The hAP lite labs use a real home Internet link.
- **CHR free licence:** about 1 Mbps per interface, which caps the bandwidth tests in LAB-09.
- **Published files:** configurations are shared as `.rsc` exports. Binary `.backup` files and credentials are not included; after importing an export into your own CHR, log in as `admin` and set your own password.
- **One physical router:** with a single hAP lite, topics that need a second RouterOS device (MAC-Telnet and RoMON across routers, Speed Test, station bridge) are covered as theory only; see the coverage table.
- **Hidden details:** e-mail addresses, the DDNS name, public IP addresses and serial numbers are hidden in screenshots or replaced with placeholders in exports.
- This is a home lab, mostly simulated with one real router, not a production deployment.

## 📖 Glossary

| Term | Meaning |
|---|---|
| **MikroTik / RouterOS** | A maker of network devices / the operating system on them. |
| **MTCNA** | MikroTik Certified Network Associate, MikroTik's entry-level course and certificate. |
| **CHR** | Cloud Hosted Router: RouterOS running as a virtual machine. |
| **GNS3** | Software that simulates a network of routers and PCs on one computer. |
| **VPCS** | A very small simulated PC used for tests in GNS3. |
| **WinBox** | MikroTik's graphical tool for configuring a router. |
| **hAP lite** | A small physical MikroTik router with Wi-Fi. |
| **LAN / WAN** | An office network / the link towards the provider. |
| **ISP** | Internet Service Provider; here a virtual router playing that role. |
| **HQ / BRANCH** | The head office router and the branch office router. |

## 📄 Disclaimer

This is an independent study project. It is not affiliated with or endorsed by MikroTik, and it contains no official MikroTik training material. All topologies, configurations, and screenshots were made by me. MikroTik, RouterOS, and MTCNA are trademarks of MikroTik.

## 🔗 Final project

The topics from these labs are combined in the final project, published in its own repository: **[Small Office Multi-Site Network Deployment](https://github.com/DrBham/Small-Office-Multi-Site-Network-Deployment)**.
