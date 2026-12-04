# LAB-12 — Network Tools and Troubleshooting

**Status:** Completed (tool steps 1–12 and six break-fix faults on 2026-12-03; e-mail on the hAP lite on 2026-12-05) · **Evidence:** `recorded`; Speed Test is theory only
**Platform:** GNS3, MikroTik CHR (RouterOS 7), VPCS, WinBox, Wireshark; step 13 on a real hAP lite (RouterOS 7.25.2) with Gmail
**Skills (MTCNA Module 9):** Netwatch, ping and MAC ping, traceroute, Profiler, IP Scan, traffic monitor, resources, Torch, graphs, SNMP and MIB, packet sniffer, logging, history, supout.rif, readable configuration, e-mail; plus structured break-fix diagnosis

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
- **autosupout.rif** is written by RouterOS on its own when its software fails (watchdog setting `automatic-supout`, default `yes`); the previous one is renamed `autosupout.old.rif`. Nothing failed in this lab, so none was created.
- **Supout.rif viewer**: in a MikroTik account on mikrotik.com, the viewer opens a supout file so its contents can be read. It was not used here.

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

### 13. E-mail on the hAP lite, Speed Test (theory)

**Tools → E-mail** sends mail through a mail server, for example an alert from Netwatch. It needs a real mail server on the Internet, which the GNS3 lab cannot reach, so this step runs on a real **hAP lite** (RB941-2nD, RouterOS 7.25.2) with home Internet on `ether1` and the laptop on the LAN (`192.168.88.254`). All results are `recorded` from the run on 2026-12-05.

Terms used in this step:

| Term | Plain meaning |
|---|---|
| **SMTP** | The protocol for sending mail. Gmail's SMTP server is `smtp.gmail.com`, port `587`. |
| **STARTTLS** | Starts the mail connection in plain text, then switches it to encryption before the login. |
| **App Password** | A 16-letter password Google makes for one device, so the router never holds the real account password. It needs 2-Step Verification and can be deleted at any time. |
| **Device-mode** | A safety lock on MikroTik home routers. Mode `home` switches off risky features, `email` among them. Changing it needs a power cut or a button press within 5 minutes, so a remote attacker cannot do it. |

#### 13a. Unlock e-mail in device-mode

Device-mode has no WinBox window, so this part uses **New Terminal**.

```routeros
/system device-mode update email=yes
```

![device-mode update email=yes, waiting for power off or reset within 5 minutes](<hAP lite - Device-Mode Update Email.png>)

The power was cut and restored within the 5 minutes. The mode stays `home`, with `email: yes`:

```routeros
/system device-mode print
```

![device-mode print: mode home, email yes](<hAP lite - Device-Mode Email.png>)

#### 13b. Mail server settings

WinBox: **Tools → E-mail**.

```routeros
/tool e-mail set server=smtp.gmail.com port=587 tls=starttls \
    from=<EMAIL> user=<EMAIL> password=<APP_PASSWORD>
```

The first sends failed (see the table below). The window shows the result of the last try in **Last Status**:

![E-mail settings: smtp.gmail.com, 587, start tls, Last Status Failed (address and password hidden)](<hAP lite - Email Settings Failed.png>)

#### 13c. Test message

WinBox: **Tools → E-mail → Send Email**. The window opens with its own server fields (`0.0.0.0`, TLS `no`), so every field was filled in:

```routeros
/tool e-mail send to=<EMAIL> subject="hAP lite test" body="Testing sir."
```

| Send Email, all fields filled | Received in Gmail |
|---|---|
| ![Send Email: smtp.gmail.com, 587, start tls, To, From and password hidden](<hAP lite - Send Email.png>) | ![Gmail: hAP lite test, sender hidden](<Gmail - Test Email.png>) |

#### 13d. Netwatch sends the alert

WinBox: **Tools → Netwatch → New**: host `192.168.88.254` (the laptop), type `icmp`, interval `00:00:10`, and an e-mail command in the **Up** and **Down** tabs.

```routeros
/tool netwatch add host=192.168.88.254 type=icmp interval=10s \
    down-script="/tool e-mail send to=\"<EMAIL>\" subject=\"Netwatch: laptop down\" body=\"Laptop not responding to ping\"" \
    up-script="/tool e-mail send to=\"<EMAIL>\" subject=\"Netwatch: laptop up\" body=\"The laptop responds to a ping\""
```

