# LAB-11 — PPPoE, VPN and Routing Choices

**Status:** Completed (parts A, B, D on 2026-12-02/03; part C on 2026-12-04/05) · **Evidence:** `recorded`
**Platform:** GNS3, MikroTik CHR (RouterOS 7), WinBox, Windows VPN client; part C on a real hAP lite (RouterOS 7.25.2) with home Internet
**Skills:** MTCNA Module 8 (PPP, PPPoE, L2TP VPN, IP Cloud, Back to Home) and the Module 4 topics still missing (administrative distance, longest prefix match, ECMP)

## 📝 Plain summary

Many homes and offices reach their provider by logging in with a username and password, and staff working from home reach the office through a private tunnel. This lab builds both on the virtual network: the head-office router logs in to the provider with **PPPoE**, a laptop connects to the office with an encrypted **VPN**, and the head-office router is given several routes to the branch to show how it chooses between them.

| Part | What was done | Result |
|---|---|---|
| A | HQ logs in to the ISP with PPPoE | Connected; default route via the PPPoE link; wrong service name breaks it |
| B | A laptop connects to HQ with an L2TP/IPsec VPN | Laptop gets `10.20.20.20` and pings PC1 |
| C | IP Cloud, Quick Set VPN and Back to Home on a real hAP lite | DDNS name works; a laptop outside the LAN connects with the Quick Set VPN; Back to Home is not offered on this model |
| D | Backup route, host route and two equal routes to BRANCH | The most specific route wins; PC2 stays reachable when the main route is off; two equal routes are both active |

## 🗺️ Topology

Parts A, B and D use the GNS3 network below. Part C uses a real hAP lite on a home network and has its own diagram.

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

**Service name and profile matching.** A PPPoE client starts by broadcasting a discovery packet. If the client has a **service name**, only a server that offers that name answers; if the name is empty, any PPPoE server may answer, listing the names it offers. On the server side, the user's settings come from a PPP profile: the PPP secret names one, and the PPPoE server has a `default-profile`. This lab, like MikroTik's own example, sets both to the same profile (`PPPOE-PROFILE`). The client has a profile of its own as well (`default` here), which sets its side of the link.

**Use cases.** Providers use PPPoE on DSL, fibre and wireless links to log each customer in, hand out addresses, and apply speed limits or billing per user. Part A5 shows what a wrong service name does.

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

## ✅ Part C — IP Cloud, Quick Set VPN and Back to Home (Module 8, done on the hAP lite)

These features need a real Internet connection, so this part runs on a real **hAP lite** (RB941-2nD, RouterOS 7.25.2) at home, not in GNS3. The router starts from its default configuration: `ether1` gets an address from the home router, and the LAN is the bridge `192.168.88.1/24`.

```text
            Internet
               |
      Home router 192.168.1.1  (public address from the ISP, hidden)
        |                    \
  ether1 192.168.1.8          Wi-Fi: laptop 192.168.1.4 (VPN client for the test)
  [ hAP lite ]
  bridge 192.168.88.1/24 (LAN)
  VPN: router 192.168.89.1, clients from pool 192.168.89.2-255
```

### Theory

| Idea | Plain meaning |
|---|---|
| **Public and private address** | A public address is unique on the Internet; private ranges such as `192.168.x.x` work only inside a home or office. The home router shares one public address among all devices. |
| **CGNAT** | Carrier-grade NAT: the provider shares one public address among many customers and gives each a `100.64.0.0/10` address. Nobody can reach such a router from the Internet. |
| **DDNS** | Dynamic DNS: a name that always points to the current public address, even when the provider changes it. |
| **IP Cloud** | MikroTik's free DDNS service. Each router gets the name `<serial>.sn.mynetname.net`. |
| **Quick Set** | One WinBox page that sets up a home router. Its **VPN Access** box builds a ready L2TP/IPsec VPN server. |
| **Back to Home (BTH)** | MikroTik's one-click VPN for phones, built on **WireGuard** (a newer, simpler VPN protocol). It can relay through MikroTik's servers when the router has no public address. |
| **IKE, ESP, NAT-T** | The parts of IPsec: **IKE** (UDP 500) agrees on the keys, **ESP** (IP protocol 50) carries the encrypted data, **NAT-T** (UDP 4500) wraps ESP in UDP when NAT sits between the two ends. |
| **Input chain** | Firewall rules for traffic addressed to the router itself, such as a VPN login. Rules are read top to bottom and the first match decides. |

