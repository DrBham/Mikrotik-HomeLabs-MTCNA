# LAB-05 — DHCP Server & LAN Client Management

**The office router hands out addresses, gateway and DNS server to every PC automatically.**

**Status:** Completed · **Tested on:** GNS3 2.2.61, MikroTik CHR RouterOS 7.21.5 (long-term), VPCS, WinBox · **Evidence:** recorded (2026-08-28)
**Skills:** DHCP pool, server, and network; DORA; lease inspection; DHCP troubleshooting

![LAB-05 GNS3 topology: CHR-ISP-1, CHR-HQ-1 and PC1](<Topology.png>)

## 📝 Plain summary

Typing an address into every office computer by hand is slow and error-prone. This lab makes the office router hand out addresses automatically: each computer that joins the network receives an address, the router as gateway and a DNS server, without any manual setup.

| Step | What was done | Result |
|---|---|---|
| 1 | Defined which addresses may be handed out | Pool `192.168.10.10` – `192.168.10.100` |
| 2 | Turned on the DHCP server for the office network | `DHCP-LAN` on `ether2`, 30-minute lease |
| 3 | Set the options sent with each address | Gateway and DNS `192.168.10.1` |
| 4 | Let PC1 ask for an address | PC1 received `192.168.10.100` |
| 5 | Fixed two typing mistakes found on the way | Wrong pool range and wrong gateway corrected |

## 🗺️ Topology

PC1 used a static address in LAB-01 to LAB-04. LAB-05 turns the HQ router into a **DHCP server** for the LAN, so PC1 gets its address, gateway, and DNS server automatically. The firewall and NAT from LAB-04 stay in place.

### Addressing

| Device | Interface | Address | Role |
|---|---|---|---|
| CHR-ISP-1 | `ether2` | `192.168.100.1/24` | ISP side of the WAN |
| CHR-HQ-1 | `ether1` | `192.168.56.108/24` | Management |
| CHR-HQ-1 | `ether2` | `192.168.10.1/24` | LAN gateway, DHCP server |
| CHR-HQ-1 | `ether3` | `192.168.100.254/24` (DHCP lease) | WAN |
| PC1 | Ethernet | DHCP lease `192.168.10.100/24` | LAN client |

## 📚 Theory

### DHCP server

A **DHCP server** gives devices their network settings automatically. In RouterOS it has three parts that must all be right:

| Part | Holds |
|---|---|
| **IP pool** | The range of addresses that may be handed out |
| **DHCP server** | Which interface it answers on and how long a lease lasts |
| **DHCP network** | The options sent with each address: subnet, gateway, DNS |

### Lease

A **lease** is an address loaned to one device for a set time (30 minutes here). The device renews it before it runs out. The lease table shows the address, the device's MAC address, its host name and the status `bound`.

### How a device gets its address (DORA)

```text
PC1                          DHCP-LAN (HQ)
 | --- DISCOVER (broadcast) -->  |
 | <-- OFFER 192.168.10.100 ---  |
 | --- REQUEST 192.168.10.100 -> |
 | <-- ACK (lease 30m) --------  |
```

1. **Discover**: the PC has no address yet, so it shouts to the whole network.
2. **Offer**: the server proposes a free address from the pool.
3. **Request**: the PC asks for that address.
4. **Acknowledge**: the server confirms and records the lease.

The sequence is protocol theory here; no packet capture was taken. The result is visible in the lease table.

### Gateway and DNS from DHCP

The **gateway** option tells the PC where to send traffic for other networks. The **DNS** option tells it where to ask for names. Handing out a DNS address does not make the router a working resolver (see the known issue below).

## 🚀 Rebuild and verify

> Steps and expected results are `traced` from the recorded lab run below; they were not re-run while writing this page.

**You need:** the LAB-04 setup; PC1 set back to DHCP.

1. On HQ, run the three commands of **Configuration**.
   ✅ `/ip dhcp-server print` lists `DHCP-LAN` on `ether2`.
2. On PC1, run `ip dhcp`.
   ✅ `DORA IP 192.168.10.x/24 GW 192.168.10.1`, with `x` between 10 and 100.
3. On HQ, run `/ip dhcp-server lease print`.
   ✅ A `bound` lease with PC1's MAC address.

**Reset:** `/ip dhcp-server remove [find name=DHCP-LAN]`, `/ip dhcp-server network remove [find address="192.168.10.0/24"]`, `/ip pool remove [find name=LAN-POOL]`.

## 🔧 Configuration

A RouterOS DHCP server has three parts. A typo in any one of them breaks the lease.

| Part | Value | Job |
|---|---|---|
| Pool | `LAN-POOL`, `.10`–`.100` (91 addresses) | Addresses the server may hand out |
| Server | `DHCP-LAN` on `ether2`, lease `30m` | Answers requests on the LAN |
| Network | `192.168.10.0/24`, gateway and DNS `192.168.10.1` | Options sent with each lease |

