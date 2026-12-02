# LAB-11 — PPPoE, VPN and Routing Choices

**Status:** In progress — part A done (2026-12-02); parts B–D planned · **Evidence:** part A `recorded`; parts B–D `traced` from RouterOS documentation and not yet run
**Platform:** GNS3, MikroTik CHR (RouterOS 7), WinBox, Windows VPN client; hAP lite with Internet for part C
**Skills:** MTCNA Module 8 (PPP, PPPoE, L2TP VPN, IP Cloud, Back to Home) and the Module 4 topics still missing (administrative distance, longest prefix match, ECMP)

## 📝 Goal

Connect HQ to the ISP the way many home and office links work, over **PPPoE**, then give a remote laptop a **VPN** into HQ. Finally, see how RouterOS chooses between several routes: **distance**, **longest prefix match** and **ECMP**.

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

## 🔧 Part B — Remote access VPN with L2TP (Module 8)

A laptop outside the office connects to HQ with an **L2TP/IPsec VPN** and gets an address inside. Quick Set on a home router does the same with one tick box (see Part C); here the parts are configured one by one.

```routeros
/ip pool add name=VPN-POOL ranges=10.20.20.10-10.20.20.20
/ppp profile add name=VPN-PROFILE local-address=10.20.20.1 remote-address=VPN-POOL dns-server=192.168.10.1
/ppp secret add name=laptop password=<VPN_PASSWORD> service=l2tp profile=VPN-PROFILE
/interface l2tp-server server set enabled=yes use-ipsec=required ipsec-secret=<IPSEC_PSK>
/ip firewall filter add chain=forward action=accept connection-state=new     src-address=10.20.20.0/24 dst-address=192.168.10.0/24 comment="VPN to LAN"     place-before=[find comment="Drop other new forward"]
```

The VPN uses its own subnet `10.20.20.0/24`, so PC1 answers through its gateway HQ; the new forward rule lets VPN users reach the LAN.

On Windows: **Settings → Network → VPN → Add**, type **L2TP/IPsec with pre-shared key**, server `192.168.56.108`, the pre-shared key and the `laptop` login.

| Check | Expected |
|---|---|
| HQ **PPP → Active Connections** | `laptop` with an address from `VPN-POOL` |
| Laptop `ping 192.168.10.100` | PC1 answers through the VPN |

## 🔧 Part C — IP Cloud and Back to Home (Module 8, hAP lite with Internet)

These features need a real Internet connection, so they run on the hAP lite at home.

1. **IP → Cloud**: enable **DDNS**. The router gets a name like `<serial>.sn.mynetname.net` that follows its public address.
2. **Quick Set → VPN**: tick **VPN Access** and set a password. Quick Set creates the L2TP server, the PPP secret `vpn` and the IPsec settings shown in Part B.
3. **Back to Home** (WinBox **WireGuard → BTH** or the MikroTik app): check whether the hAP lite supports it. If it does, connect a phone and record the result; if not, write down the message RouterOS shows.

## 🔧 Part D — Routing choices (Module 4)

### D1. Administrative distance

When two routes lead to the same network, the one with the **lower distance** is active.

```routeros
# ISP: needs its own route to the BRANCH LAN to act as a second path
/ip route add dst-address=192.168.20.0/24 gateway=192.168.100.253 comment="To BRANCH LAN"
# HQ: a second route to BRANCH LAN through the ISP, as a backup
/ip route add dst-address=192.168.20.0/24 gateway=192.168.100.1 distance=10 comment="Backup via ISP"
/ip route print where dst-address=192.168.20.0/24
```

Expected: the route via `192.168.100.253` (distance 1) is active (`A`), the backup is not. Disable the main route; the backup becomes active. Enable it again.

### D2. Longest prefix match

The most specific route wins, whatever its distance.

```routeros
/ip route add dst-address=192.168.20.100/32 gateway=192.168.100.253 comment="Host route to PC2"
```

`/tool traceroute 192.168.20.100` uses the `/32`; other BRANCH addresses use the `/24`.

### D3. ECMP

**ECMP** (Equal-Cost Multi-Path): two gateways with the same distance share the traffic.

```routeros
/ip route set [find comment="Backup via ISP"] distance=1
/ip route print detail where dst-address=192.168.20.0/24
```

Expected: both routes active. Remove the test routes afterwards.

## 📷 Evidence to capture

| File name | Shows |
|---|---|
| `ISP - PPP Secrets.png`, `ISP - PPP Profile.png` | Profile and secret |
| `ISP - PPP Active Connections.png` | `hq-pppoe` connected |
| `HQ - PPPoE Client.png` | Status connected, service name |
| `HQ - Routes PPPoE.png` | Default route via `pppoe-out1` |
| `HQ - PPPoE Wrong Service Name.png` | Client searching with a wrong name |
| `HQ - L2TP Active.png`, `Laptop - VPN Connected.png` | Laptop connected, ping to PC1 |
| `hAP - IP Cloud.png`, `hAP - Quick Set VPN.png`, `hAP - Back to Home.png` | Part C |
| `HQ - Route Distance.png`, `HQ - Longest Prefix.png`, `HQ - ECMP.png` | Part D |
| `LAB-11-HQ.rsc`, `LAB-11-ISP.rsc` | Exports |

## ✅ Done when

- [ ] HQ default route runs over PPPoE; service-name mismatch shown.
- [ ] Laptop connects with L2TP/IPsec and reaches PC1.
- [ ] IP Cloud DDNS name recorded; Back to Home tried and result recorded.
- [ ] Distance, longest prefix match and ECMP each shown in the route table.
- [ ] README rewritten as a completed lab with theory and glossary.

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-10](../LAB-10%20Advanced%20Firewall%20and%20Port%20Forwarding/) · Next: [LAB-12](../LAB-12%20Network%20Tools%20and%20Troubleshooting/)