| Host | On Up | On Down |
|---|---|---|
| ![Netwatch host 192.168.88.254, type icmp, interval 10 s](<hAP lite - Netwatch Host.png>) | ![On Up: e-mail send, subject Netwatch: laptop up (address hidden)](<hAP lite - Netwatch On Up.png>) | ![On Down: e-mail send, subject Netwatch: laptop down (address hidden)](<hAP lite - Netwatch On Down.png>) |

The host went `up` at once, and the **On Up** mail arrived:

| Netwatch status | "up" mail |
|---|---|
| ![Netwatch 192.168.88.254 up since 01:29:29](<hAP lite - Netwatch Up.png>) | ![Gmail: Netwatch: laptop up](<Gmail - Netwatch Up.png>) |

Test: the laptop was taken off the LAN for about a minute, then plugged back in. The log shows each Netwatch event followed by the mail it sent:

![Log: netwatch event down, e-mail sent Netwatch: laptop down; event up, e-mail sent Netwatch: laptop up (address hidden)](<hAP lite - Log Netwatch Email.png>)

![Gmail: Netwatch: laptop down, Laptop not responding to ping](<Gmail - Netwatch Down.png>)

#### 13e. Clean up

As in the other labs, the test Netwatch stays in the export **disabled**, not removed. The App Password was cleared from the router before the export, so it is in neither the export nor the backup; **Last Status** still reads `Succeeded`. Then e-mail went back off in device-mode (activated by a power cut), and the App Password should then be deleted in the Google account (not part of the record).

```routeros
/tool netwatch disable [find host=192.168.88.254]
/tool e-mail set password=""
/export file=LAB-12-hAP
/system backup save name=LAB-12-hAP
/system device-mode update email=no
```

| Netwatch disabled | Password cleared |
|---|---|
| ![Netwatch entry with flag X (disabled)](<hAP lite - Netwatch Disabled.png>) | ![E-mail settings: password empty, Last Status Succeeded](<hAP lite - Email Settings Password Cleared.png>) |

| Export and backup | E-mail off again |
|---|---|
| ![Terminal: export and backup LAB-12-hAP](<hAP lite - Backup & Export.png>) | ![device-mode update email=no, waiting for power off](<hAP lite - Device-Mode Email Off.png>) |

#### E-mail troubleshooting

| Symptom | Cause | Solution |
|---|---|---|
| Send Email opened with Server `0.0.0.0`, TLS `no`, no user | The Send Email window has its own server fields | Fill every field in that window, or send from a script, which uses **Tools → E-mail** |
| `timeout occured` | Not isolated; the To field was also empty at that moment | Retried with all fields filled; it worked |
| `recipient address required` | The **To** list was empty | Add the address with the **+** next to To |
| **Last Status** `Failed` | Not isolated; it came from the failed tries above | The next complete send changed it to `Succeeded` |
| No "down" mail after the first cable test | Not isolated | A second test, with the laptop off the LAN for about a minute, sent it |

![Send Email window with its default fields: server 0.0.0.0, TLS no](<hAP lite - Send Email Defaults.png>)

| `timeout occured` | `recipient address required` |
|---|---|
| ![Send Email: timeout occured, To empty](<hAP lite - Send Email Timeout.png>) | ![Send Email: recipient address required](<hAP lite - Send Email No Recipient.png>) |

**Speed Test (theory).** **Tools → Speed Test** measures delay and throughput to another RouterOS device that runs the bandwidth-test server. It was not run: the lab has only one real MikroTik router, the GNS3 routers cannot reach it, and device-mode `home` also switches off `bandwidth-test`.

## 🛠️ Break-fix

Six faults were injected on HQ **one at a time**, each diagnosed with the tools above and undone before the next one. All results are `recorded` from the lab run on 2026-12-03.

| # | Fault | Inject (HQ) |
|---|---|---|
| 1 | Wrong DHCP gateway option | `/ip dhcp-server network set [find address="192.168.10.0/24"] gateway=192.168.10.254` |
| 2 | Static route disabled | `/ip route disable [find dst-address="192.168.20.0/24"]` |
| 3 | Drop rule above the allow rule | `/ip firewall filter move [find comment="Drop other new forward"] destination=[find comment="LAB06-Allow-Branch-to-HQ"]` |
| 4 | NAT exemption disabled | `/ip firewall nat disable [find comment="LAB06-No-NAT-HQ-to-Branch"]` |
| 5 | DHCP server off | `/ip dhcp-server disable DHCP-LAN` |
| 6 | DHCP client on the wrong port | `/ip dhcp-client set [find interface=ether3] interface=ether4` |

