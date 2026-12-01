# LAB-10 — Advanced Firewall and Port Forwarding

**Cleaner firewall rules with named groups, a temporary block list, logging, and the three ways RouterOS rewrites addresses.**

**Status:** Completed · **Tested on:** GNS3 2.2.61, MikroTik CHR RouterOS 7.21.5 (long-term), VPCS, WinBox 4 · **Evidence:** recorded (2026-12-02)
**Skills:** interface lists, address lists, address-list timeout, firewall logging, src-nat vs masquerade, dst-nat, redirect, FastTrack

![Lab network: ISP, HQ with PC1 and PC3, BRANCH with PC2](<../LAB-08 RouterOS Management and Backup/Topology.png>)

## 📝 Plain summary

A firewall decides which traffic may pass; NAT rewrites the addresses on the way. This lab tidies the head-office firewall so its rules refer to named groups instead of single ports and addresses, blocks one PC for ten minutes, records rejected traffic in the log, and shows the three ways the router can rewrite addresses: change the sender, forward incoming traffic to a PC inside, and answer a request itself.

| Step | What was done | Result |
|---|---|---|
| 1 | Grouped ports into named lists `LAN` and `WAN` | Rules use the lists; PC1 still reaches the ISP and resolves names |
| 2 | Put the management network into an address list | WinBox stays connected through the list-based rule |
| 3 | Blocked PC1 for 10 minutes | Ping to the ISP 5/5 lost, ping to the gateway 5/5 answered |
| 4 | Logged dropped traffic to the router | `DROP-IN` entries for pings from the ISP |
| 5 | Replaced masquerade with a fixed src-nat | PC1 reaches the ISP; connections marked as source-NAT |
| 6 | Forwarded pings to the HQ WAN address on to PC1 (dst-nat) | ISP gets replies from PC1, TTL 63 |
| 7 | Forced all LAN DNS queries to the router (redirect) | PC1 set to DNS `8.8.8.8` still resolves `isp.lab` |
| 8 | Tried FastTrack | TCP connections marked fasttracked (`F`) |

## 🗺️ Topology

Same network as LAB-08. Only HQ, the ISP and PC1 take part; BRANCH, PC2 and PC3 may be off.

| Device | Interface | Address | Role |
|---|---|---|---|
| CHR-ISP-1 | `ether2` | `192.168.100.1/24` | Provider side of the WAN |
| CHR-HQ-1 | `ether1` | `192.168.56.108/24` | Management |
| CHR-HQ-1 | `bridge-lan` | `192.168.10.1/24` | LAN gateway (`ether2` + `ether4`) |
| CHR-HQ-1 | `ether3` | `192.168.100.254/24` (reserved DHCP lease) | WAN |
| PC1 | Ethernet | DHCP `192.168.10.100/24` | LAN client |

## 📚 Theory

### Firewall filter and chains

The **firewall filter** reads rules from top to bottom; the first rule that matches decides. **`input`** holds traffic to the router itself, **`forward`** traffic passing through it. Each chain on HQ ends with a rule that drops every other new connection.

### Interface lists

An **interface list** is a named group of interfaces. A rule that says "in-interface-list `LAN`" keeps working when a port is added to the LAN or renamed, as happened in LAB-07 when `ether2` became part of `bridge-lan`.

### Address lists and timeout

An **address list** is a named group of IP addresses. Rules match the list, so adding an administrator or blocking a device means editing the list, not the rule. An entry can have a **timeout**: it removes itself when the time runs out (flag `D`, dynamic).

### Firewall logging

A rule with **Log** writes a line for every packet it matches, starting with a chosen **log prefix**. Logging the final drop rule shows who is being refused.

### NAT: changing addresses

**NAT** (Network Address Translation) rewrites addresses in packets. RouterOS has two NAT chains:

| Chain | Changes | Actions used here |
|---|---|---|
| `srcnat` | The **sender** (source) address, on the way out | `masquerade`, `src-nat` |
| `dstnat` | The **destination** address, on the way in | `dst-nat`, `redirect` |

