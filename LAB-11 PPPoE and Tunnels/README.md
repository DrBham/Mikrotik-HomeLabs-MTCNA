# LAB-11 — PPPoE, VPN and Routing Choices

**Status:** Parts A, B and D completed (2026-12-02/03); part C planned on the hAP lite · **Evidence:** parts A, B, D `recorded`; part C `traced` and not yet run
**Platform:** GNS3, MikroTik CHR (RouterOS 7), WinBox, Windows VPN client; hAP lite with Internet for part C
**Skills:** MTCNA Module 8 (PPP, PPPoE, L2TP VPN, IP Cloud, Back to Home) and the Module 4 topics still missing (administrative distance, longest prefix match, ECMP)

## 📝 Plain summary

Many homes and offices reach their provider by logging in with a username and password, and staff working from home reach the office through a private tunnel. This lab builds both on the virtual network: the head-office router logs in to the provider with **PPPoE**, a laptop connects to the office with an encrypted **VPN**, and the head-office router is given several routes to the branch to show how it chooses between them.

| Part | What was done | Result |
|---|---|---|
| A | HQ logs in to the ISP with PPPoE | Connected; default route via the PPPoE link; wrong service name breaks it |
| B | A laptop connects to HQ with an L2TP/IPsec VPN | Laptop gets `10.20.20.20` and pings PC1 |
| C | IP Cloud and Back to Home on the hAP lite | Planned (needs real Internet) |
| D | Backup route, host route and two equal routes to BRANCH | The most specific route wins; PC2 stays reachable when the main route is off; two equal routes are both active |

## 🗺️ Topology

None for parts A and B. Part C uses the hAP lite on your home network.

```text
Laptop (Windows VPN client) ── 192.168.56.0/24 ── HQ ether1
HQ ether3 ── PPPoE ── ISP ether2 (PPPoE server)
```

## ✅ Part A — PPPoE (Module 8, done)

**PPPoE** (Point-to-Point Protocol over Ethernet) is how many providers connect customers: the customer router logs in with a username and password before it gets an address and a default route. The provider can then identify, bill and disconnect each customer. Its parts:

| Part | Holds |
|---|---|
| **PPP profile** | Shared settings: the provider's own address, the pool for customers, DNS |
| **PPP secret** | One customer's login: name, password, service, profile |
| **PPPoE server** | The service on the provider port, with a **service name** clients look for |
| **Active connections** | Customers that are logged in right now |

PPPoE adds an 8-byte header, so the link's MTU (largest packet) drops from 1,500 to **1,492** bytes.

All results in this part are `recorded` from the lab run on 2026-12-02.

### A1. Pool, profile and secret (ISP)

WinBox: **IP → Pool**, **PPP → Profiles**, **PPP → Secrets**.

```routeros
/ip pool add name=PPPOE-POOL ranges=10.10.10.10-10.10.10.20
/ppp profile add name=PPPOE-PROFILE local-address=10.10.10.1 remote-address=PPPOE-POOL dns-server=192.168.100.1
/ppp secret add name=hq-pppoe password=<PPPOE_PASSWORD> service=pppoe profile=PPPOE-PROFILE
```

| Pools | Profile |
|---|---|
| ![Pools ISP-POOL and PPPOE-POOL 10.10.10.10-20](<ISP - IP Pool.png>) | ![PPPOE-PROFILE with local 10.10.10.1 and remote PPPOE-POOL](<ISP - PPP Profile.png>) |

| Profiles list | Secret (password hidden) |
|---|---|
| ![Profiles list with PPPOE-PROFILE](<ISP - PPP Profiles.png>) | ![Secret hq-pppoe, service pppoe, profile PPPOE-PROFILE](<ISP - PPP Secret.png>) |

![Secrets list with hq-pppoe, password hidden](<ISP - PPP Secrets List.png>)

### A2. PPPoE server (ISP)

WinBox: **PPP → PPPoE Servers → New**.

```routeros
/interface pppoe-server server add service-name=ISP-PPPOE interface=ether2 \
    default-profile=PPPOE-PROFILE one-session-per-host=yes disabled=no
```

![PPPoE service ISP-PPPOE on ether2 with PPPOE-PROFILE](<ISP - PPPoE Server.png>)