Each fault is written up as **Symptom** (what the user sees), **Evidence** (what the tools showed), **Cause** (the one wrong setting), **Fix** and **Verify**.

### Baseline

Before any fault, PC1 reaches PC2 in two router hops: HQ, then BRANCH. `-P 1` makes VPCS trace with ICMP (its default UDP trace is dropped by the BRANCH firewall).

```text
PC1> trace 192.168.20.100 -P 1
```

![Trace: 192.168.10.1, 192.168.100.253, 192.168.20.100](<PC1 - Trace PC2 Baseline.png>)

### Fault 1: wrong DHCP gateway

```routeros
/ip dhcp-server network set [find address="192.168.10.0/24"] gateway=192.168.10.254
```

| Fault | PC1 renews its lease |
|---|---|
| ![DHCP network gateway 192.168.10.254](<HQ - Fault 1 DHCP Gateway 254.png>) | ![ip dhcp: GW 192.168.10.254](<PC1 - Fault 1 DHCP Lease.png>) |

![PC1 pings 192.168.10.1 5/5; ping to PC2: host 192.168.10.254 not reachable](<PC1 - Fault 1 Ping.png>)

- **Symptom:** PC1 pings its own router `192.168.10.1` but cannot reach PC2.
- **Evidence:** `show ip` on PC1 lists gateway `192.168.10.254`; VPCS answers `host (192.168.10.254) not reachable`, because no device owns that address.
- **Cause:** the DHCP network hands out the wrong gateway.
- **Fix:** set the gateway back to `192.168.10.1`, then `ip dhcp` on PC1.
- **Verify:** PC1 gets `192.168.10.99`, gateway `192.168.10.1`.

| Gateway restored | PC1 renewed |
|---|---|
| ![DHCP network gateway 192.168.10.1](<HQ - Fault 1 DHCP Gateway Restored.png>) | ![ip dhcp: 192.168.10.99 GW 192.168.10.1](<PC1 - Fault 1 DHCP Renewed.png>) |

### Fault 2: static route disabled

```routeros
/ip route disable [find dst-address="192.168.20.0/24"]
```

| Route disabled | Trace now goes through the ISP |
|---|---|
| ![Route 192.168.20.0/24 via 192.168.100.253 flagged XS](<HQ - Fault 2 Route Disabled.png>) | ![Trace: 192.168.10.1, * * *, 192.168.100.253, 192.168.20.100](<PC1 - Fault 2 Trace Via ISP.png>) |

- **Symptom:** none for the user: PC1 → PC2 still answered 5/5. The guide expected a failure.
- **Evidence:** the trace gained a hop: HQ, then `* * *` (the ISP, which has no route back to PC1 and stays silent), then BRANCH `.253`, then PC2.
- **Cause:** with its route to `192.168.20.0/24` disabled, HQ sends the traffic down the default route to the ISP. The ISP still has the `To BRANCH LAN` route from LAB-11 part D, so it delivers the traffic. A detour, not an outage.
- **Fix:** enable the route.
- **Verify:** the route is active again (`AS`).

![Route 192.168.20.0/24 enabled again](<HQ - Fault 2 Route Enabled.png>)

### Fault 3: drop rule above the allow rule

```routeros
/ip firewall filter move [find comment="Drop other new forward"] destination=[find comment="LAB06-Allow-Branch-to-HQ"]
```

![Drop other new forward moved to position 7, above LAB06-Allow-Branch-to-HQ](<HQ - Fault 3 Drop Above Allow.png>)

| PC1 → PC2 | PC2 → PC1 |
|---|---|
| ![PC1 ping PC2 5/5](<PC1 - Fault 3 Ping PC2.png>) | ![PC2 ping PC1 timeout 5/5](<PC2 - Fault 3 Ping PC1.png>) |

- **Symptom:** PC1 reaches PC2, but PC2 cannot reach PC1.
- **Evidence:** the filter list shows the drop rule above `LAB06-Allow-Branch-to-HQ`.
- **Cause:** rules are checked top to bottom and the first match wins. New connections from BRANCH now hit the drop first. PC1's own connections still pass, and their replies match the `established` rule.
- **Fix:** move the drop rule back to the bottom of the forward chain.
- **Verify:** the order is restored (drop at position 10).

![Rule order restored, drop rule last](<HQ - Fault 3 Rule Order Restored.png>)

### Fault 4: NAT exemption disabled

```routeros
/ip firewall nat disable [find comment="LAB06-No-NAT-HQ-to-Branch"]
```

