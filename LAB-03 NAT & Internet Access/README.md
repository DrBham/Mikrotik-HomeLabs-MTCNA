# LAB-03 — NAT & Internet Access

**One NAT rule lets office PCs with private addresses reach the provider.**

**Status:** Completed · **Tested on:** GNS3 2.2.61, MikroTik CHR RouterOS 7.21.5 (long-term), VPCS, WinBox · **Evidence:** recorded (2026-08-22)
**Skills:** source NAT, masquerade, NAT counters, connection tracking, routing vs NAT

![LAB-03 GNS3 topology: CHR-ISP-1, CHR-HQ-1 and PC1](<Topology.png>)

## 📝 Plain summary

Office computers use private addresses that the Internet does not route. Before their traffic leaves the office, the router swaps the private sender address for its own WAN address and swaps it back on the replies. This is called NAT. This lab adds that one rule and proves that PC1 can now reach the provider.

| Step | What was done | Result |
|---|---|---|
| 1 | Added one NAT rule (masquerade) on the WAN port | Traffic leaving `ether3` carries the router's WAN address |
| 2 | Tested PC1 towards the provider | PC1 reached `192.168.100.1` |
| 3 | Checked the rule counter and connection table | Counter rose; connections show the NAT flag |
| 4 | Tested an outside address that no longer exists | `Destination network unreachable`, as expected |

## 🗺️ Topology

In LAB-02 only the HQ router could reach the ISP. LAB-03 lets the LAN client PC1 reach the ISP too by adding one **source NAT (masquerade)** rule on the HQ WAN port. Connection tracking and rule counters prove that PC1's traffic is translated.

