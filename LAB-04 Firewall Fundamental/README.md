# LAB-04 — Firewall Fundamental

**A stateful firewall that lets replies and needed traffic through and drops everything else.**

**Status:** Completed · **Tested on:** GNS3 2.2.61, MikroTik CHR RouterOS 7.21.5 (long-term), VPCS, WinBox · **Evidence:** recorded (2026-08-23)
**Skills:** stateful filtering, `input`/`forward`/`output` chains, connection states, rule order

![LAB-04 GNS3 topology: CHR-ISP-1, CHR-HQ-1 and PC1](<Topology.png>)

## 📝 Plain summary

A router without a firewall lets anyone try to log in to it and lets any traffic pass through it. This lab adds a basic firewall to the office router: it lets replies through, lets the office reach the provider, lets the administrator manage the router, and blocks everything else.

| Step | What was done | Result |
|---|---|---|
| 1 | Dropped broken packets | Rules 0 and 1 |
| 2 | Let replies to existing connections through | Rules 2 and 3 |
| 3 | Allowed only the needed new traffic | Office → provider, management, ping from the office |
| 4 | Dropped every other new connection | Rules 5 and 8 |
| 5 | Tested that the network still works | Office, provider, management and NAT all still work |

## 🗺️ Topology

Until LAB-03 the HQ router accepted everything. LAB-04 adds a basic **stateful firewall**: replies to existing connections pass, the LAN may start connections toward the WAN, the management network may reach the router, and every other new connection is dropped. LAN, WAN, management, and NAT from the earlier labs keep working.

### Addressing

| Device | Interface | Address | Role |
|---|---|---|---|
| CHR-ISP-1 | `ether2` | `192.168.100.1/24` | ISP side of the WAN |
| CHR-HQ-1 | `ether1` | `192.168.56.108/24` | Management |
| CHR-HQ-1 | `ether2` | `192.168.10.1/24` | LAN gateway |
| CHR-HQ-1 | `ether3` | `192.168.100.254/24` (DHCP lease) | WAN |
| PC1 | Ethernet | `192.168.10.10/24`, gateway `192.168.10.1` | LAN client |

```routeros
/ip address print
/ip route print
```

| HQ addresses | HQ routes |
|---|---|
| ![HQ IP addresses](<IP Address.png>) | ![HQ routing table](<Routing Table.png>) |

## 📚 Theory

### Firewall and packet filtering

A **firewall** checks every packet against a list of **rules** and decides to **accept** (let it pass) or **drop** (discard it silently). RouterOS keeps these rules in **IP → Firewall → Filter Rules**.

### Chains

Packets are sorted into **chains** by where they are going:

| Chain | Traffic | Example in this lab |
|---|---|---|
| `input` | To the router itself | PC1 pings `192.168.10.1` |
| `forward` | Through the router | PC1 pings the ISP `192.168.100.1` |
| `output` | From the router itself | HQ pings the ISP |

An `input` rule never filters `forward` traffic, and the other way round.

### Rule order

Rules in a chain are read from top to bottom. The **first matching rule** decides; later rules are not checked for that packet. A general "drop" placed too high blocks everything below it.

### Connection tracking and states

The router remembers every connection, so each packet has a **state**:

| State | Meaning |
|---|---|
| `new` | First packet of a connection |
| `established` | Part of a connection already seen in both directions |
| `related` | A new connection that belongs to an existing one |
| `invalid` | A packet the router cannot place in any connection |

A **stateful firewall** uses these states: accept `established,related` early, decide carefully about `new`, drop `invalid`. Replies then pass without opening the network to new connections from outside.

### Default deny

The last rule of each chain drops every `new` connection that no rule above allowed. Only traffic that is explicitly permitted gets through.

### Safe Mode

**Safe Mode** undoes all changes if the session to the router is lost, for example when a new rule blocks the administrator. It is the usual safety net when editing a firewall.

## 🚀 Rebuild and verify

> Steps and expected results are `traced` from the recorded lab run below; they were not re-run while writing this page.

**You need:** the LAB-03 setup and a WinBox session from the management network.

1. Turn on **Safe Mode** (`Ctrl+X` in the terminal).
   ✅ The prompt shows `<SAFE>`.
2. Paste the nine rules from **Configuration**.
   ✅ `/ip firewall filter print` lists rules 0–8 in that order, and WinBox stays connected.
3. On PC1, ping `192.168.10.1` and `192.168.100.1`.
   ✅ Both answer.
4. Turn Safe Mode off to keep the rules.

**Reset:** `/ip firewall filter remove [find]` (with Safe Mode on, closing the session also undoes the change).

## 🔧 Configuration

```routeros
/ip firewall filter
add chain=input action=drop connection-state=invalid
add chain=forward action=drop connection-state=invalid
add chain=input action=accept connection-state=established,related
add chain=forward action=accept connection-state=established,related
add chain=forward action=accept connection-state=new src-address=192.168.10.0/24 out-interface=ether3
add chain=forward action=drop connection-state=new
add chain=input action=accept connection-state=new src-address=192.168.56.0/24
add chain=input action=accept protocol=icmp src-address=192.168.10.0/24
add chain=input action=drop connection-state=new
print
```

