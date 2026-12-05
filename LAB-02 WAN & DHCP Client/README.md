# LAB-02 — WAN & DHCP Client

**A simulated Internet provider hands the office router its WAN address, gateway and DNS server automatically.**

**Status:** Completed · **Tested on:** GNS3 2.2.61, MikroTik CHR RouterOS 7.21.5 (long-term), VPCS, WinBox · **Evidence:** recorded (2026-08-21)
**Skills:** simulated ISP, DHCP server, DHCP client on WAN, dynamic default route, DNS basics

![LAB-02 GNS3 topology: CHR-ISP-1, CHR-HQ-1 and PC1](<Topology.png>)

## 📝 Plain summary

An office router has two sides: the office network (LAN) and the link to the Internet provider (WAN). Providers usually hand out the WAN address automatically. This lab adds a second router that plays the provider and lets the office router receive its Internet address, gateway and DNS server automatically.

| Step | What was done | Result |
|---|---|---|
| 1 | Built a router that plays the Internet provider (ISP) | `192.168.100.1` with a DHCP server |
| 2 | Turned on automatic addressing on the HQ WAN port | HQ received `192.168.100.254/24` |
| 3 | Checked what came with the address | Default gateway and DNS server `192.168.100.1` |
| 4 | Tested the WAN | HQ reached the ISP, a simulated outside host and a test name |
| 5 | Checked the office network | PC1 still reaches the router |

## 🗺️ Topology

LAB-02 adds a second router, **CHR-ISP-1**, that plays the role of an Internet provider. The ISP runs a DHCP server; the HQ router gets its WAN address, default gateway, and DNS server from it with a DHCP client. The LAN from LAB-01 keeps working.

> [!NOTE]
> The ISP has no real upstream. Tests here prove reachability inside the lab, not public Internet access.

### Addressing

| Device | Interface | Address | Role |
|---|---|---|---|
| CHR-ISP-1 | `ether1` | `192.168.56.109/24` | Management |
| CHR-ISP-1 | `ether2` | `192.168.100.1/24` | ISP side of the WAN, DHCP server |
| CHR-HQ-1 | `ether1` | `192.168.56.108/24` | Management |
| CHR-HQ-1 | `ether2` | `192.168.10.1/24` | LAN gateway |
| CHR-HQ-1 | `ether3` | `192.168.100.254/24` (DHCP lease) | WAN |
| PC1 | Ethernet | `192.168.10.10/24`, gateway `192.168.10.1` | LAN client |

`192.168.100.254` is the lease HQ received in this lab. A DHCP address can change; LAB-06 shows why that matters.

## 📚 Theory

### LAN and WAN

The **LAN** (Local Area Network) is the office network behind the router. The **WAN** (Wide Area Network) is the link towards the provider and the Internet. HQ uses `ether2` for the LAN and `ether3` for the WAN.

### DHCP server and client

**DHCP** (Dynamic Host Configuration Protocol) hands out network settings automatically. A **DHCP server** owns a **pool** of addresses; a **DHCP client** asks for one and receives:

- an IP address with its prefix,
- a **default gateway**,
- one or more **DNS servers**,
- a **lease time**: how long it may keep the address before renewing.

A client whose request succeeded shows the status `bound`.

### Default route

The **default route** `0.0.0.0/0` matches every destination that has no more specific route. The DHCP client adds it automatically (flag `d`), pointing to the gateway `192.168.100.1`. A default route only names the next hop; it does not prove that the far end can reach anything beyond.

### DNS

**DNS** (Domain Name System) turns names such as `lab02.test` into IP addresses. The router asks the DNS server it received from DHCP. A failing name lookup and a failing ping by IP are different problems, so ping by IP first.

### Simulated ISP

The ISP router has no real upstream. `8.8.8.1` and `lab02.test` existed only on it for testing, so these tests prove the path inside the lab, not public Internet access.

## 🚀 Rebuild and verify

> Steps and expected results are `traced` from the recorded lab run below; they were not re-run while writing this page.

**You need:** the LAB-01 setup and a second CHR named **CHR-ISP-1**, with its `ether1` on the VirtualBox host-only network.

