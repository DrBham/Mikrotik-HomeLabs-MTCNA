# LAB-10 — Advanced Firewall and Port Forwarding

**Status:** Planned — guide ready, not yet performed · **Evidence:** none yet; commands are `traced` from RouterOS documentation and earlier labs and have not been run
**Platform:** GNS3, MikroTik CHR (RouterOS 7), VPCS, WinBox
**Skills (MTCNA Module 6):** interface lists, address lists, firewall logging, src-nat vs masquerade, dst-nat, redirect, FastTrack and Fast Path

## 📝 Goal

Extend the HQ firewall from LAB-04/LAB-07 with the Module 6 topics that are still missing: rules written with **interface lists** and **address lists**, **logging**, the three NAT actions **src-nat**, **dst-nat** and **redirect**, and **FastTrack**. Only existing nodes are used: ISP, HQ, PC1 and PC3.

## 🗺️ Topology

None.

```text
CHR-ISP-1 192.168.100.1
      |
CHR-HQ-1 ether3 192.168.100.254 (WAN)
      |
bridge-lan 192.168.10.1/24 (LAN) ── PC1 192.168.10.100, PC3
```

> [!WARNING]
> Turn on **Safe Mode** before editing input rules. Step 2 changes the rule that keeps your management session alive.

## 🔧 Steps

### 1. Interface lists: LAN and WAN

An **interface list** is a named group of interfaces. Rules that use lists keep working when ports are added or renamed.

```routeros
/interface list add name=LAN
/interface list add name=WAN
/interface list member add list=LAN interface=bridge-lan
/interface list member add list=WAN interface=ether3
/ip firewall filter set [find comment="LAN to WAN"] !src-address !out-interface \
    in-interface-list=LAN out-interface-list=WAN
/ip firewall filter set [find comment~"Allow LAN DNS"] !in-interface in-interface-list=LAN
```

Expected: PC1 still reaches `192.168.100.1` and resolves `isp.lab`.

### 2. Management address list

```routeros
/ip firewall address-list add list=MGMT-HOSTS address=192.168.56.0/24 comment="Management network"
/ip firewall filter set [find chain=input src-address=192.168.56.0/24] \
    !src-address src-address-list=MGMT-HOSTS comment="Management"
```

Expected: WinBox stays connected; the rule shows `src-address-list=MGMT-HOSTS`.

### 3. Block one LAN host for 10 minutes

```routeros
/ip firewall filter add chain=forward action=drop src-address-list=BLOCKED \
    comment="Drop blocked hosts" place-before=[find comment="LAN to WAN"]
/ip firewall address-list add list=BLOCKED address=192.168.10.100 timeout=10m comment="PC1 test"
```

| Test from PC1 | Expected |
|---|---|
| `ping 192.168.100.1` | Timeout: forwarded traffic is dropped |
| `ping 192.168.10.1` | Replies: `input` chain, not affected |

The address-list entry counts down and disappears after 10 minutes; PC1 then reaches the ISP again.

### 4. Log dropped input

```routeros
/ip firewall filter set [find comment="Drop other new input"] log=yes log-prefix="DROP-IN"
```

Trigger from the ISP: `/ping 192.168.100.254 count=3`. HQ accepts ICMP only from the LAN.

```routeros
/log print where message~"DROP-IN"
```

Expected: three entries with `in:ether3` and source `192.168.100.1`.

### 5. src-nat vs masquerade

**Masquerade** uses whatever address the outgoing interface has. **src-nat** writes a fixed address. HQ's WAN address `192.168.100.254` is reserved on the ISP (LAB-06), so src-nat can be shown:

```routeros
/ip firewall nat disable [find action=masquerade]
/ip firewall nat add chain=srcnat action=src-nat out-interface-list=WAN \
    to-addresses=192.168.100.254 comment="src-nat test"
```

Test PC1 → `192.168.100.1`, check `/ip firewall connection print` (source translated to `.254`), then switch back:

```routeros
/ip firewall nat remove [find comment="src-nat test"]
/ip firewall nat enable [find action=masquerade]
/ip firewall nat set [find action=masquerade] !out-interface out-interface-list=WAN
```

