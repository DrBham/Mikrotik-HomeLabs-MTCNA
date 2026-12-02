# LAB-12 — Network Tools and Troubleshooting

**Status:** Step 1 (Netwatch) completed 2026-12-03; steps 2-13 and break-fix planned · **Evidence:** step 1 `recorded`; the rest `traced` from RouterOS documentation and earlier labs and not yet run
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

On HQ, while PC1 runs `ping 192.168.20.100 -t`:

```routeros
/tool torch interface=ether3 src-address=0.0.0.0/0 dst-address=0.0.0.0/0 ip-protocol=any
```

Expected: a flow `192.168.10.100 → 192.168.20.100`, protocol `icmp`. Press `q` to stop.

### 3. Traceroute

```routeros
/tool traceroute 192.168.20.100
```

From PC1: `trace 192.168.20.100`.
Expected: two hops, `192.168.10.1` (PC1 only) then `192.168.100.253`, then the destination.

### 4. Packet sniffer: prove the LAB-06 NAT exemption

LAB-06 showed the NAT exemption counter rising but had no capture of the real source address. Capture it here.

```routeros
/tool sniffer set file-name=lab12.pcap filter-interface=ether3 filter-ip-protocol=icmp
/tool sniffer start
```

From PC1: `ping 192.168.20.100 -c 5`. Then:

```routeros
/tool sniffer stop
/file print where name~"lab12"
```

Download `lab12.pcap` from WinBox **Files** and open it in Wireshark.
Expected: ICMP Echo Request with source `192.168.10.100` (not `192.168.100.254`) toward `192.168.20.100`.

### 5. Logging to disk

```routeros
/system logging action add name=disklog target=disk disk-file-name=lab12-log disk-lines-per-file=1000
/system logging add topics=firewall action=disklog
/ip firewall filter set [find comment="Drop other new input"] log=yes log-prefix="DROP-IN"
```

Test: from ISP run `/ping 192.168.100.254 count=3` (ICMP from the WAN is not allowed on HQ input).
Expected: `/log print where message~"DROP-IN"` shows the dropped packets, and `lab12-log.0.txt` appears in `/file print`.

### 6. SNMP, read-only from management

```routeros
/snmp community set [find default=yes] addresses=192.168.56.0/24 read-access=yes write-access=no
/snmp set enabled=yes contact="<YOUR_NAME>" location="GNS3 HQ"
```

Optional test from the host (Net-SNMP installed): `snmpwalk -v2c -c public 192.168.56.108 1.3.6.1.2.1.1`.
Expected: system name `HQ`. Change `public` to your own community in a real network.

### 7. Interface graphing

```routeros
/tool graphing interface add interface=ether3 allow-address=192.168.56.0/24
```

The web view of graphs needs the `www` service, which LAB-06 hardening turns off. Open **Tools → Graphing** in WinBox instead.

### 8. Ping and MAC ping

**MAC ping** reaches a neighbour by its MAC address, without IP. It helps when an IP address is wrong or missing.

```routeros
/ping 192.168.100.1 count=3
/ping 08:00:27:F5:24:29 interface=ether3 count=3
```

The MAC above is the ISP `ether2` seen in LAB-02. HQ's MAC-server is limited to the management port since LAB-06, so allow `ether3` temporarily on the ISP if MAC ping gets no answer: `/tool mac-server ping set enabled=yes`.

### 9. Profiler and resources

**Profiler** shows which RouterOS process uses the CPU. Start a bandwidth test (LAB-09) and watch it.

```routeros
/tool profile duration=10s
/system resource print
```

### 10. IP Scan and traffic monitor

**IP Scan** lists devices that answer on a network; the **traffic monitor** shows the rate of one interface.

```routeros
/tool ip-scan interface=bridge-lan address-range=192.168.10.0/24 duration=20s
/interface monitor-traffic ether3 once
```

### 11. Health, MIB and supout.rif

- **Health** (System → Health) shows voltage and temperature on hardware. CHR has no sensors; check it on the hAP lite in LAB-14.
- **MIB**: an SNMP tool needs MikroTik's MIB file to name the values it reads. Download `Mikrotik.mib` from the MikroTik site and load it into the SNMP tool used in step 6.
- **supout.rif** is a diagnostic file for MikroTik support: **Make Supout.rif** in WinBox. It contains the full configuration, so it is created and viewed locally but **never published**.

```routeros
/system sup-output name=lab12
```

### 12. History and readable configuration

**System → History** lists recent changes and allows undo. Comments and clear names (`bridge-lan`, `Drop other new input`) make exports readable; `/export` shows them.

```routeros
/system history print
```

### 13. E-mail and Speed Test (theory)

**Tools → E-mail** sends alerts (for example from Netwatch) through an SMTP server, and **Tools → Speed Test** measures speed to MikroTik's servers. Both need real Internet access; the GNS3 lab has none, so they are described here and tried on the hAP lite if possible.

## 🛠️ Break-fix

Inject the faults below **one at a time, in random order** (ask someone else to pick, or roll a die). Before each fault, restore with `/system backup load name=before-lab12` or undo the command.

| # | Fault | Inject (router) | Expected symptom |
|---|---|---|---|
| 1 | Wrong DHCP gateway option | HQ: `/ip dhcp-server network set [find address="192.168.10.0/24"] gateway=192.168.10.254` | PC1 renews (`ip dhcp`), pings `192.168.10.1` fine, cannot reach PC2 or ISP |
| 2 | Static route disabled | HQ: `/ip route disable [find dst-address="192.168.20.0/24"]` | PC1 → PC2 fails; HQ sends BRANCH traffic to the ISP |
| 3 | Allow rule below the drop | HQ: `/ip firewall filter move [find comment="Drop other new forward"] destination=[find comment="LAB06-Allow-Branch-to-HQ"]` (puts the drop above the allow rule) | PC1 → PC2 works, PC2 → PC1 times out |
| 4 | NAT exemption disabled | HQ: `/ip firewall nat disable [find comment="LAB06-No-NAT-HQ-to-Branch"]` | Ping still works, but the sniffer shows source `192.168.100.254` |
| 5 | DHCP pool too small | HQ: `/ip pool set [find name=LAN-POOL] ranges=192.168.10.10-192.168.10.10` then release PC1's lease | PC1 stays on `0.0.0.0` or keeps an old lease |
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
- [ ] Wireshark shows the original source `192.168.10.100` toward BRANCH.
- [ ] Firewall drops are logged to disk.
- [ ] All six faults diagnosed and written up with the template.
- [ ] README updated with results and status changed to Completed.

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-11](../LAB-11%20PPPoE%20and%20Tunnels/) · Next: [LAB-13](../LAB-13%20Wireless%20with%20hAP%20lite/)
