# LAB-12 — Network Tools and Troubleshooting

**Status:** Tool steps 1–12 completed 2026-12-03; break-fix planned · **Evidence:** steps 1–12 `recorded`; break-fix `traced` and not yet run
**Platform:** GNS3, MikroTik CHR (RouterOS 7), VPCS, WinBox, Wireshark
**Skills (MTCNA Module 9):** Netwatch, ping and MAC ping, traceroute, Profiler, IP Scan, traffic monitor, resources, Torch, graphs, SNMP and MIB, packet sniffer, logging, history, supout.rif, readable configuration; plus structured break-fix diagnosis

## 📝 Goal

Learn the RouterOS tools that show what the network is doing, then use them to find faults injected on purpose. Builds on the LAB-06 topology (HQ, BRANCH, ISP, PC1, PC2) as left at the end of LAB-11 (HQ reaches the ISP over PPPoE).

## 🗺️ Topology

None. Use the LAB-06 topology as left by LAB-11. Take a backup on HQ and BRANCH first:

```routeros
/system backup save name=before-lab12
```

## 🔧 Steps

### 1. Netwatch: alert when BRANCH goes down

**Netwatch** pings a host at a set interval. When the host stops answering, it marks it `down` and runs the *On Down* script; when it answers again, it marks it `up` and runs the *On Up* script. Here both scripts write a line to the log.

On HQ (WinBox: **Tools → Netwatch → New**):

```routeros
/tool netwatch add host=192.168.20.1 interval=10s type=simple comment="BRANCH LAN" \
    up-script=":log info \"NETWATCH: BRANCH 192.168.20.1 up\"" \
    down-script=":log warning \"NETWATCH: BRANCH 192.168.20.1 down\""
```

In the CLI the script sits inside quotes, so its own quotes are written `\"`. In WinBox the **Up** and **Down** tabs take the script as it is: `:log info "NETWATCH: BRANCH 192.168.20.1 up"`.

| Host tab | On Up | On Down |
|---|---|---|
| ![Netwatch host 192.168.20.1, type simple, interval 10 s](<HQ - Netwatch Host.png>) | ![On Up script](<HQ - Netwatch On Up.png>) | ![On Down script](<HQ - Netwatch On Down.png>) |

Test: on BRANCH, disable the link to HQ, wait about 20 s, then enable it again.

```routeros
/interface disable ether3
/interface enable ether3
```

| BRANCH ether3 disabled | HQ Netwatch: down |
|---|---|
| ![BRANCH ether3 disabled](<BRANCH - ether3 Disabled.png>) | ![Netwatch down since 01:16:47](<HQ - Netwatch Down.png>) |

| BRANCH ether3 enabled | HQ Netwatch: up |
|---|---|
| ![BRANCH ether3 enabled](<BRANCH - ether3 Enabled.png>) | ![Netwatch up since 01:18:54](<HQ - Netwatch Up.png>) |

| Log after the link went down | Log after the link came back |
|---|---|
| ![Log: event down and NETWATCH down warning](<HQ - Netwatch Log Down.png>) | ![Log: event up and NETWATCH up info](<HQ - Netwatch Log Up.png>) |

**Result (`recorded` 2026-12-03):** Netwatch went `down` at 01:16:47, about 10 s after ether3 was disabled, and `up` at 01:18:54. The log shows `event down` with the warning line, then `event up` with the info line.

Progress saved with an export and backup on both routers:

```routeros
/export file=LAB-12-HQ
/system backup save name=LAB-12-HQ
/export file=LAB-12-BRANCH
/system backup save name=LAB-12-BRANCH
```

| HQ | BRANCH |
|---|---|
| ![HQ export and backup](<HQ - Backup & Export.png>) | ![BRANCH export and backup](<BRANCH - Backup & Export.png>) |

### 2. Torch: see live traffic

**Torch** shows the traffic passing one interface right now: who talks to whom, which protocol, and how fast. It answers "what is using this link?".

PC1 pings PC2 without stopping:

```text
PC1> ping 192.168.20.100 -t
```

![PC1 pings PC2 continuously, ttl=62](<PC1 - Ping PC2 Continuous.png>)

