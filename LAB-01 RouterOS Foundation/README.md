# LAB-01 — RouterOS Foundation

**One MikroTik router and one PC on a small office network: name the router, give it an address, and prove both sides can reach each other.**

**Status:** Completed · **Tested on:** GNS3 2.2.61, MikroTik CHR RouterOS 7.21.5 (long-term), VPCS, WinBox 4 · **Evidence:** recorded (2026-08-21)
**Skills:** interface roles, IPv4 addressing, subnetting, connected routes, ICMP testing, backup vs export

![LAB-01 GNS3 topology: CHR-HQ-1 linked to PC1](<Topology.png>)

## 📝 Plain summary

A router connects networks. Before it can do anything useful, it needs a name, an address on each network, and a way to check that devices can reach it. This lab sets up one MikroTik router and one computer (PC1) on a small office network and proves that they can talk to each other. There is no Internet link, DHCP, NAT or firewall yet; later labs add them one by one.

| Step | What was done | Result |
|---|---|---|
| 1 | Gave the router a name | `MTCNA-SOHO-R1` |
| 2 | Gave the router an address on the office network | `192.168.10.1/24` on `ether2` |
| 3 | Checked how the router knows that network | A connected route appeared by itself |
| 4 | Gave PC1 an address and tested both ways | PC1 → router and router → PC1 both answered |
| 5 | Saved the configuration | Text export and binary backup |

## 🗺️ Topology

| Device | Interface | Address | Role |
|---|---|---|---|
| CHR (`MTCNA-SOHO-R1`) | `ether1` | `192.168.56.108/24` (DHCP from VirtualBox) | Management |
| CHR (`MTCNA-SOHO-R1`) | `ether2` | `192.168.10.1/24` | LAN gateway |
| PC1 (VPCS) | Ethernet | `192.168.10.10/24`, gateway `192.168.10.1` | LAN client |

> [!NOTE]
> GNS3 labels the router port "Ether 1", but RouterOS names the same link `ether2`. GNS3 adapter numbers do not always match RouterOS interface names, so RouterOS is the source of truth.

## 📚 Theory

### MikroTik, RouterOS and CHR

**MikroTik** makes network devices. **RouterOS** is the operating system that runs on them. **CHR** (Cloud Hosted Router) is RouterOS packaged as a virtual machine, which is how all routers in the GNS3 labs run.

### About MikroTik: products, SwOS and where to learn more

MikroTik's products fall into a few groups: home and office routers (such as the hAP lite used in LAB-13 and LAB-14), switches, wireless devices for access points and outdoor links, LTE/5G routers, and large routers for providers. RouterOS runs on almost all of them, and on PCs or virtual machines as CHR.

**SwitchOS (SwOS)** is a smaller operating system made only for managing some MikroTik switches (for example CSS and CRS3xx models). It is configured only through a web browser; it has no command line.

Where to learn more: the official manual (`manual.mikrotik.com`; older pages stay on `help.mikrotik.com`), the user forum (`forum.mikrotik.com`), and MikroTik distributors and certified consultants for local support.

### Interfaces

An **interface** is a network connection on the router. Ethernet ports are named `ether1`, `ether2` and so on. In these labs `ether1` is kept for **management** (the laptop logs in through it) and `ether2` connects the **LAN** (the office network).

### IPv4 addresses and subnets

An **IPv4 address** such as `192.168.10.1` identifies a device in a network. The **prefix** `/24` says how much of the address names the network: the first 24 bits (`192.168.10`) are the network, the last 8 bits are the host.

| Item | Value for `192.168.10.0/24` |
|---|---|
| Network address | `192.168.10.0` |
| Subnet mask | `255.255.255.0` |
| Usable hosts | `192.168.10.1` – `192.168.10.254` (254 addresses) |
| Broadcast address | `192.168.10.255` |

Devices with addresses in the same subnet can talk directly. The router address `.1` is a convention, not a rule.

### Connected routes

A **route** tells the router where a network is. As soon as an address is active on an interface, RouterOS adds a **connected route** for that subnet (flags `DAc`: dynamic, active, connected). No manual route is needed to reach devices in a directly connected network.

### Gateway

A **gateway** is the router address a device uses to reach other networks. PC1 stores `192.168.10.1` as its gateway, but it is not needed to reach the router itself, because the router is in the same subnet.

### Ping and ICMP

**Ping** sends an **ICMP Echo Request** and waits for an **Echo Reply**. A reply proves that the path to that address works. It does not prove that other services, such as DHCP, DNS or Internet access, work.

### How PC1 reaches the router without a route

PC1 first checks that `192.168.10.1` is in its own subnet, then finds the router's hardware address with ARP, then sends the ping straight to it:

```mermaid
sequenceDiagram
    participant PC1 as PC1 192.168.10.10
    participant R as Router ether2 192.168.10.1
    Note over PC1: 192.168.10.1 is in my /24, send directly
    PC1->>R: ARP request: who has 192.168.10.1? (broadcast)
    R-->>PC1: ARP reply: 192.168.10.1 is at my MAC
    PC1->>R: ICMP Echo Request
    Note over R: Connected route 192.168.10.0/24 via ether2
    R-->>PC1: ICMP Echo Reply
```

The default gateway is used only when the destination is outside the local subnet.

## 🚀 Rebuild and verify

> Steps and expected results are `traced` from the recorded lab run below; they were not re-run while writing this page.

**You need:** GNS3 with VPCS, a MikroTik CHR virtual machine (RouterOS 7) whose `ether1` sits on a VirtualBox host-only network, and WinBox on the host.