The default firewall ends the input chain with `defconf: drop all not coming from LAN`. A VPN client knocks on `ether1`, which is not LAN, so its packets need accept rules above that drop.

All results in this part are `recorded` from the run on 2026-12-04/05.

### C1. IP Cloud (DDNS)

WinBox: **IP → Cloud**, **DDNS Enabled** `yes`, **Apply**, then **Force Update**.

```routeros
/ip cloud set ddns-enabled=yes
/ip cloud force-update
```

| Force Update sent | Status `updated` with a DNS name |
|---|---|
| ![IP Cloud: public address found, DNS name still empty](<hAP lite - IP Cloud Force Update.png>) | ![IP Cloud: DDNS yes, public address and DNS name hidden, status updated](<hAP lite - IP Cloud DDNS.png>) |

From the laptop, the name resolves to the same public address that IP Cloud shows. Whether the provider uses CGNAT was not checked: that needs the home router's own WAN address, which this lab did not record. The replies time out because the home router does not answer pings sent from inside to its own public address; resolving the name is the test here.

![Laptop ping to the DDNS name: name resolved, replies timed out (name and address hidden)](<Laptop - Ping DDNS Name.png>)

### C2. Quick Set → VPN

WinBox: **Quick Set** (template **Home AP**), tick **VPN Access**, set a **VPN Password**, **Apply Configuration**. Quick Set fills **VPN Address** with the IP Cloud name and the user `vpn`.

![Quick Set: VPN Access on, VPN user vpn, address and password hidden](<hAP lite - Quick Set VPN.png>)

Quick Set has no CLI command of its own. Read back from WinBox and the export, it created this:

```routeros
/ip pool add name=vpn ranges=192.168.89.2-192.168.89.255
/ppp profile set default-encryption local-address=192.168.89.1 remote-address=vpn
/ppp secret add name=vpn password=<VPN_PASSWORD>
/interface l2tp-server server set enabled=yes use-ipsec=yes ipsec-secret=<VPN_PASSWORD>
/ip firewall filter add chain=input protocol=udp dst-port=4500 action=accept comment="allow IPsec NAT"
/ip firewall filter add chain=input protocol=udp dst-port=500 action=accept comment="allow IKE"
/ip firewall filter add chain=input protocol=udp dst-port=1701 action=accept comment="allow l2tp"
/ip firewall nat add chain=srcnat src-address=192.168.89.0/24 action=masquerade comment="masq. vpn traffic"
```

WinBox showed **Use IPsec** `required`, while the export writes `use-ipsec=yes`; the line above follows the export. Quick Set used the VPN password for both the PPP login and the IPsec pre-shared key. The L2TP server uses the profile `default-encryption`, so each client gets `192.168.89.1` as the router side and an address from the pool `vpn`. The NAT rule lets VPN clients reach the Internet through the router.

| L2TP server: enabled, IPsec required | Secret `vpn` |
|---|---|
| ![L2TP server enabled, Use IPsec required, IPsec secret hidden, default profile default-encryption](<hAP lite - L2TP Server Quick Set.png>) | ![Secret vpn, service any, profile default, password hidden](<hAP lite - PPP Secret vpn.png>) |

| Pool `vpn` | Profiles |
|---|---|
| ![Pools default-dhcp and vpn 192.168.89.2-192.168.89.255](<hAP lite - IP Pool vpn.png>) | ![Profile default-encryption with local 192.168.89.1 and remote vpn](<hAP lite - PPP Profiles.png>) |