1. Cable ISP `ether2` to HQ `ether3` in GNS3 and check both with `/interface print`.
   ✅ ISP `ether2` and HQ `ether3` show flag `R`.
2. On the ISP, run the commands of **Configuration** step 2.
   ✅ `/ip dhcp-server print` lists `ISP-DHCP` on `ether2`.
3. On HQ, run `/ip dhcp-client add interface=ether3`.
   ✅ `/ip dhcp-client print` shows `bound` with an address in `192.168.100.0/24`.
4. On HQ, run `/ping 192.168.100.1 count=3`.
   ✅ `sent=3 received=3 packet-loss=0%`.

**Reset:** `/ip dhcp-client remove [find interface=ether3]` on HQ.

## 🔧 Configuration

### 1. Interfaces

Both routers list five Ethernet ports. Only the running ones (`R`) are cabled in GNS3: `ether1` and `ether2` on the ISP, `ether1` to `ether3` on HQ.

On each router:

```routeros
/interface print
```

| ISP interfaces | HQ interfaces |
|---|---|
| ![ISP interface list](<Interface ISP.png>) | ![HQ interface list](<Interface HQ.png>) |

### 2. ISP: addresses and DHCP server

The ISP holds `192.168.100.1/24` on `ether2` and runs `ISP-DHCP` there with the pool `ISP-POOL` (`.10`–`.254`) and a 30-minute lease. The DHCP network hands out `192.168.100.1` as both gateway and DNS server.

On CHR-ISP-1:

```routeros
/ip address add address=192.168.100.1/24 interface=ether2
/ip pool add name=ISP-POOL ranges=192.168.100.10-192.168.100.254
/ip dhcp-server add name=ISP-DHCP interface=ether2 address-pool=ISP-POOL lease-time=30m
/ip dhcp-server network add address=192.168.100.0/24 gateway=192.168.100.1 dns-server=192.168.100.1
/ip dns set allow-remote-requests=yes
/system identity set name=ISP

# Check
/ip address print
/ip dhcp-server print
/ip dhcp-server network print
```

| ISP addresses | ISP DHCP server | ISP DHCP network |
|---|---|---|
| ![ISP IP addresses](<IP Address ISP.png>) | ![ISP DHCP server ISP-DHCP on ether2](<DHCP-Server ISP.png>) | ![ISP DHCP network with gateway and DNS 192.168.100.1](<DHCP-Server Network ISP.png>) |

### 3. HQ: DHCP client on the WAN

A DHCP client on `ether3` receives `192.168.100.254/24`. With the defaults `add-default-route=yes` and `use-peer-dns=yes`, it also installs a default route to `192.168.100.1` (flag `DAd`) and uses the ISP as DNS server.

On CHR-HQ-1:

```routeros
/ip dhcp-client add interface=ether3

# Check
/ip dhcp-client print detail
/ip address print
/ip route print
/ip dns print
```

| HQ DHCP client | HQ addresses |
|---|---|
| ![HQ DHCP client bound with 192.168.100.254/24](<DHCP-Client Detail HQ.png>) | ![HQ IP addresses with dynamic WAN address](<IP Address HQ.png>) |
| **HQ routing table** | **HQ DNS settings** |
| ![HQ routing table with dynamic default route](<Routing Table HQ.png>) | ![HQ DNS with dynamic server 192.168.100.1](<DNS HQ.png>) |

| Route on HQ | Source | Purpose |
|---|---|---|
| `192.168.10.0/24` via `ether2` | Connected | LAN |
| `192.168.100.0/24` via `ether3` | Connected (from the DHCP address) | WAN segment |
| `0.0.0.0/0` via `192.168.100.1` | DHCP client | Everything else |

### 4. Backup and export

```routeros
# HQ
/export file=LAB-02
/system backup save name=LAB-02
# ISP
/export file=LAB-02-ISP
/system backup save name=LAB-02-ISP
```

| HQ | ISP |
|---|---|
| ![HQ export and backup](<HQ Backup & Export.png>) | ![ISP export and backup](<ISP Backup & Export.png>) |