| Exemption disabled | PC1 → PC2 |
|---|---|
| ![LAB06-No-NAT-HQ-to-Branch flagged X](<HQ - Fault 4 NAT Exemption Disabled.png>) | ![PC1 ping PC2 timeout 5/5](<PC1 - Fault 4 Ping PC2.png>) |

![Torch on ether3: 192.168.20.100 and 192.168.100.254](<HQ - Fault 4 Torch.png>)

- **Symptom:** PC1 → PC2 times out.
- **Evidence:** Torch on `ether3` shows the flow between PC2 and `192.168.100.254`, HQ's own WAN address, not PC1's `192.168.10.100`.
- **Cause:** without the exemption, the masquerade rule rewrites PC1's address to HQ's WAN address. BRANCH and PC2 no longer see PC1. Where the packets were finally dropped was not captured.
- **Fix:** enable the exemption rule (`/ip firewall nat enable [find comment="LAB06-No-NAT-HQ-to-Branch"]`). The fix was not screenshotted; the PC1 → PC2 pings in faults 5 and 6 show it worked.

### Fault 5: DHCP server off

```routeros
/ip dhcp-server disable DHCP-LAN
```

| Server disabled | PC1 asks for a lease |
|---|---|
| ![DHCP-LAN flagged X](<HQ - Fault 5 DHCP Server Disabled.png>) | ![ip dhcp: DDD, Can't find dhcp server](<PC1 - Fault 5 DHCP.png>) |

![PC1 ping PC2 timeout 5/5](<PC1 - Fault 5 Ping PC2.png>)

- **Symptom:** PC1 gets no address and reaches nothing.
- **Evidence:** VPCS sends `D` (Discover) three times and reports `Can't find dhcp server`. No `O` (Offer) comes back.
- **Cause:** the DHCP server is disabled. A PC that kept its old lease would keep working until the lease ran out; PC1 asked again and lost its address.
- **Fix:** `/ip dhcp-server enable DHCP-LAN` (not screenshotted), then `ip dhcp` on PC1.
- **Verify:** `DDORA` (Discover, Offer, Request, Ack) gives `192.168.10.98`, gateway `192.168.10.1`, and PC1 → PC2 answers 5/5.

![ip dhcp DDORA 192.168.10.98; ping PC2 5/5](<PC1 - Fault 5 DHCP Renewed.png>)

### Fault 6: DHCP client on the wrong port

```routeros
/ip dhcp-client set [find interface=ether3] interface=ether4
```

| Client moved to ether4 | Client error |
|---|---|
| ![DHCP client interface ether4](<HQ - Fault 6 DHCP Client ether4.png>) | ![DHCP client can not run on slave or passthrough interface, searching](<HQ - Fault 6 DHCP Client Error.png>) |

| HQ addresses | PC1 tests |
|---|---|
| ![Addresses without 192.168.100.254](<HQ - Fault 6 Addresses.png>) | ![PC1 ping 10.10.10.1 5/5, ping PC2 5/5](<PC1 - Fault 6 Ping.png>) |

- **Symptom:** none for PC1 at first: it still reached `10.10.10.1` (the PPPoE gateway) and PC2, 5/5 each.
- **Evidence:** the DHCP client shows `DHCP client can not run on slave or passthrough interface!` and stays `searching...`. HQ's WAN address `192.168.100.254` is gone from **IP → Addresses**.
- **Cause:** `ether4` is a port of `bridge-lan` (LAB-07), so a DHCP client cannot run on it, and `ether3` lost its address. The Internet path kept working because PPPoE runs directly over `ether3` and needs no IP address there. PC2 most likely still answered because traffic took the PPPoE path through the ISP and BRANCH still had `.254`'s MAC address in its ARP table; this was not checked. BRANCH would lose HQ once that ARP entry expired.
- **Fix:** set the DHCP client back to `ether3`.
- **Verify:** the client is `bound` on `ether3` and `192.168.100.254/24` is back.

| Client back on ether3 | Address back |
|---|---|
| ![DHCP client ether3 bound](<HQ - Fault 6 DHCP Client Restored.png>) | ![Addresses with 192.168.100.254/24 on ether3](<HQ - Fault 6 Addresses Restored.png>) |

### Break-fix results

| # | Fault | Symptom seen | Found with |
|---|---|---|---|
| 1 | Wrong DHCP gateway | PC1 reaches its router only | `show ip`, ping |
| 2 | Route disabled | No outage; traffic detours through the ISP | trace |
| 3 | Drop above allow | One-way: PC2 → PC1 fails | ping both ways, filter order |
| 4 | NAT exemption off | PC1 → PC2 fails | Torch on `ether3` |
| 5 | DHCP server off | PC1 gets no address | `ip dhcp` |
| 6 | DHCP client on ether4 | No outage at first; WAN address gone | DHCP client status, addresses |

## 💾 Backup and export

```routeros
/export file=LAB-12-HQ
/system backup save name=LAB-12-HQ
/export file=LAB-12-ISP
/system backup save name=LAB-12-ISP
/export file=LAB-12-BRANCH
/system backup save name=LAB-12-BRANCH
```

| HQ | ISP | BRANCH |
|---|---|---|
| ![HQ export and backup](<HQ - Backup & Export.png>) | ![ISP export and backup](<ISP - Backup & Export.png>) | ![BRANCH export and backup](<BRANCH - Backup & Export.png>) |

## ⚠️ Limitations

- Speed Test was not run: it needs a second reachable RouterOS device, and device-mode `home` blocks it on the hAP lite.
- E-mail was tested with one Gmail account as both sender and receiver.
- The fix steps of faults 4 and 5 were not screenshotted; later tests show they worked.
- In fault 6, why PC2 stayed reachable was reasoned out, not checked in BRANCH's ARP table.

## 💡 Lessons learned

- A backup path can hide a fault: with the route off, traffic quietly took the ISP path (fault 2).
- Test both directions; a firewall order fault can break only one (fault 3).
- `ip dhcp` and `show ip` on the client find DHCP faults fast (faults 1 and 5).
- Torch shows the real addresses on the wire, which exposes NAT mistakes (fault 4).
- A fault that breaks nothing at once can still be serious; read the error messages (fault 6).
- On a home router, device-mode can block a tool completely; check `/system device-mode print` before blaming the settings.
- Clear passwords from the router before an export or backup leaves it.

## 📖 Glossary

| Term | Meaning |
|---|---|
| **autosupout.rif** | A supout file RouterOS writes on its own after a software failure. |
| **Break-fix** | Breaking one setting on purpose, then finding and repairing it. |
| **Netwatch** | Pings a host on a timer and runs a script when it goes down or up. |
| **Torch** | Live view of the traffic on one interface. |
| **Packet sniffer / Wireshark** | Records packets / a program that opens and reads them. |
| **SNMP** | A protocol monitoring systems use to read a router's counters. |
| **Trace (traceroute)** | Lists the routers on the way to a destination. |
| **DHCP, lease, DDORA** | Automatic addressing / an address on loan / Discover, Offer, Request, Ack. |
| **Gateway** | The router a device sends traffic to when the target is not on its own network. |
| **NAT exemption** | A rule that stops masquerade for traffic between the two offices. |
| **Masquerade** | Rewrites a LAN address to the router's WAN address. |
| **ARP table** | The list linking IP addresses to MAC (hardware) addresses. |
| **Bridge port** | An interface that is part of a bridge; it cannot have its own DHCP client. |
| **Export / backup** | A readable text copy / a binary copy of the configuration. |
| **SMTP / STARTTLS** | The mail-sending protocol / switching that connection to encryption. |
| **App Password** | A per-device Google password that can be deleted without changing the real one. |
| **Device-mode** | A lock on MikroTik home routers that turns risky features off until someone with physical access allows them. |
| **hAP lite** | A small MikroTik home router with Wi-Fi (model RB941-2nD). |
| **ICMP** | The protocol ping uses; Netwatch type `icmp` pings the host. |

## 🗂️ Files

| File | Content |
|---|---|
| [LAB-12-HQ.rsc](LAB-12-HQ.rsc) | CHR-HQ-1 export with Netwatch, SNMP, disk logging, graphing and sniffer settings |
| [LAB-12-BRANCH.rsc](LAB-12-BRANCH.rsc) | CHR-BRANCH-1 export |
| [LAB-12-ISP.rsc](LAB-12-ISP.rsc) | CHR-ISP-1 export |
| [LAB-12-hAP.rsc](LAB-12-hAP.rsc) | hAP lite export with the e-mail settings (no password) and the disabled Netwatch |
| [lab12.pcapng](lab12.pcapng) | Sniffer capture opened in Wireshark |
| `*.png` | Configuration and test screenshots (e-mail addresses and the App Password hidden) |

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-11](../LAB-11%20PPPoE%20and%20Tunnels/) · Next: [LAB-13](../LAB-13%20Wireless%20with%20hAP%20lite/)