![Firewall filter rules on CHR-HQ-1](<Firewall Filter.png>)

| # | Rule | Why |
|---|---|---|
| 0–1 | Drop `invalid` (input and forward) | Packets connection tracking cannot place |
| 2–3 | Accept `established,related` early | Replies pass without opening new holes, and most packets match here first |
| 4 | Accept new forward from `192.168.10.0/24` out `ether3` | The only forwarded traffic allowed to start a connection |
| 5 | Drop other new forward | Default deny for traffic through the router |
| 6 | Accept new input from `192.168.56.0/24` | Keeps WinBox management working |
| 7 | Accept ICMP from the LAN | PC1 can ping its gateway |
| 8 | Drop other new input | Default deny for traffic to the router |

> [!WARNING]
> Change firewall rules in **Safe Mode** (`Ctrl+X` in the terminal, or the Safe Mode button in WinBox). If a rule locks you out, RouterOS rolls the change back.

### Backup and export

```routeros
/system backup save name=LAB-04
/export file=LAB-04
```

![HQ backup and export](<HQ Backup & Export.png>)

## 📊 Results

All results are `recorded`: screenshots, exports and lab notes from the lab run on 2026-08-23. Rows marked *lab notes* were written down during the run; they have no screenshot.

| Test | Result |
|---|---|
| PC1 → LAN gateway `192.168.10.1` | Replies received |
| PC1 → ISP `192.168.100.1` | 5/5 replies |
| Management host `192.168.56.106` → HQ `192.168.56.108` | WinBox session works (*lab notes*; the same host appears in the LAB-03 connection list) |
| HQ → ISP `192.168.100.1` | Replies received |
| Filter counters | Accept and drop rules both counted packets (forward drop 7, input drop 35) |
| NAT counter | 45 packets after the tests (screenshot); 40 before (*lab notes*) |

```routeros
/ip firewall filter print stats
/ip firewall nat print stats
```

| Filter counters | NAT counters |
|---|---|
| ![Firewall filter rules with packet counters](<Firewall Filter Stats.png>) | ![Masquerade rule counter after tests](<Firewall NAT Stats.png>) |

```text
PC1> ping 192.168.100.1
PC1> ping 192.168.10.1
```

![PC1 connectivity tests after the firewall was applied](<PC1 Connectivity Validation.png>)

## 🛠️ Troubleshooting

**HQ WAN DHCP client stuck on `searching...`.** `ether3` showed `RUNNING`, the ISP DHCP server was enabled, and the ISP lease list was empty. After GNS3 was restarted the client returned to `bound` with `192.168.100.254/24`. The exact root cause was not isolated. Lesson: `RUNNING` means the link is up, not that DHCP succeeded.

Check order used: link → interface → DHCP lease → IP → ARP → routing → firewall → NAT.

## ⚠️ Limitations

- The management rule trusts the source network `192.168.56.0/24`, not the arriving interface; LAB-06 limits services to it as well.
- The final `drop new input` rule also blocks DNS queries from the LAN. This was found later and resolved in [LAB-06, DNS for LAN clients](../LAB-06%20Routing%20Fundamental/#4-dns-for-lan-clients).

## 💡 Lessons learned

- `input` protects the router; `forward` protects the networks behind it.
- Rule order decides the result. Moving "drop new forward" above "accept LAN → WAN" would cut the LAN off.
- Counters show that a rule matched, not that the policy is right. Pair them with a test that should be blocked.

## 📖 Glossary

| Term | Meaning |
|---|---|
| **Router** | A device that connects networks and forwards traffic between them. |
| **LAN / WAN** | The office network / the link towards the provider. |
| **ISP** | Internet Service Provider; here a CHR router playing that role. |
| **Management network** | The separate network (`192.168.56.0/24`) used only to log in to the routers. |
| **IP address, `/24`** | A device's address; `/24` means the first three numbers name the network. |
| **Interface, `etherX`** | A network port on the router. |
| **ICMP, ping** | The protocol behind ping, a test message that asks another device to answer. |
| **NAT, masquerade** | Changing the sender address on the way out (from LAB-03). |
| **Counter** | Number of packets and bytes a rule has matched. |
| **DHCP client, `bound`** | Automatic address on the WAN; `bound` means it received one. |
| **WinBox** | MikroTik's graphical tool for configuring a router. |
| **Export / backup** | A readable text copy / a binary copy of the configuration. |

## 🗂️ Files

| File | Content |
|---|---|
| [LAB-04.rsc](LAB-04.rsc) | CHR-HQ-1 export |
| `*.png` | Topology, addressing, routing, firewall, NAT, test, and backup screenshots |

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-03](../LAB-03%20NAT%20%26%20Internet%20Access/) · Next: [LAB-05 — DHCP Server](../LAB-05%20DHCP%20Server%20%26%20LAN%20Client%20Management/)