### A3. PPPoE client (HQ)

HQ keeps its DHCP address on `ether3` (BRANCH routes to `.254`), but no longer takes its default route from DHCP. The PPPoE client brings the default route instead, and joins the `WAN` interface list from LAB-10, so the existing firewall and masquerade rules cover it automatically.

```routeros
/ip dhcp-client set [find interface=ether3] add-default-route=no
/interface pppoe-client add name=pppoe-out1 interface=ether3 service-name=ISP-PPPOE \
    user=hq-pppoe password=<PPPOE_PASSWORD> add-default-route=yes use-peer-dns=yes disabled=no
/interface list member add list=WAN interface=pppoe-out1
```

| DHCP client: no default route | PPPoE client on `ether3` |
|---|---|
| ![DHCP client ether3 bound, Add Default Route no](<HQ - DHCP Client No Default Route.png>) | ![pppoe-out1 on ether3](<HQ - PPPoE Client General.png>) |

| Dial out (password hidden) | `pppoe-out1` in the `WAN` list |
|---|---|
| ![Service ISP-PPPOE, user hq-pppoe, add default route, use peer DNS](<HQ - PPPoE Client Dial Out.png>) | ![Interface list member WAN pppoe-out1](<HQ - Interface List WAN pppoe-out1.png>) |

### A4. Check the connection

| ISP: active connection | HQ: `pppoe-out1` running, MTU 1492 |
|---|---|
| ![hq-pppoe connected with address 10.10.10.20](<ISP - PPP Active Connections.png>) | ![Interfaces with pppoe-out1 running, actual MTU 1492](<HQ - Interfaces pppoe-out1.png>) |

![HQ routes: default route via pppoe-out1, 10.10.10.1/32 connected](<HQ - Routes PPPoE.png>)

```text
PC1> ping 10.10.10.1
```

![PC1 reaches 10.10.10.1 through the PPPoE link, 5 of 5](<PC1 - Ping PPPoE Gateway.png>)

### A5. Wrong service name

The client's service name is changed to `WRONG`. No server offers that name, so the link drops, the default route disappears and the ISP shows no active connection.

![Dial out with service WRONG, password hidden](<HQ - PPPoE Client Wrong Service.png>)

| `pppoe-out1` down | Status `connecting...` |
|---|---|
| ![pppoe-out1 without the running flag](<HQ - PPPoE Client Down.png>) | ![Status connecting, link downs 2](<HQ - PPPoE Status Connecting.png>) |

| HQ routes without the default route | ISP: no active connection |
|---|---|
| ![Routes without 0.0.0.0/0](<HQ - Routes Without PPPoE.png>) | ![Active connections empty](<ISP - PPP Active Connections Empty.png>) |

Setting the service back to `ISP-PPPOE` restores the link.

### Part A results

| Test | Result |
|---|---|
| HQ PPPoE login | `hq-pppoe` connected, address `10.10.10.20` |
| HQ default route | `0.0.0.0/0` via `pppoe-out1` (flag `DAv`) |
| Link MTU | 1,492 |
| PC1 → `10.10.10.1` | 5/5 replies, `ttl=63` |
| Service name `WRONG` | Status `connecting...`, no default route, no active connection |

### Part A troubleshooting

| Symptom | Cause | Solution |
|---|---|---|
| First dial-out showed `failed to authenticate ourselves to peer` | Not isolated in the capture; the client connected about two minutes later with the same settings | If it persists, compare the secret's name, password and service with the client |

## ✅ Part B — Remote access VPN with L2TP (Module 8, done)

A **VPN** (Virtual Private Network) builds a private tunnel across another network, so a laptop away from the office works as if it were plugged into the office LAN. **L2TP** (Layer 2 Tunnelling Protocol) carries the tunnel; **IPsec** encrypts it with a **pre-shared key** that both ends know. The laptop logs in with a PPP secret, receives an address from a VPN pool, and reaches PC1 through HQ.

In this lab the laptop sits on the management network `192.168.56.0/24` and plays an employee working from home. All results in this part are `recorded` from the lab run on 2026-12-03.

### B1. Pool, profile and secret (HQ)

The VPN uses its own subnet `10.20.20.0/24`, so PC1 answers through its gateway HQ.

