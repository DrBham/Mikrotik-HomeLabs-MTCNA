# LAB-07 — Bridging and ARP

**Two router ports become one office switch, and only DHCP clients may talk to the router.**

**Status:** Completed · **Tested on:** GNS3 2.2.61, MikroTik CHR RouterOS 7.21.5 (long-term), VPCS, WinBox 4 · **Evidence:** recorded (2026-11-30)
**Skills:** bridge and bridge ports, MAC learning, Layer 2 vs Layer 3, ARP `reply-only`, static ARP

![LAB-07 GNS3 topology with PC3 on HQ ether4](<Topology.png>)

## 📝 Plain summary

An office router often has several LAN ports. In this lab two of them are joined into one **bridge**, so they behave like a single office switch: computers on either port share one network and one gateway. Then the router is told to talk only to computers that received their address from it (**ARP `reply-only`**). A computer that types in its own address is ignored until an administrator registers it by hand.

| Step | What was done | Result |
|---|---|---|
| 1 | Added a second PC on a new router port | Port detected, PCs have different hardware addresses |
| 2 | Joined two ports into one bridge, moved the gateway, DHCP and DNS rules onto it | Both PCs got addresses from the router |
| 3 | Tested traffic between the PCs | They reach each other and the gateway; the bridge learned which PC sits on which port |
| 4 | Switched ARP to `reply-only` | Only DHCP clients are known to the router |
| 5 | Gave PC3 a manual address | Blocked: 5/5 timeouts |
| 6 | Registered PC3 by hand (static ARP) | Allowed: 5/5 replies |

## 🗺️ Topology

PC3 joins the HQ router on `ether4`. PC1 stays on `ether2`. Both ports become members of `bridge-lan`, which now holds the LAN gateway `192.168.10.1/24`. BRANCH was switched off for this lab to save memory; it is not needed.

| Device | Port | Address |
|---|---|---|
| CHR-HQ-1 | `bridge-lan` (`ether2` + `ether4`) | `192.168.10.1/24` |
| PC1 | `ether2` | DHCP `192.168.10.100/24`, MAC `00:50:79:66:68:00` |
| PC3 | `ether4` | DHCP `192.168.10.99/24`, MAC `00:50:79:66:68:01` |

## 📚 Theory

### Switching vs routing

A network has two jobs that are easy to mix up:

| | Switching (Layer 2) | Routing (Layer 3) |
|---|---|---|
| Moves data | Inside **one** network | **Between** networks |
| Uses | MAC address | IP address |
| Device | Switch, or a bridge in a router | Router |
| Example here | PC1 ↔ PC3, both in `192.168.10.0/24` | PC1 → ISP `192.168.100.1` |

A computer decides which one it needs by comparing the destination IP with its own subnet. Same subnet: send directly (switching). Other subnet: send to the gateway (routing).

### MAC address

Every network card has a 48-bit hardware address written as six pairs of hex digits, for example `00:50:79:66:68:01`. It is used only inside one network; routers do not forward it to the next network. Two devices in one network must never share a MAC address, or the switch cannot tell them apart.

### Bridge

A MikroTik router has several Ethernet ports, and by default each one is its own interface with its own network. A **bridge** joins selected ports into one software switch:

- Devices on any member port share one network and one gateway.
- The IP address, DHCP server and firewall rules belong on the bridge, not on its member ports.
- Typical use: an office with more PCs than one port can serve, or several LAN ports that should act as one LAN.
- The alternative, keeping each port as a separate network, needs one subnet and one DHCP server per port, and traffic between them is routed.

The bridge takes a MAC address of its own. In this lab it started with a random one (`F6:FB:C1:4C:C1:AB`) and switched to the MAC of its first port (`08:00:27:18:83:69`) once `ether2` joined.

### MAC learning and the host table

A switch does not know in advance where each device is. It learns:

1. A frame arrives on a port. The switch writes "source MAC → this port" into its **host table**.
2. If the destination MAC is already in the table, the frame goes out of that one port only.
3. If it is not, the frame is **flooded** out of every other port, and the reply teaches the switch where that device is.
4. Entries that are not used for a while expire (ageing time, `00:05:00` on `bridge-lan`).

Entries flagged `L` (local) are the router's own port MAC addresses.

### Spanning tree (RSTP)