The three firewall rules land near the top of the input chain, above `defconf: drop all not coming from LAN`:

![Filter rules: allow IPsec NAT, allow IKE, allow l2tp at positions 2 to 4](<hAP lite - Firewall After Quick Set.png>)

### C3. Allow ESP and treat VPN clients as LAN

Quick Set opens UDP 500, 1701 and 4500, but not ESP. The laptop and the router sit on the same home network with no NAT between them, so IPsec sends its data as plain ESP, which the drop rule would block.

WinBox: **IP → Firewall → Filter Rules → New**: chain `input`, protocol `ipsec-esp`, in. interface `ether1`, action `accept`, comment `VPN ESP`; drag it above `defconf: drop all not coming from LAN`.

```routeros
/ip firewall filter add chain=input in-interface=ether1 protocol=ipsec-esp action=accept \
    comment="VPN ESP" place-before=[find comment="defconf: drop all not coming from LAN"]
```

![VPN ESP rule at position 8, above the drop rule](<hAP lite - Firewall VPN ESP.png>)

VPN clients come in on their own `l2tp-in` interface, which is not in the `LAN` interface list, so the same drop rule would also block WinBox over the tunnel. Setting **Interface List** `LAN` in the profile adds every VPN client to that list while it is connected.

WinBox: **PPP → Profiles → default-encryption → Interface List** `LAN`.

```routeros
/ppp profile set default-encryption interface-list=LAN
```

The setting is `recorded` in the export (`interface-list=LAN` on the profile); it has no screenshot of its own.

### C4. Connect from the WAN side

The laptop leaves the hAP LAN and joins the home router's Wi-Fi, so it reaches the hAP only through `ether1`, like a remote user. Before the VPN, the hAP LAN is out of reach:

```text
C:\> ping 192.168.88.1
```

![Ping 192.168.88.1 before the VPN: 4 timed out](<Laptop - Ping hAP Before VPN.png>)

**Settings → Network & internet → VPN → Add VPN**: server `192.168.1.8` (the `ether1` address), type **L2TP/IPsec with pre-shared key**, user `vpn`.

| VPN settings (key and password masked) | Connected |
|---|---|
| ![Windows VPN hAP-QuickSet: server 192.168.1.8, L2TP/IPsec, user vpn](<Laptop - VPN Settings Quick Set.png>) | ![Windows VPN hAP-QuickSet connected](<Laptop - VPN Connected Quick Set.png>) |

With the tunnel up, the router answers:

![Ping 192.168.88.1 over the VPN: 4 of 4, average 7 ms](<Laptop - Ping hAP Over VPN.png>)

The router shows the session: user `vpn` over `l2tp` from `192.168.1.4`, AES encryption, address `192.168.89.2`.

![Active connection vpn, service l2tp, caller 192.168.1.4, encoding cbc(aes...), address 192.168.89.2](<hAP lite - PPP Active Connections.png>)

The rule counters show which rules the login used. `allow IKE`, `allow l2tp` and `VPN ESP` counted traffic; `allow IPsec NAT` stayed at 0, which confirms there was no NAT between the laptop and the router.

![Counters: allow IKE 872, allow l2tp 272, VPN ESP 368, allow IPsec NAT 0](<hAP lite - Firewall Counters After VPN.png>)

### C5. Back to Home

On this hAP lite, RouterOS 7.25.2 offers no Back to Home setting. **IP → Cloud** shows only the DDNS fields, and the **WireGuard** window has only the WireGuard and Peers tabs. MikroTik's Back to Home page lists RouterOS 7.12 or newer on ARM, ARM64 or TILE devices. The hAP lite has an `smips` CPU, which is not on that list, so the missing setting matches the documentation.

| IP → Cloud: no Back to Home field | WireGuard: no BTH tab |
|---|---|
| ![IP Cloud with only DDNS fields](<hAP lite - IP Cloud No BTH.png>) | ![WireGuard window with WireGuard and Peers tabs only](<hAP lite - WireGuard No BTH.png>) |