```routeros
/ip pool add name=VPN-POOL ranges=10.20.20.10-10.20.20.20
/ppp profile add name=VPN-PROFILE local-address=10.20.20.1 remote-address=VPN-POOL
/ppp secret add name=laptop password=<VPN_PASSWORD> service=l2tp profile=VPN-PROFILE
```

| Pool | Profile |
|---|---|
| ![VPN-POOL 10.20.20.10-20](<HQ - IP Pool VPN.png>) | ![VPN-PROFILE with local 10.20.20.1 and remote VPN-POOL](<HQ - PPP Profile VPN.png>) |

![Secret laptop, service l2tp, password hidden](<HQ - PPP Secret laptop.png>)

### B2. L2TP server with IPsec (HQ)

WinBox: **PPP → Interface → L2TP Server** (in the Configuration panel on the right, not under **New**).

```routeros
/interface l2tp-server server set enabled=yes use-ipsec=required ipsec-secret=<IPSEC_PSK>
```

![L2TP server enabled, Use IPsec required, IPsec secret hidden](<HQ - L2TP Server.png>)

### B3. Let VPN users reach the LAN (HQ)

The `forward` chain drops new connections that no rule allows, so VPN clients get their own accept rule above that drop.

```routeros
/ip firewall filter add chain=forward action=accept connection-state=new \
    src-address=10.20.20.0/24 dst-address=192.168.10.0/24 comment="VPN to LAN" \
    place-before=[find comment="Drop other new forward"]
```

| Rule | Rule order |
|---|---|
| ![VPN to LAN: forward, src 10.20.20.0/24, dst 192.168.10.0/24](<HQ - Firewall VPN to LAN.png>) | ![VPN to LAN above Drop other new forward](<HQ - Firewall Rule Order VPN.png>) |

### B4. Connect from Windows

**Settings → Network & internet → VPN → Add VPN**: server `192.168.56.108`, type **L2TP/IPsec with pre-shared key**, sign-in with user name and password.

| VPN settings (key masked) | Connected |
|---|---|
| ![Windows VPN: server 192.168.56.108, L2TP/IPsec, user laptop](<Laptop - VPN Settings.png>) | ![Windows VPN connected](<Laptop - VPN Connected.png>) |

### B5. Check

HQ shows the laptop logged in over L2TP with an encrypted session and the address `10.20.20.20`:

![Active connection laptop, service l2tp, encoding cbc(aes...), address 10.20.20.20](<HQ - PPP Active Connections VPN.png>)

From the laptop, PC1 answers through the tunnel (`TTL=63`, one router on the way):

```text
C:\> ping 192.168.10.100
```

![Laptop ping to PC1 over the VPN, 4 of 4](<Laptop - Ping PC1 Over VPN.png>)

### Part B results

| Test | Result |
|---|---|
| VPN login `laptop` | Connected over L2TP/IPsec, address `10.20.20.20` |
| Laptop → PC1 `192.168.10.100` | 4/4 replies, `TTL=63` (first reply 3,011 ms while the tunnel settled) |

## ✅ Part D — Routing choices (Module 4, done)

A router can know several routes to the same place. RouterOS picks one with three rules:

| Rule | Meaning |
|---|---|
| **Longest prefix match** | The most specific route wins: a `/32` (one address) beats a `/24` (a whole network), whatever their distance |
| **Distance** | Between routes of the same size, the lower distance wins; a higher-distance route waits as a **backup** |
| **ECMP** | Equal-Cost Multi-Path: routes with the same size and distance are all active and share the traffic |

Route flags used below: `A` active, `S` static, `X` disabled, `+` ECMP. All results are `recorded` from the lab run on 2026-12-03.

### D1. A second path through the ISP

The ISP learns the way to the BRANCH LAN, and HQ gets a backup route through the ISP with distance 10.

```routeros
# ISP
/ip route add dst-address=192.168.20.0/24 gateway=192.168.100.253 comment="To BRANCH LAN"
# HQ
/ip route add dst-address=192.168.20.0/24 gateway=192.168.100.1 distance=10 comment="Backup via ISP"
```