If two switches are connected by two cables, frames can circle forever (a **loop**) and flood the network. **RSTP** (Rapid Spanning Tree Protocol) finds such loops and blocks the extra path. RouterOS bridges run RSTP by default, which is why the ports show the role `designated` and forwarding `yes`.

### ARP

IP addresses are used to plan a network; MAC addresses are used to deliver frames on the wire. **ARP** (Address Resolution Protocol) connects the two:

1. PC1 wants to reach `192.168.10.1` but does not know its MAC.
2. PC1 sends a broadcast to everyone in the network: "Who has `192.168.10.1`?"
3. The router answers directly: "`192.168.10.1` is at `08:00:27:18:83:69`."
4. Both sides keep the answer in their **ARP table** for a while, so they do not ask again for every packet.

Common flags in the RouterOS ARP table: `D` dynamic, `C` complete (MAC known), `H` added by the DHCP server, no `D` means static (added by hand).

### ARP modes used in this lab

| Mode | Behaviour |
|---|---|
| `enabled` (default) | Learns and answers ARP normally |
| `reply-only` | Answers only; uses only entries that are already in the ARP table (from DHCP or added by hand) |

`reply-only` together with **Add ARP For Leases** on the DHCP server means: only devices that took an address from this router can use it. A device with a self-chosen address gets no answer, which is what step 7 shows.

### Static ARP

A static ARP entry ties one IP address to one MAC address by hand. It is used for devices that must keep a fixed address, such as a printer or a server, when the interface runs in `reply-only` mode.

> [!NOTE]
> `reply-only` stops casual misuse, for example someone typing in a free address. It does not stop a device that copies another device's MAC address. It is one layer of control, not a complete security solution.

## 🚀 Rebuild and verify

> Steps and expected results are `traced` from the recorded lab run below; they were not re-run while writing this page.

**You need:** the LAB-06 setup (BRANCH may be switched off) and a VPCS node **PC3**.

1. Cable PC3 to HQ `ether4`.
   ✅ `/interface print` shows `ether4` with flag `R`, and PC1 and PC3 show different MACs in `show ip`.
2. Run steps 2–4 below (bridge, ports, move address, DHCP server and DNS rules).
   ✅ `ip dhcp` on both PCs returns an address in `192.168.10.0/24`.
3. Run step 6 (ARP `reply-only`), then `ip dhcp` on both PCs again.
   ✅ `/ip arp print` lists both PCs with flags `DCH`.
4. Give PC3 a manual address `192.168.10.150` and ping the gateway.
   ✅ Timeouts until the static ARP entry of step 8 exists.

**Reset:** remove the static ARP entry and set PC3 back with `ip dhcp`.

## 🔧 Configuration

The configuration was done in WinBox. Each step lists the WinBox path, the equivalent CLI, and a screenshot of the result.

### 1. Check the new port and the PCs

`ether4` shows flag **R** (running): the cable to PC3 is detected. PC1 and PC3 have **different** MAC addresses, which a bridge needs to tell them apart. Neither PC has an address yet.

```routeros
/interface print
```

![HQ interface list with ether4 running](<HQ - Interface List.png>)

```text
PC1> show ip
PC3> show ip
```

| PC1 | PC3 |
|---|---|
| ![PC1 with MAC 00:50:79:66:68:00 and no address](<PC1 - Show IP.png>) | ![PC3 with MAC 00:50:79:66:68:01 and no address](<PC3 - Show IP.png>) |

### 2. Create the bridge

WinBox: **Bridge → Bridge → New**, name `bridge-lan`, comment `HQ LAN`.

```routeros
/interface bridge add name=bridge-lan comment="HQ LAN"
```

![Bridge list with bridge-lan running](<HQ - Bridge.png>)

### 3. Add the ports to the bridge

WinBox: **Bridge → Ports → New** for `ether2` and for `ether4`. Both ports end up forwarding (`yes`) with the role `designated`.

```routeros
/interface bridge port add bridge=bridge-lan interface=ether2
/interface bridge port add bridge=bridge-lan interface=ether4
```

![Bridge ports ether2 and ether4 in bridge-lan](<HQ - Bridge Ports.png>)

### 4. Move the gateway, DHCP server and DNS rules to the bridge

Once `ether2` is a bridge port, traffic from the PCs arrives on `bridge-lan`, not on `ether2`. Everything that pointed at `ether2` has to move.