- **masquerade** uses whatever address the outgoing interface has at that moment; it suits a WAN address from DHCP.
- **src-nat** writes one fixed address; it suits a WAN address that never changes.
- **dst-nat** sends traffic that arrives for the router to a device inside the LAN. Port forwarding (for example a web server) works this way.
- **redirect** is dst-nat to the router itself, used here to make the router answer every DNS query from the LAN.

### Connection NAT state

The firewall knows whether a connection was changed by NAT. **`connection-nat-state=dstnat`** matches connections that dst-nat forwarded, so one accept rule lets all forwarded traffic through the `forward` chain.

### Connection tracking flags

**IP → Firewall → Connections** lists the connections the router tracks. Flags used here: `S` seen reply, `A` assured, `C` confirmed, `s` source-NAT applied, `F` fasttracked.

### FastTrack and Fast Path

**FastTrack** marks established connections so their packets skip most of the firewall, NAT and queue processing (the **Fast Path**). It saves processor time, but simple queues and later filter rules no longer see those packets. When a FastTrack rule exists, RouterOS adds a dynamic rule at the top of the list that only counts fasttracked packets.

## 🚀 Rebuild and verify

> Steps and expected results are `traced` from the recorded lab run below; they were not re-run while writing this page.

**You need:** the LAB-09 setup, WinBox on HQ with **Safe Mode** on, and PC1 with a DHCP lease.

1. Create the `LAN` and `WAN` lists and switch the LAN-to-WAN and DNS rules to them (steps 1–2).
   ✅ PC1 pings `192.168.100.1` and resolves `isp.lab`.
2. Add `192.168.10.100` to `BLOCKED` with a 10-minute timeout (step 4).
   ✅ PC1 → ISP times out; PC1 → `192.168.10.1` answers.
3. From the ISP, `/ping 192.168.100.254 count=3` (step 5).
   ✅ HQ's log shows three `DROP-IN` lines with `in:ether3`.
4. Enable the dst-nat test rule and ping `192.168.100.254` from the ISP (step 7).
   ✅ Replies with `ttl=63`.
5. On PC1, `ip dns 8.8.8.8` then `ping isp.lab` (step 8).
   ✅ `isp.lab resolved to 192.168.100.1`.

**Reset:** disable the test rules (`src-nat test`, `dst-nat test to PC1`, `FastTrack`), keep masquerade enabled, and run `ip dhcp` on PC1.

## 🔧 Configuration

The configuration was done in WinBox on HQ with Safe Mode on. Each step lists the WinBox path, the equivalent CLI, and a screenshot of the result.

### 1. Interface lists

WinBox: **Interfaces → Interface List → Lists → New** (`LAN`, `WAN`), then **Interface List → New** for each member.

```routeros
/interface list add name=LAN
/interface list add name=WAN
/interface list member add list=LAN interface=bridge-lan
/interface list member add list=WAN interface=ether3
```

| Lists | Members |
|---|---|
| ![Interface lists LAN, MGMT and WAN](<HQ - Interface Lists.png>) | ![Members: WAN ether3, MGMT ether1, LAN bridge-lan](<HQ - Interface List Members.png>) |

### 2. Rules that use the lists

```routeros
/ip firewall filter set [find comment="LAN to WAN"] !src-address !out-interface \
    in-interface-list=LAN out-interface-list=WAN
/ip firewall filter set [find comment~"Allow LAN DNS"] !in-interface in-interface-list=LAN
```

| `LAN to WAN` with interface lists | LAN DNS rule with `LAN` list |
|---|---|
| ![LAN to WAN rule with In LAN and Out WAN lists](<HQ - Firewall LAN to WAN Lists.png>) | ![DNS rule matching In. Interface List LAN](<HQ - Firewall DNS Rule Interface List.png>) |

```text
PC1> ping 192.168.100.1
PC1> ping isp.lab
```