| ISP route to the BRANCH LAN | HQ backup route, distance 10 |
|---|---|
| ![ISP route To BRANCH LAN via 192.168.100.253](<ISP - Route To BRANCH LAN.png>) | ![Route Backup via ISP with distance 10](<HQ - Route Backup via ISP.png>) |

The main route (distance 1) is active; the backup (distance 10) waits:

![HQ routes: main route AS, backup S with distance 10](<HQ - Routes Distance.png>)

With the main route disabled, the backup becomes active:

![Main route disabled, backup route active](<HQ - Routes Main Disabled.png>)

### D2. Longest prefix match: a host route to PC2

```routeros
/ip route add dst-address=192.168.20.100/32 gateway=192.168.100.1 comment="Host route to PC2"
```

![Host route to PC2: 192.168.20.100/32 via 192.168.100.1](<HQ - Host Route PC2.png>)

![Routes with the /32 host route and the /24 main route both active](<HQ - Routes Host Route Active.png>)

PC2 first needed a new DHCP lease (`ip dhcp`). PC1 then reaches PC2 through the ISP, because the `/32` is more specific than the `/24` main route. BRANCH (`192.168.100.253`) shows up at hop 3 instead of hop 2:

```text
PC2> ip dhcp
PC1> trace 192.168.20.100
PC1> ping 192.168.20.100 -c 5
```

| PC2 lease | Trace through the ISP |
|---|---|
| ![PC2 DHCP 192.168.20.100](<PC2 - IP DHCP.png>) | ![Trace: HQ, ISP (no reply), BRANCH .253](<PC1 - Trace PC2 Via ISP.png>) |

| Backup off, only the /32 to PC2 | PC1 → PC2 |
|---|---|
| ![Routes: backup disabled, host route active](<HQ - Routes Host Route Only Backup Off.png>) | ![PC1 ping to PC2, 5 of 5](<PC1 - Ping PC2 Host Route.png>) |

With the `/24` main route also disabled, the `/32` still carries PC1's traffic to PC2:

| Main /24 route off | PC1 → PC2 |
|---|---|
| ![Routes: main /24 disabled, host route active](<HQ - Routes Main Route Off.png>) | ![PC1 ping to PC2, 5 of 5](<PC1 - Ping PC2 Main Route Off.png>) |

### D3. ECMP

The backup route's distance is set to 1, the same as the main route. Both become active and share the traffic (flag `+`).

```routeros
/ip route set [find comment="Backup via ISP"] distance=1
```

| Backup route set to distance 1 | Two equal routes, both active |
|---|---|
| ![Backup via ISP with distance 1](<HQ - Route Backup Distance 1.png>) | ![Two 192.168.20.0/24 routes flagged AS+](<HQ - Routes ECMP Active.png>) |

### D4. Keep the test routes disabled

As in the other labs, the test routes stay in the export disabled, so anyone importing it can enable them and repeat the tests.

```routeros
/ip route set [find comment="Backup via ISP"] distance=10 disabled=yes
/ip route disable [find comment="Host route to PC2"]
```

![Final routes: main route active, backup and host route disabled](<HQ - Routes Final.png>)

### Part D results

| Test | Result |
|---|---|
| Main (distance 1) and backup (distance 10) | Main active, backup waiting; backup active when the main route is disabled |
| `/32` host route next to the `/24` | Traffic to PC2 goes through the ISP; PC1 → PC2 5/5 |
| `/24` main route off, `/32` on | PC1 → PC2 5/5 |
| Two routes with distance 1 | Both active (`AS+`) |

### Part D troubleshooting

| Symptom | Cause | Solution |
|---|---|---|
| Traces to PC2 ended with `Destination host unreachable` from BRANCH | PC2 had lost its DHCP address after the lab was restarted | `ip dhcp` on PC2 |
| `trace 192.168.20.1` from PC1 shows only `* * *` | VPCS traces with UDP; the BRANCH firewall drops UDP sent to the router itself | Use `ping 192.168.20.1` to test the router |
| The ISP hop shows `* * *` in traces | The ISP has no route back to `192.168.10.0/24`, so its replies to PC1 get lost | Expected; traffic still passes through it |
| The earliest traces stopped at HQ with `host unreachable` | HQ could not reach `192.168.100.253` at that moment; the cause was not captured | Check that the BRANCH link is up (`/ping 192.168.100.253` from HQ) before testing |