1. In GNS3, add the CHR and a VPCS node named **PC1**, and cable PC1 to the CHR port that RouterOS shows as `ether2` (check with `/interface print`).
   ✅ `/interface print` shows `ether2` with flag `R` (running).
2. Log in with WinBox on the CHR's `ether1` address and open **New Terminal**.
   ✅ The prompt shows `[admin@MikroTik] >`.
3. Run the commands from **Configuration** steps 1 and 2 below.
   ✅ `/ip address print` lists `192.168.10.1/24` on `ether2`.
4. On PC1, run `ip 192.168.10.10/24 192.168.10.1`, then `ping 192.168.10.1`.
   ✅ Each line reads `84 bytes from 192.168.10.1 icmp_seq=… ttl=64`.

**Reset:** `/ip address remove [find comment=LAN]` and `/system identity set name=MikroTik` return the router to its starting state.

## 🔧 Configuration

### 1. Router identity

The router is named `MTCNA-SOHO-R1`, so it is easy to recognise once more routers join the topology.

```routeros
/system identity set name=MTCNA-SOHO-R1
/system identity print
```

![System identity set to MTCNA-SOHO-R1](<System Identity.png>)

### 2. LAN address

`192.168.10.1/24` is set on `ether2` with the comment `LAN`. The management address on `ether1` comes from the VirtualBox host-only DHCP server (flag `D`).

```routeros
/ip address add address=192.168.10.1/24 interface=ether2 comment=LAN
/ip address print
```

![IP address list with 192.168.10.1/24 on ether2](<IP Address.png>)

### 3. Connected routes

RouterOS added the connected routes by itself; no static route was created.

```routeros
/ip route print
```

```text
DAc 192.168.10.0/24  ether2  main  0
DAc 192.168.56.0/24  ether1  main  0
```

![Routing table with connected routes for the LAN and management subnets](<IP Route.png>)

### 4. PC1 address and test

```text
PC1> ip 192.168.10.10/24 192.168.10.1
PC1> ping 192.168.10.1
```

![VPCS ping from PC1 to 192.168.10.1](<Ping From PC1.png>)

The reverse test from the router:

```routeros
/ping 192.168.10.10 count=3
```

```text
sent=3 received=3 packet-loss=0%
```

### 5. Backup and export

```routeros
/export file=LAB-01
/system backup save name=LAB-01
```

![Terminal output of export and system backup](<Backup & Export.png>)

| Format | Use |
|---|---|
| `.rsc` export | Readable text; safe to publish after review |
| `.backup` | Binary restore on the same device; can hold credentials, kept private |

## 📊 Results

All results are `recorded`: screenshots, exports and lab notes from the lab run on 2026-08-21. Rows marked *lab notes* were written down during the run; they have no screenshot.

| Test | Result |
|---|---|
| PC1 → router `192.168.10.1` | Every captured ping answered, `ttl=64` |
| Router → PC1 `192.168.10.10` | 3/3 replies, 0% loss (*lab notes*) |
| Connected route | `192.168.10.0/24` via `ether2`, flag `DAc` |

## 🛠️ Troubleshooting

No problems came up in this lab. If the ping fails when the lab is rebuilt, check in this order:

| Check | How |
|---|---|
| Link | `/interface print`: is `ether2` running (`R`)? Is the GNS3 cable on the right port? |
| Router address | `/ip address print`: `192.168.10.1/24` on `ether2` |
| PC address | `show ip` on PC1: `192.168.10.10/24`, same subnet as the router |
| ARP | `/ip arp print`: does the router know PC1's MAC address? |
| Route | `/ip route print`: connected route `192.168.10.0/24` via `ether2` |

## ⚠️ Limitations

- PC1 can reach only the router: there is no WAN link, DHCP, NAT or firewall yet (added in LAB-02 to LAB-05).
- The router → PC1 result comes from the lab notes; only the PC1 → router ping was captured as a screenshot.

## 💡 Lessons learned

- Management (`ether1`) and LAN (`ether2`) are separate subnets with separate jobs.
- RouterOS adds a connected route as soon as an address is active on an interface.
- A successful ping proves ICMP reachability for that path only, not DHCP, DNS, or Internet access.
- Use RouterOS, not the GNS3 drawing, as the source of truth for interface names.

## 📖 Glossary

| Term | Meaning |
|---|---|
| **SwOS (SwitchOS)** | A small web-only operating system for some MikroTik switches. |
| **Router** | A device that connects networks and forwards traffic between them. |
| **GNS3** | Software that simulates a network of routers and PCs on one computer. |
| **VPCS** | A very small simulated PC in GNS3, used for `ip`, `show ip` and `ping`. |
| **WinBox** | MikroTik's graphical tool for configuring a router. |
| **CLI** | Command-line interface: configuring the router by typing commands. |
| **Identity** | The router's name, shown in WinBox and in the command prompt. |
| **VirtualBox host-only network** | A private network between the laptop and its virtual machines, used here for management. |
| **ARP** | How a device finds the hardware (MAC) address that belongs to an IP address. |
| **MAC address** | The hardware address of a network card. |
| **Broadcast** | A message sent to every device in the network at once. |
| **Export (`.rsc`) / backup (`.backup`)** | Export is a readable text copy of the configuration; backup is a binary copy for restoring the same router. |

## 🗂️ Files

| File | Content |
|---|---|
| [LAB-01.rsc](LAB-01.rsc) | Router export (RouterOS 7.21.5) |
| `*.png` | Topology and verification screenshots |

## ⬅️ Back to index

[All labs](../README.md) · Next: [LAB-02 — WAN & DHCP Client](../LAB-02%20WAN%20%26%20DHCP%20Client/)