### C6. Backup and export

```routeros
/export file=LAB-11-C
/system backup save name=LAB-11-C
```

![Terminal: export and system backup saved](<hAP lite - Export and Backup.png>)

### Part C results

| Test | Result |
|---|---|
| IP Cloud DDNS | Status `updated`; the name resolves to the router's public address |
| Quick Set VPN Access | L2TP server with IPsec `required`, pool `vpn`, secret `vpn`, 3 input rules |
| Laptop on the WAN side → `192.168.88.1` | 4 timeouts before the VPN; 4/4 replies over the VPN, average 7 ms |
| VPN session | `vpn` over `l2tp`, AES, address `192.168.89.2` |
| Back to Home | Not offered on the hAP lite (no setting in IP → Cloud or WireGuard) |

### Part C troubleshooting

| Symptom | Cause | Solution |
|---|---|---|
| **PPP → Secrets** stayed empty after the first Quick Set apply | Not isolated; the L2TP server was already set but the secret was not | Open Quick Set again and click **Apply** once more; the secret `vpn` appeared |
| `Ping request could not find host` for the DDNS name | The name was typed without the final `.net` | Copy the full name from **IP → Cloud → DNS Name** |
| A first VPN rule was added with chain `forward` | A VPN login is addressed to the router itself, so it passes the `input` chain; a `forward` rule never matches it | Removed before the test; Quick Set's input rules already cover UDP 500, 1701 and 4500 |

![PPP Secrets empty after the first Quick Set apply](<hAP lite - PPP Secrets Empty.png>)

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

- Both VPNs were tested from a nearby network (the management network in part B, the home Wi-Fi in part C), not from a real remote site. A login through the DDNS name from the Internet would also need port forwarding on the home router, which was not set up.
- The Quick Set VPN test used a short password. A VPN open on the WAN needs a long password, or **VPN Access** turned off after testing.
- Back to Home could not be tested; the hAP lite does not offer it.
- ECMP was shown in the route table; how traffic is split between the two paths was not measured.

## 💡 Lessons learned

- PPPoE logs in before the link comes up; a wrong service name breaks it even with the right password.
- Interface lists made the existing firewall and NAT cover the new PPPoE link without new rules.
- A VPN needs a firewall rule to let its clients into the LAN.
- Quick Set builds a working VPN in one click, but it opened only the UDP ports; ESP needed its own input rule.
- Firewall counters show which rule a connection really used.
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
| **IKE / ESP / NAT-T** | IPsec key exchange (UDP 500) / encrypted data (protocol 50) / ESP wrapped in UDP 4500 to pass NAT. |
| **Pool** | A range of addresses the router hands out, here to VPN clients. |
| **Public / private address** | Reachable from the whole Internet / usable only inside a home or office network. |
| **NAT / CGNAT** | Sharing one public address among many devices / the same done by the provider for many customers. |
| **DNS / DDNS** | Turns names into addresses / a name that follows a changing public address. |
| **IP Cloud** | MikroTik's DDNS service for its routers. |
| **Quick Set** | A one-page setup screen in WinBox and WebFig. |
| **Back to Home / WireGuard** | MikroTik's one-click phone VPN / the VPN protocol it uses. |
| **hAP lite** | A small MikroTik home router with Wi-Fi (model RB941-2nD). |
| **Input chain** | Firewall rules for traffic addressed to the router itself. |
| **Caller ID** | The address a VPN client connects from. |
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
| [LAB-11-C.rsc](LAB-11-C.rsc) | hAP lite export with IP Cloud, the Quick Set VPN and the ESP rule |
| `*.png` | Configuration and test screenshots (passwords, secrets, the DDNS name and the public address hidden) |

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-10](../LAB-10%20Advanced%20Firewall%20and%20Port%20Forwarding/) · Next: [LAB-12](../LAB-12%20Network%20Tools%20and%20Troubleshooting/)