## 📊 Results

All results are `recorded`: screenshots, exports and lab notes from the lab run on 2026-08-21. Rows marked *lab notes* were written down during the run; they have no screenshot. Screenshots show the router's identity at the time, `MTCNA-SOHO-R1`; it is the GNS3 node `CHR-HQ-1`, renamed `HQ` from LAB-04 on.

| Test | Result |
|---|---|
| HQ DHCP client on `ether3` | `bound`, `192.168.100.254/24`, gateway and DNS `192.168.100.1` |
| HQ → ISP gateway `192.168.100.1` | 6/6 replies, 0% loss |
| HQ → simulated external host `8.8.8.1` | 4/4 replies |
| HQ resolves test record `lab02.test` → `8.8.8.1` | Resolved, 7/7 replies |
| HQ resolves `google.com` | `resolve failed` (expected: no real upstream; *lab notes*) |
| PC1 → LAN gateway `192.168.10.1` | Replies received |

`8.8.8.1` and `lab02.test` existed only on the simulated ISP during testing; they are not in the final exports.

On CHR-HQ-1 and PC1:

```routeros
/ping 192.168.100.1
/ping 8.8.8.1
/ping lab02.test
```

```text
PC1> ping 192.168.10.1
```

| HQ → ISP gateway | HQ → simulated external host |
|---|---|
| ![HQ ping to 192.168.100.1](<HQ Ping To Gateway WAN.png>) | ![HQ ping to simulated external 8.8.8.1](<HQ Ping Simulated External.png>) |
| **DNS test** | **PC1 → LAN gateway** |
| ![DNS resolution of lab02.test](<DNS Verification.png>) | ![PC1 ping to 192.168.10.1](<PC1 Ping Gateway.png>) |

## 🛠️ Troubleshooting

**Wrong interface.** GNS3 adapter numbers did not match RouterOS interface names, so the first DHCP client attempt sat on the wrong port. The solution was to map each cable with the interface and address lists first, then put the DHCP client on `ether3`.

Check order used: interface → IP → DHCP lease → route → ping by IP → DNS.

## ⚠️ Limitations

- The ISP has no real upstream: `8.8.8.1` and `lab02.test` existed only on the ISP during testing and are not in the exports.
- HQ's WAN address `192.168.100.254` is a DHCP lease and can change; LAB-06 reserves it.

## 💡 Lessons learned

- A DHCP lease gives the router an address, gateway, and DNS in one step.
- A default route only names the next hop; it does not prove the far end is reachable.
- DNS failure and IP failure are different problems. Ping by IP first.

## 📖 Glossary

| Term | Meaning |
|---|---|
| **Router** | A device that connects networks and forwards traffic between them. |
| **ISP** | Internet Service Provider; here a CHR router playing that role. |
| **CHR** | Cloud Hosted Router: MikroTik RouterOS running as a virtual machine. |
| **GNS3** | Software that simulates a network of routers and PCs on one computer. |
| **WinBox / CLI** | MikroTik's graphical tool / configuring by typing commands. |
| **Interface, `etherX`** | A network port on the router. |
| **IP address, `/24`** | A device's address; `/24` means the first three numbers name the network. |
| **Gateway** | The router a device sends traffic to when the destination is in another network. |
| **Route, connected route** | An entry telling the router where a network is; connected routes appear by themselves for directly attached networks. |
| **Ping** | A test message that asks another device to answer. |
| **Management network** | The separate network (`192.168.56.0/24`) used only to log in to the routers. |
| **Export / backup** | A readable text copy / a binary copy of the configuration. |

## 🗂️ Files

| File | Content |
|---|---|
| [LAB-02.rsc](LAB-02.rsc) | CHR-HQ-1 export |
| [LAB-02-ISP.rsc](LAB-02-ISP.rsc) | CHR-ISP-1 export |
| `*.png` | Topology, interfaces, addressing, DHCP, routing, DNS, and test screenshots |

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-01](../LAB-01%20RouterOS%20Foundation/) · Next: [LAB-03 — NAT & Internet Access](../LAB-03%20NAT%20%26%20Internet%20Access/)