```routeros
/ip pool add name=LAN-POOL ranges=192.168.10.10-192.168.10.100
/ip dhcp-server add name=DHCP-LAN interface=ether2 address-pool=LAN-POOL lease-time=30m
/ip dhcp-server network add address=192.168.10.0/24 gateway=192.168.10.1 dns-server=192.168.10.1

# Check
/ip pool print
/ip dhcp-server print
/ip dhcp-server network print
```

| IP pool | DHCP server | DHCP network |
|---|---|---|
| ![LAN-POOL range 192.168.10.10-100](<IP Pool.png>) | ![DHCP-LAN server on ether2](<DHCP Server.png>) | ![DHCP network with gateway and DNS](<DHCP Server Network.png>) |

The WAN side is unchanged: HQ still gets its default route from the ISP.

```routeros
/ip route print
```

![HQ routing table with DHCP default route](<IP Route.png>)

### Backup and export

```routeros
/system backup save name=LAB-05
/export file=LAB-05
```

![HQ backup and export](<HQ Backup & Export.png>)

## 📊 Results

All results are `recorded`: screenshots, exports and lab notes from the lab run on 2026-08-28. Rows marked *lab notes* were written down during the run; they have no screenshot.

| Test | Result |
|---|---|
| PC1 `show ip` | `192.168.10.100/24`, gateway and DNS `192.168.10.1`, DHCP server `192.168.10.1` |
| HQ lease table | `192.168.10.100`, MAC `00:50:79:66:68:00`, host name `PC11` (as sent by VPCS), server `DHCP-LAN`, `bound` |
| PC1 → LAN gateway `192.168.10.1` | 5/5 replies |
| PC1 → ISP `192.168.100.1` | 5/5 replies; NAT counter rose (*lab notes*) |
| PC1 → `8.8.8.8` | No reply (expected: the ISP has no upstream; *lab notes*) |

```text
PC1> ip dhcp
PC1> show ip
```

```routeros
/ip dhcp-server lease print
```

| PC1 lease | HQ lease table |
|---|---|
| ![VPCS showing DHCP address 192.168.10.100](<PC1 DHCP IP.png>) | ![HQ DHCP lease for PC1 in bound state](<DHCP Server Lease.png>) |

```text
PC1> ping 192.168.10.1
PC1> ping 192.168.100.1
```

![PC1 pings to the gateway and the ISP](<PC1 Ping.png>)

## 🛠️ Troubleshooting

| Problem | Evidence | Solution |
|---|---|---|
| Wrong pool range | Pool typed as `102.168.10.10-102.168.10.100` | Corrected to `192.168.10.10-192.168.10.100`. A command that runs is not a command that is right. |
| Wrong gateway option | DHCP network gateway `192.168.0.101` | Corrected to `192.168.10.1`, inside PC1's subnet |
| PC1 got no lease | A temporary firewall rule was tried | Removed again: it was not the final answer. Rule counters alone do not prove a root cause. |
| HQ WAN `searching...` | ISP `ether2` briefly not `RUNNING`; dynamic default route gone | Lease returned once the link was up. No default route means no WAN path. |

Check order used: link → interface → IP → ARP → route → firewall → NAT → connection tracking → upstream.

## ⚠️ Limitations

- DORA is shown as theory; no packet capture was taken.
- DHCP hands out DNS `192.168.10.1`, but HQ did not answer DNS queries from the LAN yet. This was resolved in [LAB-06, DNS for LAN clients](../LAB-06%20Routing%20Fundamental/#4-dns-for-lan-clients).

## 💡 Lessons learned

- Pool, server, and network are separate objects; a typo in any one breaks the lease.
- A lease is a time-limited loan of an address, not the time a client is online.
- Handing out a DNS address does not make the router a working resolver.

## 📖 Glossary

| Term | Meaning |
|---|---|
| **Router** | A device that connects networks and forwards traffic between them. |
| **LAN / WAN** | The office network / the link towards the provider. |
| **IP address, `/24`** | A device's address; `/24` means the first three numbers name the network. |
| **MAC address** | The hardware address of a network card. |
| **Broadcast** | A message sent to every device in the network at once. |
| **Interface, `etherX`** | A network port on the router. |
| **Route, default route** | Where the router sends traffic; the default route is used when nothing more specific matches. |
| **NAT** | Changing the sender address on the way out (from LAB-03). |
| **Firewall rule** | An allow or drop decision for matching traffic (from LAB-04). |
| **VPCS** | A very small simulated PC in GNS3; `ip dhcp` asks for a lease, `show ip` shows it. |
| **Ping** | A test message that asks another device to answer. |
| **Export / backup** | A readable text copy / a binary copy of the configuration. |

## 🗂️ Files

| File | Content |
|---|---|
| [LAB-05.rsc](LAB-05.rsc) | CHR-HQ-1 export |
| `*.png` | Topology, DHCP, routing, test, and backup screenshots |

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-04](../LAB-04%20Firewall%20Fundamental/) · Next: [LAB-06 — Routing Fundamental](../LAB-06%20Routing%20Fundamental/)