WinBox: **IP → Addresses** (interface of `192.168.10.1/24`), **IP → DHCP Server** (interface of `DHCP-LAN`), **IP → Firewall → Filter Rules** (In. Interface of the two LAN DNS rules from LAB-06).

```routeros
/ip address set [find address="192.168.10.1/24"] interface=bridge-lan
/ip dhcp-server set [find name=DHCP-LAN] interface=bridge-lan
/ip firewall filter set [find in-interface=ether2] in-interface=bridge-lan
```

| Gateway address on the bridge | DHCP server on the bridge |
|---|---|
| ![192.168.10.1/24 on bridge-lan](<HQ - IP Address.png>) | ![DHCP-LAN serving bridge-lan](<HQ - DHCP Server.png>) |

![LAN DNS rules now matching bridge-lan](<HQ - Firewall DNS Rules.png>)

### 5. Test inside the LAN and check MAC learning

Both PCs get an address from the router. PC3 reaches the gateway and PC1 with no loss.

```text
PC1> ip dhcp
PC3> ip dhcp
PC3> ping 192.168.10.1
PC3> ping 192.168.10.100
```

| PC1 lease | PC3 lease and pings |
|---|---|
| ![PC1 lease 192.168.10.100](<PC1 - IP DHCP.png>) | ![PC3 lease 192.168.10.99, 5/5 to the gateway and 5/5 to PC1](<PC3 - DHCP & Ping.png>) |

The host table shows MAC learning: PC1 (`…:68:00`) on `ether2`, PC3 (`…:68:01`) on `ether4`. Entries marked `L` are the router's own port addresses.

```routeros
/interface bridge host print
```

![Bridge host table with PC1 on ether2 and PC3 on ether4](<HQ - Bridge Hosts.png>)

> [!NOTE]
> PC3 reaches PC1 although HQ drops new forwarded connections. Both PCs are in the same network, so the bridge switches their frames by MAC address (Layer 2). The IP firewall only filters traffic that is routed (Layer 3).

### 6. Switch ARP to `reply-only`

First the DHCP server is told to write an ARP entry for every lease, then the bridge stops learning addresses on its own.

WinBox: **IP → DHCP Server → DHCP-LAN →** tick **Add ARP For Leases**; **Bridge → bridge-lan → ARP:** `reply-only`. Then both PCs renew their lease.

```routeros
/ip dhcp-server set [find name=DHCP-LAN] add-arp=yes
/interface bridge set bridge-lan arp=reply-only
```

| Add ARP For Leases | Bridge ARP mode |
|---|---|
| ![DHCP-LAN with Add ARP For Leases ticked](<HQ - DHCP Add ARP For Leases.png>) | ![bridge-lan with ARP set to reply-only](<HQ - Bridge ARP Reply-Only.png>) |

The ARP table now lists the two PCs with flags `DCH` (added by DHCP) and status `permanent`, including the port and host name of each.

```routeros
/ip arp print
```

![ARP table with DHCP-added entries for PC1 and PC3](<HQ - ARP Table.png>)

### 7. Prove it: a manual address is blocked

PC3 sets its own address `192.168.10.150` instead of using DHCP. The router has no ARP entry for it and ignores it.

```text
PC3> ip 192.168.10.150/24 192.168.10.1
PC3> ping 192.168.10.1
```

![PC3 with a manual address, 5 of 5 pings timing out](<PC3 - Static IP Blocked.png>)

### 8. Register PC3 by hand (static ARP)

An administrator adds a static ARP entry that ties `192.168.10.150` to PC3's MAC address. Now the router talks to PC3 again.

WinBox: **IP → ARP → New**.

```routeros
/ip arp add address=192.168.10.150 mac-address=00:50:79:66:68:01 interface=bridge-lan comment="PC3 Static"
```

![Static ARP entry for 192.168.10.150 on bridge-lan](<HQ - Static ARP Entry.png>)

```text
PC3> ping 192.168.10.1
```

![PC3 ping to the gateway, 5 of 5 replies](<PC3 - Ping After Static ARP.png>)

Afterwards PC3 went back to DHCP and the static entry was removed, so the export holds the clean configuration.

### 9. Backup and export

```routeros
/export file=LAB-07
/system backup save name=LAB-07
```