![Trace to BRANCH's own address: only the first hop answers](<PC1 - Trace BRANCH Gateway UDP.png>)

![Earlier trace via the host route while PC2 had no address](<PC1 - Trace Host Route Via ISP.png>)

## 💾 Backup and export

The PPPoE client was set back to `ISP-PPPOE` before the final export.

```routeros
/export file=LAB-11-HQ
/system backup save name=LAB-11-HQ
/export file=LAB-11-ISP
/system backup save name=LAB-11-ISP
```

| HQ | ISP |
|---|---|
| ![HQ export and backup](<HQ - Backup & Export.png>) | ![ISP export and backup](<ISP - Backup & Export.png>) |

## ⚠️ Limitations

- Part C (IP Cloud, Back to Home, Quick Set VPN) needs a router with real Internet access and is planned on the hAP lite.
- The VPN was tested from the laptop on the management network, not from a real remote site.
- ECMP was shown in the route table; how traffic is split between the two paths was not measured.

## 💡 Lessons learned

- PPPoE logs in before the link comes up; a wrong service name breaks it even with the right password.
- Interface lists made the existing firewall and NAT cover the new PPPoE link without new rules.
- A VPN needs a firewall rule to let its clients into the LAN.
- Route choice order: most specific prefix first, then lowest distance; equal routes share the load.
- Test the endpoints (DHCP lease, link up) before blaming the routing.

## 📖 Glossary

| Term | Meaning |
|---|---|
| **ISP** | Internet Service Provider; here a CHR router playing that role. |
| **PPP / PPPoE** | Point-to-Point Protocol (a login-based link) / the same carried over Ethernet. |
| **Profile, secret** | Shared PPP settings / one user's login. |
| **Service name** | The name a PPPoE server offers; the client must ask for the same name. |
| **MTU** | The largest packet a link carries; PPPoE lowers it to 1,492 bytes. |
| **VPN** | A private, usually encrypted tunnel across another network. |
| **L2TP / IPsec** | The tunnel protocol / the encryption that protects it. |
| **Pre-shared key** | A secret both ends know, used by IPsec. |
| **Route, gateway** | Directions to a network / the next router on the way. |
| **Prefix `/24`, `/32`** | A network of 254 hosts / exactly one address. |
| **Distance** | A route's priority; lower wins. |
| **ECMP** | Equal-Cost Multi-Path: several equal routes used together. |
| **Trace (traceroute)** | Lists the routers on the way to a destination. |
| **TTL** | A hop counter that each router lowers by one. |
| **DHCP lease** | An address handed out automatically for a limited time. |
| **Firewall rule** | An allow or drop decision for matching traffic. |
| **WinBox / VPCS** | MikroTik's graphical tool / a small simulated PC. |
| **Export / backup** | A readable text copy / a binary copy of the configuration. |

## 🗂️ Files

| File | Content |
|---|---|
| [LAB-11-HQ.rsc](LAB-11-HQ.rsc) | CHR-HQ-1 export with PPPoE client, L2TP server and disabled test routes |
| [LAB-11-ISP.rsc](LAB-11-ISP.rsc) | CHR-ISP-1 export with PPPoE server and the route to the BRANCH LAN |
| `*.png` | Configuration and test screenshots (passwords and secrets hidden) |

## 🛣️ Part C (planned) — IP Cloud and Back to Home (Module 8, hAP lite with Internet)

These features need a real Internet connection, so they run on the hAP lite at home.

1. **IP → Cloud**: enable **DDNS**. The router gets a name like `<serial>.sn.mynetname.net` that follows its public address.
2. **Quick Set → VPN**: tick **VPN Access** and set a password. Quick Set creates the L2TP server, the PPP secret `vpn` and the IPsec settings shown in Part B.
3. **Back to Home** (WinBox **WireGuard → BTH** or the MikroTik app): check whether the hAP lite supports it. If it does, connect a phone and record the result; if not, write down the message RouterOS shows.

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-10](../LAB-10%20Advanced%20Firewall%20and%20Port%20Forwarding/) · Next: [LAB-12](../LAB-12%20Network%20Tools%20and%20Troubleshooting/)