> [!NOTE]
> The ISP has no real upstream, so "Internet access" here means reaching the simulated ISP at `192.168.100.1`.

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
```

![HQ IP addresses](<IP Address.png>)

## 📚 Theory

### Private addresses

Some address ranges are reserved for private networks: `10.0.0.0/8`, `172.16.0.0/12` and `192.168.0.0/16`. All lab networks use them. Devices on the Internet do not route back to private addresses, so traffic from them needs NAT on the way out.

### NAT, source NAT and masquerade

**NAT** (Network Address Translation) changes addresses in packets as they pass the router.

- **Source NAT (`srcnat`)** changes the **sender** address. The destination stays the same.
- **Masquerade** is source NAT that always uses the current address of the outgoing interface. It suits a WAN whose address comes from DHCP and may change.

NAT means "address translation", not "private to public". In this lab both the original (`192.168.10.10`) and the translated address (`192.168.100.254`) are private.

### Connection tracking

The router keeps a **connection table**. For every flow it remembers the original and the translated addresses, so replies can be changed back and delivered to PC1. Flag `s` in the table marks a source-NAT connection.

### Routing vs NAT

Routing decides **where** a packet goes; NAT only changes its **addresses**. The default route still picks the exit, and the masquerade rule then rewrites the sender.

### Rule counters

Every NAT and firewall rule counts the packets and bytes it matched. A counter that rises while PC1 pings proves the rule is used. A counter at zero is only a problem for traffic that should match: PC1 → `192.168.10.1` never leaves `ether3`, so it does not.

## 🚀 Rebuild and verify

> Steps and expected results are `traced` from the recorded lab run below; they were not re-run while writing this page.

**You need:** the LAB-02 setup.

1. On HQ, run `/ip firewall nat add chain=srcnat action=masquerade out-interface=ether3`.
   ✅ `/ip firewall nat print` lists the masquerade rule.
2. On PC1, run `ping 192.168.100.1`.
   ✅ Replies with `ttl=63`.
3. On HQ, run `/ip firewall nat print stats` while PC1 pings.
   ✅ The packet counter of the rule rises.

**Reset:** `/ip firewall nat remove [find action=masquerade]`.

## 🔧 Configuration

### 1. Masquerade rule

HQ gets one rule: `chain=srcnat action=masquerade out-interface=ether3`. Packets that leave `ether3` get the current WAN address as their source. `masquerade` follows the address automatically, which suits a DHCP-assigned WAN.

```routeros
/ip firewall nat add chain=srcnat action=masquerade out-interface=ether3
/ip firewall nat print
```

![NAT rule list with the masquerade rule on ether3](<Firewall NAT.png>)

```text
Before NAT:  src 192.168.10.10    dst 192.168.100.1
After NAT:   src 192.168.100.254  dst 192.168.100.1
```

Only the source changes, because this is `srcnat`. Both addresses are private: NAT means address translation, not "private to public".

### 2. Routing stays the same

The default route from the LAB-02 DHCP client still decides where packets go. NAT only changes their source address on the way out.

```routeros
/ip route print
```

![HQ routing table with connected and default routes](<Routing Table.png>)

| Function | Job in this lab |
|---|---|
| Routing | Picks the exit: default route `0.0.0.0/0` via `192.168.100.1` |
| NAT | Rewrites PC1's source address on the way out of `ether3` |
| Connection tracking | Remembers each flow so replies are translated back to PC1 |

### 3. Backup and export

```routeros
/export file=LAB-03
/system backup save name=LAB-03
```

![HQ export and backup](<HQ Backup & Export.png>)

## 📊 Results

All results are `recorded`: screenshots, exports and lab notes from the lab run on 2026-08-22. Rows marked *lab notes* were written down during the run; they have no screenshot. Screenshots show the router's identity at the time, `MTCNA-SOHO-R1`; it is the GNS3 node `CHR-HQ-1`, renamed `HQ` from LAB-04 on.

| Test | Result |
|---|---|
| PC1 → LAN gateway `192.168.10.1` | Replies received |
| PC1 → ISP `192.168.100.1` | 4/4 replies, `ttl=63` (one router on the path) |
| NAT counter while PC1 pings | Rose from 5 to 10 packets (*lab notes*) |
| Connection tracking | ICMP flows `192.168.10.10 → 192.168.100.1` with the `s` (SRCNAT) flag |
| PC1 → `8.8.8.1` | `Destination network unreachable` (expected: the LAB-02 test route was removed; *lab notes*) |

```text
PC1> ping 192.168.10.1
PC1> ping 192.168.100.1
```

![PC1 pings to the LAN gateway and the ISP](<PC1 LAN & WAN Connectivity.png>)

```routeros
/ip firewall nat print stats
/ip firewall connection print
```

![Connection tracking table showing SRCNAT ICMP flows from PC1](<Firewall Connection.png>)

A NAT counter of 0 does not always mean NAT is broken. Traffic that never leaves `ether3`, such as PC1 → `192.168.10.1`, should not match the rule.

## 🛠️ Troubleshooting

**PC1 could not reach its own gateway (`Host unreachable`).**
Evidence: PC1 showed `0.0.0.0/0`, both ARP tables were empty, `ether2` was `link-ok`, and the GNS3 cabling was correct.
Cause: VPCS lost its IP setting after a restart. Restarting GNS3 and setting the IP again restored the LAN.

Check order used: link → interface → IP → ARP → route → NAT.

## ⚠️ Limitations

- "Internet access" means reaching the simulated ISP; there is no public Internet in the lab.
- The counter values (5 → 10 packets) come from the lab notes; the connection table screenshot shows the translated flows.

## 💡 Lessons learned

- `srcnat` changes the source, never the destination.
- Routing decides where a packet goes; NAT only changes its addresses.
- Read NAT counters together with the traffic that should match the rule.

## 📖 Glossary

| Term | Meaning |
|---|---|
| **Router** | A device that connects networks and forwards traffic between them. |
| **ISP** | Internet Service Provider; here a CHR router playing that role. |
| **LAN / WAN** | The office network / the link towards the provider. |
| **IP address** | A device's address in a network, for example `192.168.10.10`. |
| **Interface, `etherX`** | A network port on the router. |
| **Default route** | The route used for every destination with no more specific route. |
| **Ping, TTL** | A test message; TTL is a hop counter that each router lowers by one, so `ttl=63` means one router on the path. |
| **ARP** | How a device finds the hardware (MAC) address that belongs to an IP address. |
| **VPCS** | A very small simulated PC in GNS3. |
| **GNS3** | Software that simulates a network of routers and PCs on one computer. |
| **Export / backup** | A readable text copy / a binary copy of the configuration. |

## 🗂️ Files

| File | Content |
|---|---|
| [LAB-03.rsc](LAB-03.rsc) | CHR-HQ-1 export |
| `*.png` | Topology, addressing, routing, NAT, connection tracking, test, and backup screenshots |

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-02](../LAB-02%20WAN%20%26%20DHCP%20Client/) · Next: [LAB-04 — Firewall Fundamental](../LAB-04%20Firewall%20Fundamental/)
