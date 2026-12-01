# LAB-11 — PPPoE, VPN and Routing Choices

**Status:** Planned — guide ready, not yet performed · **Evidence:** none yet; commands are `traced` from RouterOS documentation and earlier labs and have not been run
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

## 🔧 Part A — PPPoE (Module 8)

### A1. PPP profile and secret on the ISP

A **PPP profile** holds shared settings (addresses, DNS); a **PPP secret** is one customer's login.

```routeros
/ip pool add name=PPPOE-POOL ranges=10.10.10.10-10.10.10.20
/ppp profile add name=PPPOE-PROFILE local-address=10.10.10.1 remote-address=PPPOE-POOL dns-server=192.168.100.1
/ppp secret add name=hq-pppoe password=<PPPOE_PASSWORD> service=pppoe profile=PPPOE-PROFILE
```

### A2. PPPoE server with a service name

```routeros
/interface pppoe-server server add service-name=ISP-PPPOE interface=ether2 \
    default-profile=PPPOE-PROFILE one-session-per-host=yes disabled=no
```

### A3. PPPoE client on HQ

HQ keeps its DHCP address on `ether3` (BRANCH routes to it), but the default route moves to the PPPoE link.

```routeros
/ip dhcp-client set [find interface=ether3] add-default-route=no
/interface pppoe-client add name=pppoe-out1 interface=ether3 service-name=ISP-PPPOE \
    user=hq-pppoe password=<PPPOE_PASSWORD> add-default-route=yes use-peer-dns=yes disabled=no
/interface list member add list=WAN interface=pppoe-out1
```

(The `WAN` list comes from LAB-10; if LAB-10 is not done, add a masquerade rule for `pppoe-out1`.)

### A4. Check

| Where | Check | Expected |
|---|---|---|
| ISP | **PPP → Active Connections** | `hq-pppoe`, address from `10.10.10.10-20` |
| HQ | **Interfaces** | `pppoe-out1` running, MTU 1480 |
| HQ | **IP → Routes** | `0.0.0.0/0` via `pppoe-out1` |
| PC1 | `ping 10.10.10.1` | Replies through the PPPoE link |

Then test **service-name matching**: change the client's service name to `WRONG`. Expected: the client stays `searching for server`, because no PPPoE server offers that name. Set it back.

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