![PC1 reaches the ISP and resolves isp.lab, 5 of 5 each](<PC1 - Ping After Interface Lists.png>)

### 3. Management address list

```routeros
/ip firewall address-list add list=MGMT-HOST address=192.168.56.0/24
/ip firewall filter set [find chain=input src-address=192.168.56.0/24] \
    !src-address src-address-list=MGMT-HOST comment=Management
```

| Address list | Management rule |
|---|---|
| ![MGMT-HOST holding 192.168.56.0/24](<HQ - Address List MGMT-HOST.png>) | ![Input rule Management matching Src. Address List MGMT-HOST](<HQ - Firewall Management Address List.png>) |

### 4. Block one PC for 10 minutes

The drop rule sits **above** `LAN to WAN`, so blocked hosts are dropped before they could be accepted.

```routeros
/ip firewall filter add chain=forward action=drop src-address-list=BLOCKED \
    comment="Drop blocked hosts" place-before=[find comment="LAN to WAN"]
/ip firewall address-list add list=BLOCKED address=192.168.10.100 timeout=10m
```

| Drop rule | Rule order |
|---|---|
| ![Forward drop rule for Src. Address List BLOCKED](<HQ - Firewall Drop Blocked Hosts.png>) | ![Drop blocked hosts placed above LAN to WAN](<HQ - Firewall Rule Order Blocked.png>) |

| Entry with timeout | Both lists |
|---|---|
| ![BLOCKED 192.168.10.100 with timeout 00:09:59, dynamic](<HQ - Address List BLOCKED Timeout.png>) | ![Address lists BLOCKED and MGMT-HOST](<HQ - Address Lists.png>) |

```text
PC1> ping 192.168.100.1
PC1> ping 192.168.10.1
```

![PC1: ISP 5 of 5 timeout, gateway 5 of 5 replies](<PC1 - Blocked Ping.png>)

After the timeout only `MGMT-HOST` remains:

![Address lists after the timeout, only MGMT-HOST](<HQ - Address Lists After Timeout.png>)

### 5. Log dropped input

```routeros
/ip firewall filter set [find comment="Drop other new input"] log=yes log-prefix=DROP-IN
```

![Drop other new input with Log and prefix DROP-IN](<HQ - Firewall Log DROP-IN.png>)

From the ISP, pings to HQ's WAN address are dropped and logged:

```routeros
/ping 192.168.100.254 count=3
/log print where message~"DROP-IN"
```

| ISP: 3 of 3 lost | HQ log |
|---|---|
| ![ISP ping to 192.168.100.254, 100% loss](<ISP - Ping HQ WAN Dropped.png>) | ![Log lines DROP-IN input: in:ether3](<HQ - Log DROP-IN.png>) |

### 6. src-nat instead of masquerade

Masquerade is disabled and a fixed src-nat to `192.168.100.254` takes its place for the test.

```routeros
/ip firewall nat disable [find action=masquerade]
/ip firewall nat add chain=srcnat action=src-nat out-interface-list=WAN \
    to-addresses=192.168.100.254 comment="src-nat test"
```

| src-nat action | NAT table during the test |
|---|---|
| ![src-nat to 192.168.100.254](<HQ - NAT src-nat Action.png>) | ![Masquerade disabled, src-nat test enabled](<HQ - NAT src-nat Enabled.png>) |

```text
PC1> ping 192.168.100.1
```

| PC1: 5 of 5 | Connections: PC1's pings flagged `s` (source-NAT) |
|---|---|
| ![PC1 ping to the ISP, 5 of 5](<PC1 - Ping With src-nat.png>) | ![Connections with SCs flags for 192.168.10.100](<HQ - Connections src-nat.png>) |

Afterwards the test rule is disabled and masquerade comes back, now matching the `WAN` list:

```routeros
/ip firewall nat disable [find comment="src-nat test"]
/ip firewall nat enable [find action=masquerade]
/ip firewall nat set [find action=masquerade] !out-interface out-interface-list=WAN
```