![HQ export and backup](<HQ - Backup & Export.png>)

## 📊 Results

All results are `recorded`: screenshots and exports from the lab run on 2026-11-30.

| Test | Result |
|---|---|
| `ether4` link | Running |
| PC1 / PC3 DHCP on `bridge-lan` | `192.168.10.100` / `192.168.10.99` |
| PC3 → gateway and PC3 → PC1 | 5/5 and 5/5 |
| MAC learning | PC1 on `ether2`, PC3 on `ether4` |
| ARP after `reply-only` | On `bridge-lan` only the DHCP clients (`DCH`); entries on `ether1` and `ether3` are unaffected |
| PC3 with manual address | 5/5 timeouts |
| PC3 after static ARP | 5/5 replies |

## 🛠️ Troubleshooting

No faults came up in this lab. Points that needed care, and the checks to use if a rebuild fails:

| Symptom | Cause | Solution |
|---|---|---|
| Two PCs fight over one entry in the host table | VPCS nodes can share the same MAC address | Compare `show ip` on both PCs before bridging; replace a node if the MACs match |
| PCs get no DNS answers after bridging | The LAB-06 DNS rules still name `ether2` | Move them to `bridge-lan` (Configuration step 4) |
| A PC with a manual address gets no reply | ARP is `reply-only`; the router only knows DHCP clients | Use DHCP, or add a static ARP entry (step 8) |

## ⚠️ Limitations

- Two VPCS clients only; no real switch hardware.
- `reply-only` stops self-chosen addresses but not a device that copies another device's MAC address.

## 💡 Lessons learned

- A bridge turns router ports into one switch; the IP address belongs on the bridge, not on a member port.
- Moving an interface into a bridge breaks every setting that named that interface. Check addresses, DHCP and firewall rules.
- Traffic inside one bridge is Layer 2 and is not filtered by the IP firewall.
- `reply-only` with **Add ARP For Leases** lets only DHCP clients talk to the router; static ARP is the manual exception.

## 📖 Glossary

Other terms used on this page:

| Term | Meaning |
|---|---|
| **IP address** | The logical address of a device in a network, for example `192.168.10.99`. |
| **Subnet, `/24`** | A group of addresses that form one network. `192.168.10.0/24` covers `192.168.10.1` to `192.168.10.254`. |
| **Gateway** | The router address a device sends traffic to when the destination is in another network. Here `192.168.10.1`. |
| **DHCP** | A service on the router that hands out IP address, gateway and DNS server to devices automatically. |
| **Lease** | One address handed out by DHCP for a limited time (30 minutes here). `ip dhcp` on a PC asks for or renews it. |
| **DNS** | Turns names such as `isp.lab` into IP addresses. |
| **Firewall rule** | An allow or drop decision for traffic that matches given conditions, such as port or interface. |
| **Interface / port** | A network connection on the router: `ether1` to `ether5`, or a virtual one such as `bridge-lan`. |
| **Flag `R` (running)** | The interface has a working link, meaning a cable is connected on both ends. |
| **Broadcast** | A message sent to every device in the network at once, as ARP requests are. |
| **Ping** | A test message that asks another device to answer. A reply means it is reachable; a **timeout** means no answer came back. |
| **GNS3** | Software that simulates a network of routers and PCs on one computer. |
| **CHR** | Cloud Hosted Router: MikroTik RouterOS running as a virtual machine. |
| **VPCS** | A very small simulated PC in GNS3, used for `ip dhcp`, `show ip` and `ping`. |
| **WinBox** | MikroTik's graphical tool for configuring a router. |
| **CLI** | Command-line interface: configuring the router by typing commands. |
| **Safe Mode** | A RouterOS mode that undoes all changes if the session to the router is lost. |
| **Export (`.rsc`) / backup (`.backup`)** | Export is a readable text copy of the configuration. Backup is a binary copy for restoring the same router. |

## 🗂️ Files

| File | Content |
|---|---|
| [LAB-07.rsc](LAB-07.rsc) | CHR-HQ-1 export |
| `*.png` | Topology, configuration and test screenshots |

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-06](../LAB-06%20Routing%20Fundamental/) · Next: [LAB-08 — RouterOS Management and Backup](../LAB-08%20RouterOS%20Management%20and%20Backup/)