On HQ (WinBox: **Tools → Torch**, interface `ether3`, **Start**):

```routeros
/tool torch interface=ether3 src-address=0.0.0.0/0 dst-address=0.0.0.0/0 ip-protocol=any
```

![Torch on ether3: icmp 192.168.20.100 to 192.168.10.100 and 192.168.20.1 to 192.168.100.254](<HQ - Torch.png>)

**Result (`recorded`):** two ICMP flows. `192.168.20.100 ↔ 192.168.10.100` is PC1's ping, at 784 bps each way (one 98-byte packet per second). `192.168.20.1 ↔ 192.168.100.254` is the Netwatch probe from step 1, which pings BRANCH every 10 seconds.

### 3. Traceroute

**Traceroute** lists every router a packet passes on its way to a destination, so it shows where a path breaks or takes a detour.

The first try from HQ stopped after hop 1:

![HQ traceroute: hop 1 192.168.100.253, then timeouts](<HQ - Traceroute Blocked.png>)

A router's own traceroute uses the address of the port it leaves from, here `192.168.100.254`. BRANCH forwards new connections into its LAN only from HQ's LAN `192.168.10.0/24` (rule *Allow HQ to BRANCH*, followed by *Drop other forward*), so the probes to PC2 were dropped. Hop 1 still answered because BRANCH accepts ICMP addressed to itself. Giving the traceroute HQ's LAN address as source fixes it (WinBox: **Src. Address** `192.168.10.1`):

```routeros
/tool traceroute 192.168.20.100 src-address=192.168.10.1 count=1
```

![HQ traceroute: hop 1 192.168.100.253, hop 2 192.168.20.100](<HQ - Traceroute.png>)

From PC1:

```text
PC1> trace 192.168.20.100
```

![PC1 trace: 192.168.10.1, 192.168.100.253, then stars](<PC1 - Trace PC2 UDP.png>)

**Result (`recorded`):** HQ sees two hops, BRANCH (7.6 ms) then PC2 (15.3 ms). PC1 sees HQ and BRANCH, then stars. VPCS traces with UDP by default, and PC2 (also VPCS) does not answer UDP probes; `trace 192.168.20.100 -P 1` uses ICMP instead.

### 4. Packet sniffer: prove the LAB-06 NAT exemption

A **packet sniffer** saves copies of the packets on an interface to a file. **Wireshark** opens that file and shows every field of every packet. LAB-06 added a NAT exemption so PC1 keeps its own address when it talks to BRANCH; the counter rose, but no capture proved it. This one does.

WinBox: **Tools → Packet Sniffer**. Tab General: File Name `lab12`. Tab Filter: Interfaces `ether3`, IP Protocol `icmp`. **Apply**, then **Start**.

```routeros
/tool sniffer set file-name=lab12 filter-interface=ether3 filter-ip-protocol=icmp
/tool sniffer start
```

| Filter | Running |
|---|---|
| ![Sniffer filter: ether3, icmp](<HQ - Sniffer Filter.png>) | ![Sniffer running, file lab12](<HQ - Sniffer Running.png>) |

PC1 sends five pings, then the sniffer is stopped (`/tool sniffer stop`) and the file `lab12` is dragged from **Files** to the laptop. It is saved here as [`lab12.pcapng`](lab12.pcapng).

```text
PC1> ping 192.168.20.100 -c 5
```

![PC1 five replies from PC2](<PC1 - Ping During Capture.png>)

![Wireshark: Echo request from 192.168.10.100 to 192.168.20.100](<Wireshark - NAT Exemption.png>)

**Result (`recorded`):** 12 packets. Packets 3–12 are PC1's five requests and five replies, all with source `192.168.10.100`, never `192.168.100.254`: the NAT exemption works. Packets 1–2 are the Netwatch probe, which does come from `192.168.100.254` because the router itself sends it.

### 5. Logging to disk

The **log** is the router's diary. By default it is kept in memory and lost at reboot. A **logging action** says where entries go (memory, disk, a remote server); a **logging rule** says which **topics** (kinds of entries, such as `firewall`) go to which action.