Lesson to write down: masquerade suits a DHCP WAN; src-nat needs an address that never changes.

### 6. dst-nat: publish a LAN host

**dst-nat** rewrites the destination, so traffic sent to the router's WAN address reaches a host inside. The LAN hosts here are VPCS, which only answer ping, so ICMP is forwarded to PC1:

```routeros
/ip firewall nat add chain=dstnat action=dst-nat in-interface-list=WAN dst-address=192.168.100.254 \
    protocol=icmp to-addresses=192.168.10.100 comment="dst-nat test to PC1"
/ip firewall filter add chain=forward action=accept connection-state=new \
    connection-nat-state=dstnat in-interface-list=WAN comment="Allow dst-nat" \
    place-before=[find comment="Drop other new forward"]
```

Test from the ISP: `/ping 192.168.100.254`. Expected: replies arrive (HQ itself drops ICMP from the WAN, see step 4), with TTL one lower than a reply from HQ, because PC1 is one hop further. `/ip firewall nat print stats` shows the counter rising.

For a real service the rule names a protocol and port, for example `protocol=tcp dst-port=8080 to-ports=80`. Remove the ICMP test afterwards:

```routeros
/ip firewall nat remove [find comment="dst-nat test to PC1"]
```

### 7. redirect: force LAN DNS to the router

**redirect** is dst-nat to the router itself. Here every DNS query from the LAN is answered by HQ, even if a PC is set to another DNS server.

```routeros
/ip firewall nat add chain=dstnat action=redirect in-interface-list=LAN protocol=udp \
    dst-port=53 to-ports=53 comment="Force LAN DNS"
```

Test on PC1: `ip dns 8.8.8.8`, then `ping isp.lab`. Expected: the name still resolves to `192.168.100.1`, because HQ answers instead of 8.8.8.8.

### 8. FastTrack and Fast Path

**FastTrack** marks established connections so their packets skip most of the firewall, NAT checks and queues. That saves CPU but means simple queues no longer see those packets. **Fast Path** is the underlying shortcut that FastTrack uses; it only works when the traffic does not need the skipped features.

```routeros
/ip firewall filter add chain=forward action=fasttrack-connection hw-offload=no \
    connection-state=established,related comment="FastTrack" \
    place-before=[find comment="Accept established forward"]
/ip firewall filter print stats where comment="FastTrack"
```

Generate TCP traffic from PC1 (`ping 192.168.100.1 -P 6 -p 53`) and check the FastTrack counter and **IP → Firewall → Connections** (flag `F` for fasttracked). Write down whether to keep FastTrack on a router that also shapes traffic.

### 9. Export

```routeros
/export file=LAB-10
/system backup save name=LAB-10
```

## 📷 Evidence to capture

| File name | Shows |
|---|---|
| `HQ - Interface Lists.png` | LAN and WAN lists with members |
| `HQ - Address Lists.png` | MGMT-HOSTS and BLOCKED with timeout |
| `PC1 - Blocked.png` | Ping to ISP timing out, ping to gateway working |
| `HQ - Firewall Log.png` | DROP-IN log entries |
| `HQ - Connections src-nat.png` | Connection translated by src-nat |
| `ISP - Ping dst-nat.png` | Ping to HQ WAN answered by PC1 |
| `PC1 - DNS Redirect.png` | `ip dns 8.8.8.8` and `ping isp.lab` still resolving |
| `HQ - FastTrack.png` | FastTrack counter and fasttracked connections |
| `LAB-10.rsc` | Export |

## ✅ Done when

- [ ] LAN-to-WAN and DNS rules use interface lists.
- [ ] Management access uses the MGMT-HOSTS list; a BLOCKED host loses WAN access until the timeout.
- [ ] Dropped WAN input appears in the log.
- [ ] src-nat, dst-nat and redirect each shown working, then the test rules removed.
- [ ] FastTrack counter rising, keep/remove decision written down.
- [ ] README rewritten as a completed lab with theory and glossary.

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-09](../LAB-09%20QoS%20and%20Bandwidth%20Management/) · Next: [LAB-11](../LAB-11%20PPPoE%20and%20Tunnels/)