| Masquerade with `WAN` list | NAT table restored |
|---|---|
| ![Masquerade using Out. Interface List WAN](<HQ - NAT Masquerade Interface List.png>) | ![Masquerade enabled, test rules disabled](<HQ - NAT Restored.png>) |

### 7. dst-nat: forward pings to PC1

VPCS answers only ping, so ICMP is forwarded. A real port forward names a protocol and port instead, for example `protocol=tcp dst-port=8080 to-ports=80`.

```routeros
/ip firewall nat add chain=dstnat action=dst-nat in-interface-list=WAN dst-address=192.168.100.254 \
    protocol=icmp to-addresses=192.168.10.100 comment="dst-nat test to PC1"
/ip firewall filter add chain=forward action=accept connection-state=new \
    connection-nat-state=dstnat in-interface-list=WAN comment="Allow dst-nat" \
    place-before=[find comment="Drop other new forward"]
```

| dst-nat rule | dst-nat action |
|---|---|
| ![dst-nat matching Dst 192.168.100.254, icmp, In WAN list](<HQ - NAT dst-nat Rule.png>) | ![To Addresses 192.168.10.100](<HQ - NAT dst-nat Action.png>) |

| Forward accept for dst-nat | Rule order |
|---|---|
| ![Allow dst-nat with Connection NAT State dstnat](<HQ - Firewall Allow dst-nat.png>) | ![Allow dst-nat above Drop other new forward](<HQ - Firewall Rule Order dst-nat.png>) |

The same ping that HQ dropped in step 5 is now answered by PC1, one hop further away (`ttl=63`):

![ISP ping to 192.168.100.254: 15 of 18 replies, TTL 63](<ISP - Ping dst-nat to PC1.png>)

### 8. redirect: force LAN DNS to the router

```routeros
/ip firewall nat add chain=dstnat action=redirect in-interface-list=LAN protocol=udp \
    dst-port=53 to-ports=53 comment="Force LAN DNS"
```

| redirect rule | redirect action |
|---|---|
| ![Force LAN DNS: dstnat, udp 53, In LAN list](<HQ - NAT Redirect DNS.png>) | ![Action redirect to port 53](<HQ - NAT Redirect Action.png>) |

![NAT table with the redirect rule](<HQ - NAT Rules.png>)

```text
PC1> ip dns 8.8.8.8
PC1> ping isp.lab
```

![PC1 with DNS 8.8.8.8 still resolves isp.lab](<PC1 - DNS Redirect.png>)

### 9. FastTrack

```routeros
/ip firewall filter add chain=forward action=fasttrack-connection \
    connection-state=established,related comment=FastTrack \
    place-before=[find comment="Accept established forward"]
```

| FastTrack action | Rule list with the dynamic counter rule |
|---|---|
| ![Action fasttrack connection](<HQ - Firewall FastTrack Action.png>) | ![FastTrack above Accept established forward, dummy rule at the top](<HQ - Firewall FastTrack Rule.png>) |

A TCP ping from PC1 to the ISP's DNS port creates TCP connections:

```text
PC1> ping 192.168.100.1 -P 6 -p 53
```

| PC1 TCP ping | Connections flagged `F` |
|---|---|
| ![TCP connect, send, close to port 53, five times](<PC1 - TCP Ping.png>) | ![Connections 192.168.10.100 to port 53 with flags SACFs](<HQ - Connections FastTrack.png>) |

After the test the FastTrack rule was disabled rather than removed, so anyone who imports the export can enable it and repeat the test straight away:

![FastTrack rule disabled](<HQ - Firewall FastTrack Disabled.png>)

### 10. Backup and export

The test rules (`src-nat test`, `dst-nat test to PC1`, `FastTrack`) stay in the export disabled, not deleted: whoever imports it can enable a rule and repeat that test without rebuilding it.

```routeros
/export file=LAB-10
/system backup save name=LAB-10
```