WinBox: **System → Logging → Actions → New** (Name `disklog`, Type `disk`, File Name `lab12-log`, Lines Per File `1000`), then **Rules → New** (Topics `firewall`, Action `disklog`).

```routeros
/system logging action add name=disklog target=disk disk-file-name=lab12-log disk-lines-per-file=1000
/system logging add topics=firewall action=disklog
```

| New action | Actions list |
|---|---|
| ![Log action disklog, type disk, file lab12-log](<HQ - Log Action disklog.png>) | ![Actions: disk, disklog, echo, memory, remote](<HQ - Log Actions.png>) |

| New rule | Rules list |
|---|---|
| ![Log rule: topic firewall to disklog](<HQ - Log Rule firewall.png>) | ![Rules with firewall to disklog](<HQ - Log Rules.png>) |

The rule *Drop other new input* has logged with prefix `DROP-IN` since LAB-10:

![Drop other new input: Log on, prefix DROP-IN](<HQ - Firewall Rule DROP-IN.png>)

Test: the ISP pings HQ's WAN address. HQ accepts ICMP only from its LAN, so these pings are dropped and logged.

![ISP ping to 192.168.100.254: 0 of 3](<ISP - Ping HQ Dropped.png>)

| Log entries | File on disk |
|---|---|
| ![Each DROP-IN entry twice: memory and disklog](<HQ - Log DROP-IN.png>) | ![Files: lab12-log.0.txt, 579 B](<HQ - Files lab12-log.png>) |

**Result (`recorded`):** every `DROP-IN input: in:ether3` entry appears twice, once through the default `info → memory` rule and once through the new `firewall → disklog` rule, and `lab12-log.0.txt` (579 bytes) is on disk.

### 6. SNMP, read-only from management

**SNMP** (Simple Network Management Protocol) lets a monitoring program read a router's counters, such as traffic and uptime. A **community** works like a shared password and decides who may read or write. Here only the management network may read, and nobody may write.

WinBox: **IP → SNMP → Communities → public** (Addresses `192.168.56.0/24`, Read Access on, Write Access off), then in **SNMP Settings**: Enabled, Contact Info `Lab admin`, Location `GNS3 HQ`.

```routeros
/snmp community set [find default=yes] addresses=192.168.56.0/24 read-access=yes write-access=no
/snmp set enabled=yes contact="Lab admin" location="GNS3 HQ"
```

| Community | Communities list | Settings |
|---|---|---|
| ![Community public: 192.168.56.0/24, read only](<HQ - SNMP Community.png>) | ![public, 192.168.56.0/24, read yes, write no](<HQ - SNMP Communities.png>) | ![SNMP enabled, contact Lab admin, location GNS3 HQ](<HQ - SNMP Settings.png>) |

**Result:** SNMP is on and read-only for `192.168.56.0/24`. No SNMP program was run against it, so reading values was not tested.

### 7. Interface graphing

**Graphing** keeps a history of an interface's traffic and draws it as daily, weekly, monthly and yearly graphs. The graphs are shown on the router's web page, which needs the `www` service that LAB-06 turned off.

WinBox: **Tools → Graphing → Interface Rules → New** (Interface `ether3`, Allow Address `192.168.56.0/24`, Store on Disk on), then **IP → Services → www** (Available From `192.168.56.0/24`, enabled for the test).

```routeros
/tool graphing interface add interface=ether3 allow-address=192.168.56.0/24 store-on-disk=yes
/ip service set www address=192.168.56.0/24 disabled=no
```

| Rule | Rules list | www service |
|---|---|---|
| ![Graphing rule: ether3, 192.168.56.0/24, store on disk](<HQ - Graphing Rule.png>) | ![Interface rules: ether3](<HQ - Graphing Rules.png>) | ![www: available from 192.168.56.0/24](<HQ - Service www.png>) |

`http://192.168.56.108/graphs/` lists the interfaces this address may see:

![Graphs page: access to 1 interface, ether3](<Browser - Graphs Index.png>)

![ether3 daily graph: max 976 b in and out](<Browser - Graph ether3.png>)

**Result (`recorded`):** the daily graph (5-minute average) shows the ping traffic, at most 976 bits/s in and out. The weekly, monthly and yearly graphs have almost no data yet. `www` must be turned off again after the test:

```routeros
/ip service disable www
```

### 8. Ping and MAC ping

**Ping** checks whether an address answers and how long the reply takes. **MAC ping** does the same with a MAC address (the network card's hardware address), without IP, so it still works when an IP address is wrong or missing. The other device must have its **MAC ping server** on.

WinBox: **Tools → Ping**, Ping To `192.168.100.1`, Packet Count `3`.

```routeros
/ping 192.168.100.1 count=3
```

![Ping 192.168.100.1: 3 of 3, TTL 64](<HQ - Ping ISP.png>)

**IP → ARP** shows the ISP's MAC address, `08:00:27:F5:24:29` on `ether3`:

![ARP table with 192.168.100.1 at 08:00:27:F5:24:29](<HQ - ARP.png>)

```routeros
/ping 08:00:27:F5:24:29 interface=ether3 count=3
```

| MAC ping from HQ | MAC ping server on the ISP |
|---|---|
| ![MAC ping: 3 of 3, reply size 70, no TTL](<HQ - MAC Ping.png>) | ![MAC Ping Server Enabled](<ISP - MAC Ping Server.png>) |

**Result (`recorded`):** both 3/3. The MAC ping replies have no TTL, because TTL is an IP field and these packets carry no IP header.

### 9. Profile and resources

**Profile** shows which part of RouterOS uses the CPU. **Resources** shows memory, disk, CPU load, uptime and version.

WinBox: **Tools → Profile → Start**, then **System → Resources**.

```routeros
/tool profile duration=10s
/system resource print
```

| Profile | Resources |
|---|---|
| ![Profile: ethernet 5 %, total 5 %](<HQ - Profile.png>) | ![Resources: 1804 MiB free of 2048, CPU 0 %, RouterOS 7.21.5](<HQ - Resources.png>) |

**Result (`recorded`):** CPU use is 5 %, all of it `ethernet` (moving packets). Free memory 1804.0 of 2048.0 MiB, free disk 69.0 of 89.2 MiB, RouterOS 7.21.5 (long-term).

### 10. IP Scan and interface traffic

**IP Scan** lists the devices that answer on a network range. The interface **Traffic** tab shows the live rate of one port.

WinBox: **Tools → IP Scan** (Interface `bridge-lan`, Address Range `192.168.10.0/24`, **Start**), then **Interfaces → ether3 → Traffic**.

```routeros
/tool ip-scan interface=bridge-lan address-range=192.168.10.0/24 duration=20s
/interface monitor-traffic ether3 once
```

![IP Scan: 192.168.10.1 and 192.168.10.100 with MAC 00:50:79:66:68:00](<HQ - IP Scan.png>)

| Traffic counters | Traffic graphs |
|---|---|
| ![ether3 Tx/Rx 792 bps, 1 packet/s](<HQ - Traffic ether3.png>) | ![ether3 byte and packet graphs, 0.7 kbps](<HQ - Traffic ether3 Graph.png>) |

**Result (`recorded`):** IP Scan finds HQ itself (`192.168.10.1`) and PC1 (`192.168.10.100`). `ether3` carries 792 bps and 1 packet per second each way, the same ping Torch showed in step 2.

### 11. Health, MIB and supout.rif

- **Health** (System → Health) shows voltage and temperature on real hardware. CHR has no sensors; check it on the hAP lite in LAB-14.
- **MIB**: an SNMP program needs MikroTik's MIB file to put names on the numbers it reads. Download `Mikrotik.mib` from the MikroTik site and load it into the SNMP program used with step 6.
- **supout.rif** is a diagnostic file for MikroTik support. It holds the full configuration, so it is made and kept locally and **never published**.

WinBox: **Make Supout.rif → Start**.

```routeros
/system sup-output name=supout.rif
```

| Creating | Done |
|---|---|
| ![Make it! supout.rif, 5 %](<HQ - Supout Making.png>) | ![Files: supout.rif, 422.0 KiB](<HQ - Files supout.rif.png>) |

**Result (`recorded`):** `supout.rif` (422.0 KiB) is on HQ. It was not copied to this repository.

### 12. History and readable configuration

**System → History** lists the changes made since the router started and can undo them. Comments and clear names (`bridge-lan`, `Drop other new input`) make an export readable; `/export` shows them.

```routeros
/system history print
```

![History window, empty](<HQ - History.png>)

**Result (`recorded`):** the list is empty. HQ had restarted about 15 minutes earlier (uptime 00:15:49) no change was recorded after that, and the history does not survive a restart.

### 13. E-mail and Speed Test (theory)

**Tools → E-mail** sends alerts (for example from Netwatch) through a mail server, and **Tools → Speed Test** measures speed to MikroTik's servers. Both need real Internet access; the GNS3 lab has none, so they are described here and tried on the hAP lite if possible.

## 🛠️ Break-fix

Inject the faults below **one at a time, in random order** (ask someone else to pick, or roll a die). Undo each fault before injecting the next one.

| # | Fault | Inject (router) | Expected symptom |
|---|---|---|---|
| 1 | Wrong DHCP gateway option | HQ: `/ip dhcp-server network set [find address="192.168.10.0/24"] gateway=192.168.10.254` | PC1 renews (`ip dhcp`), pings `192.168.10.1` fine, cannot reach PC2 or ISP |
| 2 | Static route disabled | HQ: `/ip route disable [find dst-address="192.168.20.0/24"]` | PC1 → PC2 fails; HQ sends BRANCH traffic to the ISP |
| 3 | Allow rule below the drop | HQ: `/ip firewall filter move [find comment="Drop other new forward"] destination=[find comment="LAB06-Allow-Branch-to-HQ"]` (puts the drop above the allow rule) | PC1 → PC2 works, PC2 → PC1 times out |
| 4 | NAT exemption disabled | HQ: `/ip firewall nat disable [find comment="LAB06-No-NAT-HQ-to-Branch"]` | Source becomes `192.168.100.254` (Torch on `ether3`); BRANCH only forwards from `192.168.10.0/24`, so PC1 → PC2 may fail |
| 5 | DHCP server off | HQ: `/ip dhcp-server disable DHCP-LAN` | PC1 `ip dhcp` fails; a PC that already has a lease keeps working until it runs out |
| 6 | DHCP client on the wrong port | HQ: `/ip dhcp-client set [find interface=ether3] interface=ether4` | HQ loses its WAN address and default route; BRANCH loses its next hop `.254` |

Record each fault in this format:

```text
Fault #:
Symptom   : what the user sees
Evidence  : commands run and what they showed
Cause     : the one setting that is wrong
Fix       : the command that restored it
Verify    : the test that now passes
```

## 📷 Evidence to capture

| File name | Shows |
|---|---|
| `Netwatch Log.png` | Netwatch down/up entries in `/log` |
| `Torch.png` | Torch flow on `ether3` |
| `Traceroute.png` | `/tool traceroute 192.168.20.100` |
| `Wireshark NAT Exemption.png` | Capture with source `192.168.10.100` |
| `Firewall Log.png` | `DROP-IN` log entries |
| `SNMP Walk.png` | Optional `snmpwalk` output |
| `Graphing.png` | WinBox interface graph for `ether3` |
| `Break-Fix Fault N.png` | One screenshot per fault (symptom or key evidence) |
| `LAB-12.rsc` | `/export file=LAB-12` on HQ |
| `HQ - MAC Ping.png` | Ping by MAC address |
| `HQ - Profiler.png` | CPU use per process |
| `HQ - IP Scan.png` | Devices found on the LAN |
| `HQ - Traffic Monitor.png` | ether3 rate |
| `HQ - History.png` | Recent changes |

## ✅ Done when

- [x] Netwatch logs BRANCH down and up.
- [x] Wireshark shows the original source `192.168.10.100` toward BRANCH.
- [x] Firewall drops are logged to disk.
- [ ] All six faults diagnosed and written up with the template.
- [ ] README updated with results and status changed to Completed.

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-11](../LAB-11%20PPPoE%20and%20Tunnels/) · Next: [LAB-13](../LAB-13%20Wireless%20with%20hAP%20lite/)