![HQ export and backup](<HQ - Backup & Export.png>)

## 📊 Results

All results are `recorded`: screenshots and exports from the lab run on 2026-12-02.

| Test | Result |
|---|---|
| PC1 → ISP and `isp.lab` with interface-list rules | 5/5 and 5/5 |
| WinBox through the `MGMT-HOST` rule | Session stayed connected |
| PC1 in `BLOCKED` | ISP 5/5 timeout, gateway 5/5 replies; entry expired after 10 minutes |
| ISP → HQ WAN ping, logged | 3/3 lost; `DROP-IN input: in:ether3` in the log |
| src-nat to `192.168.100.254` | PC1 → ISP 5/5; connections flagged `s` |
| dst-nat ICMP to PC1 | 15/18 replies, `ttl=63` (first three lost) |
| redirect DNS | PC1 with DNS `8.8.8.8` resolved `isp.lab` to `192.168.100.1` |
| FastTrack | TCP connections flagged `SACFs` |

## 🛠️ Troubleshooting

| Symptom | Cause | Solution |
|---|---|---|
| src-nat test: PC1's pings to the ISP timed out | PC1 was still in `BLOCKED` (10-minute timeout), so `Drop blocked hosts` dropped the traffic before NAT | Waited for the entry to expire, then repeated the test |
| First three dst-nat pings from the ISP were lost | Not isolated; the next 15 were answered | Repeat the ping; check the rule counters if loss continues |

![First src-nat attempt: PC1 pings timing out while still blocked](<HQ - Connections src-nat Blocked.png>)

## ⚠️ Limitations

- dst-nat was shown with ICMP because the VPCS clients run no TCP services; a real port forward to a server was not tested.
- FastTrack was tested with short TCP pings; its effect on throughput and on queues was not measured.
- The address list is named `MGMT-HOST` (the guide suggested `MGMT-HOSTS`).

## 💡 Lessons learned

- Rules written with interface and address lists survive port and address changes.
- Rule order matters: a forgotten block rule above can make a later test look broken.
- masquerade follows a changing WAN address; src-nat needs a fixed one.
- dst-nat needs two parts: the NAT rule and a forward rule that lets the translated connection in.
- redirect makes the router answer, whatever server the client asked for.

## 📖 Glossary

| Term | Meaning |
|---|---|
| **Router** | A device that connects networks and forwards traffic between them. |
| **HQ / ISP** | The head-office router / the router playing the Internet provider. |
| **LAN / WAN** | The office network / the link towards the provider. |
| **IP address, `/24`** | A device's address; `/24` means the first three numbers name the network. |
| **Port** | A number that identifies a service on a device, for example 53 for DNS. |
| **TCP / UDP / ICMP** | Protocols: TCP for connections, UDP for quick messages such as DNS, ICMP for ping. |
| **DNS** | Turns names such as `isp.lab` into IP addresses. |
| **Ping, TTL** | A test message; TTL drops by one at each router, so a lower TTL means a device further away. |
| **Firewall rule** | An allow or drop decision for matching traffic. |
| **NAT** | Rewriting the source or destination address of packets. |
| **Port forwarding** | Sending traffic that arrives at the router to a device inside the LAN. |
| **Log** | The router's record of events. |
| **Safe Mode** | Undoes all changes if the session to the router is lost. |
| **WinBox / CLI** | MikroTik's graphical tool / configuring by typing commands. |
| **VPCS** | A very small simulated PC in GNS3. |
| **Export / backup** | A readable text copy / a binary copy of the configuration. |

## 🗂️ Files

| File | Content |
|---|---|
| [LAB-10.rsc](LAB-10.rsc) | CHR-HQ-1 export with the test rules disabled |
| `*.png` | Configuration and test screenshots |

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-09](../LAB-09%20QoS%20and%20Bandwidth%20Management/) · Next: [LAB-11](../LAB-11%20PPPoE%20and%20Tunnels/)
