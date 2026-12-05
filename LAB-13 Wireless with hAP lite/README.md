# LAB-13 — Wireless with hAP lite

**One small MikroTik router first hands out its own Wi-Fi, then joins another Wi-Fi network and shares that Internet over a cable.**

**Status:** Completed · **Tested on:** MikroTik hAP lite (RB941-2nD), RouterOS 7.20.7 (long-term), `wireless` package, WinBox 4.5, two Android phones · **Evidence:** recorded (2026-12-03)
**Skills (MTCNA Module 5 and the wireless part of Module 2):** 802.11 basics, wireless packages, access point bridged to the LAN, SSID and channel, WPA2-PSK, WPA3 check, management frame protection, access list, client isolation, WPS, registration table, scan and frequency usage, station mode with NAT

![hAP lite on the desk, cabled to the laptop](<Lab Setup.jpg>)

## 📝 Plain summary

A Wi-Fi router can work in two directions. As an **access point** it sends out a Wi-Fi network that phones join. As a **station** it joins someone else's Wi-Fi network, the way a phone does. This lab uses one real MikroTik hAP lite for both: first it runs its own network `MTCNA-LAB`, with a password, a list of allowed devices and a rule that keeps phones apart. Then it joins the home Wi-Fi and passes that Internet to a laptop on a cable.

| Step | What was done | Result |
|---|---|---|
| 1 | Built the wired LAN: bridge, address, DHCP | Laptop got an address and logged in by IP |
| 2 | Started the access point `MTCNA-LAB` with WPA2 | Phone joined and got an address |
| 3 | Measured signal at three distances | −39, −66 and −81 dBm |
| 4 | Allowed only one phone (access list) | Second phone could not join |
| 5 | Scanned for neighbours and channel use | Three neighbour networks, frequency 2422 MHz chosen |
| 6 | Kept phones apart (client isolation) | Phone to phone: 100 % loss; phone to router: 0 % loss |
| 7 | Checked WPA3, management protection, WPS | No WPA3 option; protection `allowed`; phones have no WPS button |
| 8 | Turned the radio into a station on the home Wi-Fi | Laptop reached the Internet, 4/4 pings |
| 9 | Added firewall rules on the Wi-Fi WAN | Internet still worked, 4/4 pings |

## 🗺️ Topology

Real hardware, not GNS3.

```text
Part A and C (access point)                  Part B (station)
phone ))) wlan1                              home Wi-Fi AP ))) wlan1 = WAN
             |                                                   |  DHCP client + NAT
        bridge-lan 192.168.88.1/24                       bridge-lan 192.168.88.1/24
        ports: ether2, ether3, ether4, wlan1             ports: ether2, ether3, ether4
             |                                                   |
          laptop (ether2)                                     laptop (ether2)

ether1 = management port in every part (laptop by MAC address only)
```

| Interface | Part A and C | Part B |
|---|---|---|
| `ether1` | Management only, no IP | Management only, no IP |
| `ether2`–`ether4` | Bridge ports, LAN | Bridge ports, LAN |
| `wlan1` | Bridge port, access point `MTCNA-LAB` | Not in the bridge, station to the home Wi-Fi |
| `bridge-lan` | `192.168.88.1/24`, DHCP server `.10–.100` | Same |

| Device | Address |
|---|---|
| Phone 1 (Redmi Note 10S) | DHCP `192.168.88.99` |
| Phone 2 | DHCP `192.168.88.100`, later `192.168.88.98` |
| hAP lite `wlan1` in Part B | DHCP from the home router, `192.168.1.x` |

The parts were run in the order **0 → A → C → B**, because Part B removes the access point.

## 📚 Theory

### Wi-Fi and 802.11

Wi-Fi is the everyday name for the **IEEE 802.11** family of standards. Each letter is a generation: 802.11b, g and n work at **2.4 GHz**; a, ac and ax mostly at **5 GHz** (ax and be also at 6 GHz). The hAP lite has one 2.4 GHz radio and supports **b/g/n** only.

### Radio power, chains and country rules

**TX power** is how strongly the radio transmits, measured in dBm. In the `wireless` package, `tx-power-mode` decides where the value comes from: `default` uses the card's built-in table; `card-rates`, `all-rates-fixed` and `manual-table` let you set it. For 802.11b/g/n, `tx-power` is the power of each chain. More power is not always better; MikroTik advises lowering power, not raising it, when a link is already strong.

**RX sensitivity** is the weakest signal a radio can still decode. Faster data rates need a stronger signal, so a client far away falls back to slower rates.

A **chain** is one radio path with its own antenna. With two chains, 802.11n can send two data streams at once (MIMO) for a higher data rate.

**Country** with frequency mode `regulatory-domain` limits the channels and the power to what the law of that country allows; here the country is `indonesia`.

### Channels and overlap

The 2.4 GHz band is split into channels 5 MHz apart, but each Wi-Fi signal is about 20 MHz wide. Neighbouring channels therefore overlap and disturb each other. Only **channels 1, 6 and 11 (2412, 2437, 2462 MHz)** do not overlap, so a good choice is the least busy of these three. In Indonesia this band is free to use without a licence, within the power limits that the **Country** setting `indonesia` applies.

| Channel | Frequency | Overlaps with |
|---|---|---|
| 1 | 2412 MHz | 2, 3, 4, 5 |
| 3 | 2422 MHz | 1 and 6 (both sides) |
| 6 | 2437 MHz | 2 to 10 |
| 11 | 2462 MHz | 7 to 13 |

### Wireless packages

RouterOS has two Wi-Fi drivers. The older **`wireless`** package runs older chips such as the hAP lite and is configured under **Wireless**. The newer **`wifi`** package runs 802.11ax devices. The menus and options differ, so a guide for one does not fit the other.

### Access point, station and the bridge

- **Access point (`ap bridge`)**: the radio sends out a network name (**SSID**) and accepts clients. As a bridge port, `wlan1` joins the same LAN as `ether2`–`ether4`, so phones and the laptop share one network and one DHCP server. This is "bridging a wireless network".
- **Station**: the radio joins another access point as a client. A plain station cannot be a bridge port, because the other access point only accepts frames from the station's own MAC address. So `wlan1` becomes a separate WAN: it gets an address by **DHCP client**, and **NAT masquerade** hides the LAN behind that address.

### Security profile: WPA2-PSK, WPA3 and management protection

A **security profile** holds the Wi-Fi password rules. **WPA2-PSK** means every client uses the same pre-shared key (password) and traffic is encrypted with **AES-CCM**. **WPA3** is the newer, stronger method; the old `wireless` package does not offer it. **Management frames** are the control messages of Wi-Fi, such as "disconnect". Without protection anyone can forge them to throw clients off. **Management protection `allowed`** protects clients that support it and still lets older clients join.

### Access list and default authenticate

The **access list** is a list of client MAC addresses with a decision for each. When **Default Authenticate** is off, only clients listed with **Authentication** ticked may join; every other device is refused even with the right password.

### Client isolation (default forward)

**Default Forward** decides whether clients of the same access point may talk to each other directly. Turned off, each phone still reaches the router and, through it, the Internet, but not the other phones. Public hotspots use this so guests cannot reach each other's devices.

### WPS

**WPS** (Wi-Fi Protected Setup) joins a device by pressing a button instead of typing the password. It is convenient but has known weaknesses, and many new phones no longer offer it.

### Registration table, scan and frequency usage

- The **registration table** lists clients currently connected, with **signal strength** in **dBm** (closer to 0 is stronger: −40 is excellent, −80 is weak) and the **Tx/Rx rate** (link speed in Mbps).
- **Scan** lists neighbour access points with their channel and signal.
- **Frequency usage** measures how busy each frequency is, in percent.

Both scan tools stop the access point for a moment and disconnect every client.

### Firewall on a Wi-Fi WAN

In Part B, `wlan1` faces another network. Stateful rules accept replies (`established`, `related`), drop broken packets (`invalid`), and drop anything new that starts from `wlan1`, except connections that a port forward (`dstnat`) allows.

## 🚀 Rebuild and verify

> Steps and expected results are `traced` from the recorded lab run below; they were not re-run while writing this page.

**You need:** a hAP lite (or another RouterOS device with the `wireless` package), a laptop with an Ethernet cable, two phones, and a 2.4 GHz WPA2 Wi-Fi network with Internet for Part B. A phone hotspot works if its band is set to 2.4 GHz and its security to WPA2.

Four rules prevent the lockout described under Troubleshooting:

1. **`ether1` is the management port.** It never joins the bridge and gets no settings. When in doubt, plug the laptop into `ether1` and log in by MAC address.
2. **Never change the port your laptop is plugged into.** Adding that port to a bridge, or removing it, cuts the WinBox session.
3. **Log in by MAC** (WinBox tab **Neighbors**) before the LAN exists, **by IP** (`192.168.88.1`) afterwards.
4. The laptop's Ethernet adapter must use **Automatic (DHCP)** in Windows network settings.

Verify:

1. Configuration step 1. ✅ `ipconfig` on the laptop shows `192.168.88.10–100`; WinBox connects to `192.168.88.1`.
2. Steps 2–3. ✅ A phone joins `MTCNA-LAB` and appears in **Wireless → Registration**.
3. Step 4. ✅ An unlisted phone cannot join while **Default Authenticate** is off.
4. Step 7. ✅ Phone-to-phone ping fails; phone-to-router ping works.
5. Steps 10–11. ✅ `ping 8.8.8.8` and `ping google.com` from the laptop reply.

**Reset:** load `LAB-13.rsc` on a blank router after filling in the placeholders, or reset to no defaults and start again.

## 🔧 Configuration

The configuration was done in WinBox. Each step lists the WinBox path, the equivalent CLI, and screenshots of the result. Passwords, MAC addresses and home network names are blacked out.

### 0. Back up and reset to a blank configuration

WinBox: **Files → Backup**, then **New Terminal** for the export, then **System → Reset Configuration** with **No Default Configuration** and **Do Not Backup** ticked. After the reboot, log in from `ether1` by MAC address and set an admin password in **System → Users**.

```routeros
/system backup save name=before-lab13
/export file=before-lab13
/system reset-configuration no-defaults=yes skip-backup=yes
```

The final export holds no default-configuration entries, which confirms the blank start.

### 1. Build the LAN, then log in by IP

WinBox, in this order: **Bridge → New** `bridge-lan`; **IP → Addresses** `192.168.88.1/24` on `bridge-lan`; **IP → Pool** `LAN-POOL`; **IP → DHCP Server → DHCP** `DHCP-LAN`; **DHCP Server → Networks**; **Bridge → Ports** for `ether2`, `ether3`, `ether4` and `wlan1`.

```routeros
/interface bridge add name=bridge-lan
/ip address add address=192.168.88.1/24 interface=bridge-lan
/ip pool add name=LAN-POOL ranges=192.168.88.10-192.168.88.100
/ip dhcp-server add name=DHCP-LAN interface=bridge-lan address-pool=LAN-POOL
/ip dhcp-server network add address=192.168.88.0/24 gateway=192.168.88.1 dns-server=192.168.88.1
/interface bridge port add bridge=bridge-lan interface=ether2
/interface bridge port add bridge=bridge-lan interface=ether3
/interface bridge port add bridge=bridge-lan interface=ether4
/interface bridge port add bridge=bridge-lan interface=wlan1
```

| Gateway address on the bridge | Pool with 91 addresses |
|---|---|
| ![192.168.88.1/24 on bridge-lan](<hAP lite - IP Address.png>) | ![LAN-POOL 192.168.88.10-100](<hAP lite - IP Pool.png>) |

| DHCP server | DHCP network |
|---|---|
| ![DHCP-LAN on bridge-lan with LAN-POOL](<hAP lite - DHCP Server.png>) | ![Network 192.168.88.0/24, gateway and DNS 192.168.88.1](<hAP lite - DHCP Networks.png>) |

`wlan1` shows flag `I` (inactive) because the radio was still disabled at this point.

![Bridge ports ether2, ether3, ether4 and wlan1](<hAP lite - Bridge Ports.png>)

With the laptop on `ether2`, WinBox connected by IP.

![WinBox connecting to 192.168.88.1](<hAP lite - WinBox Login by IP.png>)

### 2. Security profile and access point

WinBox: **Wireless → Security Profiles → New** `LAB-WPA2`; **Wireless → WiFi Interfaces → wlan1 → Wireless**.

```routeros
/interface wireless security-profiles add name=LAB-WPA2 mode=dynamic-keys \
    authentication-types=wpa2-psk wpa2-pre-shared-key=<WIFI_PSK>
/interface wireless set wlan1 mode=ap-bridge ssid=MTCNA-LAB band=2ghz-b/g/n \
    channel-width=20mhz frequency=2437 country=indonesia \
    security-profile=LAB-WPA2 disabled=no
```

| Security profile (WPA2 PSK, AES) | Access point settings |
|---|---|
| ![LAB-WPA2 with WPA2 PSK and aes ccm](<hAP lite - Security Profile LAB-WPA2.png>) | ![wlan1 ap bridge, 2437 MHz, SSID MTCNA-LAB, country indonesia](<hAP lite - Wireless AP.png>) |

Phone 1 joined. It reports no Internet, which is expected: Part A has no WAN. Both phones received leases.

| Phone 1 on MTCNA-LAB | DHCP leases |
|---|---|
| ![Phone connected to MTCNA-LAB, no Internet](<Phone 1 - MTCNA-LAB Connected.jpg>) | ![Leases 192.168.88.99 and 192.168.88.100](<hAP lite - DHCP Leases.png>) |

### 3. Registration table at three distances

WinBox: **Wireless → Registration**.

```routeros
/interface wireless registration-table print stats
```

| Next to the router | One room away | Two rooms away |
|---|---|---|
| ![-39 dBm, Tx 72.2 Mbps, Rx 65 Mbps](<hAP lite - Registration Near.png>) | ![-66 dBm, Tx 72.2 Mbps, Rx 39 Mbps](<hAP lite - Registration One Room.png>) | ![-81 dBm, Tx 43.3 Mbps, Rx 6.5 Mbps](<hAP lite - Registration Two Rooms.png>) |

### 4. Access list

WinBox: **Wireless → Access List → New** for phone 1; **wlan1 → Wireless**, untick **Default Authenticate**.

```routeros
/interface wireless access-list add interface=wlan1 mac-address=<CLIENT_MAC> authentication=yes comment="Allow Client"
/interface wireless set wlan1 default-authentication=no
```

| Rule for phone 1 | Default Authenticate off |
|---|---|
| ![Access rule Allow Client, authentication yes](<hAP lite - Access List Rule.png>) | ![wlan1 with Default Authenticate unticked](<hAP lite - Default Authenticate Off.png>) |

Phone 2 had `MTCNA-LAB` saved with the right password but stayed at "Saved" (`Disimpan`) and did not connect.

![Phone 2 showing MTCNA-LAB saved but not connected](<Phone 2 - Access List Denied.jpg>)

Clean-up for Part C: the rule was disabled (kept in the export) and **Default Authenticate** ticked again.

```routeros
/interface wireless access-list disable [find comment="Allow Client"]
/interface wireless set wlan1 default-authentication=yes
```

| Rule disabled | Default Authenticate on |
|---|---|
| ![Access list entry disabled, flag X](<hAP lite - Access List Disabled.png>) | ![wlan1 with Default Authenticate ticked](<hAP lite - Default Authenticate On.png>) |

### 5. Scan and channel choice

WinBox: **wlan1 → Scan...** and **Freq. Usage...**, then **wlan1 → Wireless → Frequency**.

```routeros
/interface wireless scan wlan1
/interface wireless frequency-monitor wlan1
/interface wireless set wlan1 frequency=2422
```

The scan found three neighbour networks around 2412–2427 MHz, at −51, −54 and −58 dBm.

![Scan with three neighbour access points](<hAP lite - Scan.png>)

Frequency usage: 2412 = 9.5 %, 2417 = 11.8 %, 2422 = 5.7 %, 2427 = 9.2 %, 2432 = 0.8 %. The window showed only the first five of 13 rows. **2422 MHz** was chosen as the least busy of the visible frequencies near the neighbours.

| Frequency usage | New frequency |
|---|---|
| ![Freq usage 2412-2432 MHz](<hAP lite - Freq Usage.png>) | ![wlan1 frequency 2422](<hAP lite - Frequency 2422.png>) |

> [!NOTE]
> 2422 MHz is channel 3, which overlaps channels 1 and 6. The better practice is the least busy of 2412, 2437 and 2462 MHz; see Lessons learned.

### 6. Wireless package and standards (record only)

WinBox: **System → Packages**; **wlan1 → Wireless** (see the screenshot in step 5).

```routeros
/system package print
/interface wireless print detail
```

The router runs `routeros` and `wireless` 7.20.7. `wlan1` uses band `2GHz-B/G/N`, 20 MHz channels, country `indonesia` and frequency mode `regulatory-domain`. The radio cannot use 802.11a, ac, ax or be.

![Packages routeros and wireless 7.20.7](<hAP lite - Packages.png>)

### 6b. TX power and chains (read only)

> Recorded on 2026-12-05 on RouterOS 7.25.2 (the router was upgraded after the earlier steps). Nothing was changed.

Country is recorded in step 2: **Frequency Mode** `regulatory-domain`, **Country** `indonesia`.

![wlan1 Wireless tab with country indonesia](<hAP lite - Wireless AP.png>)

WinBox: **Wireless → wlan1**, switch on **Advanced Mode** (the **Tx Power** tab is hidden without it), then open tabs **Tx Power** and **HT**.

```routeros
/interface wireless print detail where name=wlan1
```

| Setting | Value seen | Meaning |
|---|---|---|
| Tx Power Mode | `default` | Power comes from the radio's built-in table, so there is no manual `tx-power` value to set. |
| HT Tx Chains | `chain0`, `chain1` | Both antennas transmit: two streams (MIMO) are possible. |
| HT Rx Chains | `chain0`, `chain1` | Both antennas receive. |

| Tx Power tab | HT tab |
|---|---|
| ![Tx Power Mode default](<hAP lite - Tx Power Mode.png>) | ![HT Tx and Rx chains chain0 and chain1](<hAP lite - HT Chains.png>) |

### 7. Client isolation

WinBox: **wlan1 → Wireless**, untick **Default Forward**.

```routeros
/interface wireless set wlan1 default-forwarding=no
```

![wlan1 with Default Forward unticked](<hAP lite - Default Forward Off.png>)

| Phone 1 → phone 2 (`192.168.88.98`) | Phone 1 → router | Phone 2 → router |
|---|---|---|
| ![100 % packet loss](<Phone 1 - Ping Phone 2 Blocked.jpg>) | ![0 % loss, average 52 ms](<Phone 1 - Ping Router.jpg>) | ![Replies, average 22 ms](<Phone 2 - Ping Router.jpg>) |

### 8. WPA3, management protection and WPS

- **WPA3:** the security profile offers only WPA PSK, WPA2 PSK, WPA EAP and WPA2 EAP (step 2 screenshot). The `wireless` package on this radio has no WPA3.
- **Management protection:** set to `allowed` on `LAB-WPA2`.
- **WPS:** `wlan1` offers WPS Mode `push button` and a **WPS Accept** button (step 2 screenshot), but neither phone has a WPS option in its Wi-Fi settings, so no WPS join was tested.

WinBox: **Wireless → Security Profiles → LAB-WPA2 → Management Protection**.

```routeros
/interface wireless security-profiles set [find name=LAB-WPA2] management-protection=allowed
```

![LAB-WPA2 with Management Protection allowed](<hAP lite - Management Protection.png>)

### 9. Station: join the home Wi-Fi

WinBox: **Bridge → Ports**, remove `wlan1`; **Security Profiles → New** `HOME`; **wlan1 → Wireless** mode `station`, SSID of the home network, profile `HOME`.

```routeros
/interface bridge port remove [find interface=wlan1]
/interface wireless security-profiles add name=HOME mode=dynamic-keys \
    authentication-types=wpa2-psk wpa2-pre-shared-key=<HOME_PSK>
/interface wireless set wlan1 mode=station ssid=<HOME_SSID> security-profile=HOME
```

| Bridge without wlan1 | HOME security profile |
|---|---|
| ![Bridge ports ether2, ether3, ether4](<hAP lite - Bridge Ports Without wlan1.png>) | ![HOME profile with WPA2 PSK](<hAP lite - Security Profile HOME.png>) |

`wlan1` reports `connected to ess` (joined an access point). The home access point shows −55 dBm at 78 Mbps.

| Station mode | Home access point in the registration table |
|---|---|
| ![wlan1 mode station, connected to ess](<hAP lite - Station Mode.png>) | ![Registration -55 dBm, 78 Mbps](<hAP lite - Registration Home AP.png>) |

### 10. DHCP client, NAT and DNS

WinBox: **IP → DHCP Client → New** on `wlan1`; **IP → Firewall → NAT → New** `srcnat`, Out. Interface `wlan1`, action `masquerade`; **IP → DNS**, tick **Allow Remote Requests**.

```routeros
/ip dhcp-client add interface=wlan1
/ip firewall nat add chain=srcnat action=masquerade out-interface=wlan1
/ip dns set allow-remote-requests=yes
```

| DHCP client on wlan1 | Bound to the home router |
|---|---|
| ![New DHCP client on wlan1](<hAP lite - DHCP Client wlan1.png>) | ![DHCP client bound, 192.168.1.x](<hAP lite - DHCP Client Bound.png>) |

| NAT rule | NAT action |
|---|---|
| ![srcnat, out interface wlan1](<hAP lite - NAT Masquerade General.png>) | ![Action masquerade](<hAP lite - NAT Masquerade Action.png>) |

![DNS with Allow Remote Requests ticked](<hAP lite - DNS Remote Requests.png>)

From the laptop on `ether2`:

```text
ping 8.8.8.8
ping google.com
```

![Laptop ping 8.8.8.8 and google.com, 4/4 each](<Laptop - Ping Internet.png>)

### 11. Firewall on the Wi-Fi WAN

WinBox: **IP → Firewall → Filter Rules → New**, six rules.

```routeros
/ip firewall filter add chain=input connection-state=established,related action=accept
/ip firewall filter add chain=input in-interface=wlan1 action=drop
/ip firewall filter add chain=input connection-state=invalid action=drop
/ip firewall filter add chain=forward connection-state=established,related action=accept
/ip firewall filter add chain=forward connection-state=invalid action=drop
/ip firewall filter add chain=forward in-interface=wlan1 connection-nat-state=!dstnat action=drop
```

| Filter rules | Laptop ping after the rules |
|---|---|
| ![Six filter rules: input and forward](<hAP lite - Firewall Filter Rules.png>) | ![Ping 8.8.8.8 and google.com still 4/4](<Laptop - Ping After Firewall.png>) |

### 12. Backup and export

```routeros
/system backup save name=LAB-13
/export file=LAB-13
```

![Backup saved and export started](<hAP lite - Backup & Export.png>)

## 📊 Results

All results are `recorded`: screenshots and exports from the lab run on 2026-12-03.

| Test | Result |
|---|---|
| Laptop on `ether2` | DHCP lease, WinBox by `192.168.88.1` |
| Phone 1 on `MTCNA-LAB` | Lease `192.168.88.99` |
| Signal next to the router | −39 dBm, Tx 72.2 / Rx 65 Mbps |
| Signal one room away | −66 dBm, Tx 72.2 / Rx 39 Mbps |
| Signal two rooms away | −81 dBm, Tx 43.3 / Rx 6.5 Mbps |
| Unlisted phone with Default Authenticate off | Not connected |
| Neighbour networks | 3, at −51 to −58 dBm |
| Chosen frequency | 2422 MHz (5.7 % usage) |
| Phone 1 → phone 2 with isolation | 100 % loss |
| Phones → router with isolation | 0 % loss |
| WPA3 | Not available in the `wireless` package |
| Management protection | `allowed` |
| WPS | Available on the router; phones have no WPS option |
| Station link to the home access point | `connected to ess`, −55 dBm, 78 Mbps |
| Laptop → `8.8.8.8` and `google.com` | 4/4 each, before and after the firewall |

## 🛠️ Troubleshooting

| Symptom | Cause | Solution |
|---|---|---|
| WinBox session dropped when `ether2` joined the bridge, and the router no longer showed under Neighbors on `ether2`–`ether4` | The laptop was connected through `ether2`, the port being changed | Plug into `ether1` (never bridged) and log in by MAC address; finish the LAN, then move the cable to `ether2` and log in by IP |
| `device already added as bridge port` | **New** or **Copy** was clicked on a port that already existed | Cancel; open the existing `wlan1` entry and use **Remove** |
| DHCP client on `wlan1`: `Interface not active`, status `stopped` | `wlan1` had not joined the home Wi-Fi yet | Set mode `station`, the exact SSID and the `HOME` profile; wait for `connected to ess` |
| Phone says "no Internet" on `MTCNA-LAB` | Part A has no WAN | Expected; keep the phone connected |
| Station does not connect to a phone hotspot | Hotspot uses 5 GHz or WPA3 | Set the hotspot to 2.4 GHz and WPA2 |

If WinBox access is lost: wait 30 seconds and press **Refresh**; then try `ether1` by MAC; then power-cycle the router (the configuration stays). The **RES** button resets the configuration and is the last resort.

## ⚠️ Limitations

- 2.4 GHz only; no 5 GHz tests.
- The router's clock was not set, so screenshots show 2026-01-07; the lab ran on 2026-12-03.
- One MikroTik radio: no WDS, `station-bridge`, or point-to-point link between two MikroTik devices.
- No CAPsMAN (needs a controller and more access points).
- CCQ was not added to the registration table and is not recorded.
- No WPS join: neither phone has the option.
- The phone 2 refusal shows as "Saved, not connected"; the phone gave no error message.

## 💡 Lessons learned

- Never bridge the port you are connected through. Keep one untouched port (`ether1`) as a way back in.
- Put the IP address and DHCP server on the bridge before adding ports, so the laptop gets an address as soon as it moves to a bridge port.
- Signal falls fast through walls: −39 dBm next to the router, −81 dBm two rooms away, where the receive rate dropped from 65 to 6.5 Mbps.
- Pick the channel from 1, 6 and 11 only. 2422 MHz looked quiet, but channel 3 overlaps the neighbours on channels 1 and 6. Scroll the frequency usage list to see every frequency before choosing.
- A plain station cannot be a bridge port, so Wi-Fi as WAN means routing: DHCP client, NAT and a firewall on `wlan1`.
- The hAP lite's `wireless` package has no WPA3; WPA2 with AES and management protection is the best it offers.

## 📖 Glossary

| Term | Meaning |
|---|---|
| **TX power** | How strongly the radio transmits, in dBm. |
| **RX sensitivity** | The weakest signal a radio can still decode. |
| **Chain** | One radio path with its own antenna; two chains allow two data streams (MIMO). |
| **Country / regulatory domain** | Limits channels and power to what a country's law allows. |
| **hAP lite** | A small MikroTik router (RB941-2nD) with four Ethernet ports and a 2.4 GHz Wi-Fi radio. |
| **RouterOS** | The operating system on MikroTik routers. `7.20.7 (long-term)` is the version used here. |
| **IEEE 802.11** | The family of Wi-Fi standards, published by the IEEE engineering association. |
| **MHz / Mbps** | Megahertz (radio frequency) and megabits per second (data speed). |
| **ESS** | Extended Service Set: one Wi-Fi network. `connected to ess` means the station has joined it. |
| **Access point (AP)** | A device that sends out a Wi-Fi network for clients to join. |
| **Station** | A Wi-Fi client: a device that joins an access point. |
| **SSID** | The name of a Wi-Fi network, such as `MTCNA-LAB`. |
| **2.4 GHz / frequency / channel** | The radio band used here; each channel is a slot in it, named by number or centre frequency (channel 6 = 2437 MHz). |
| **Country** | Setting that limits channels and transmit power to the rules of a country. |
| **dBm** | Unit of signal strength. Negative numbers; closer to 0 is stronger. |
| **Tx / Rx rate** | Link speed when sending (Tx) and receiving (Rx), in Mbps. |
| **CCQ** | Client Connection Quality: a MikroTik percentage of how well the link uses its speed. |
| **Security profile** | The set of Wi-Fi password and encryption rules attached to an interface. |
| **WPA2-PSK / WPA3** | Wi-Fi security with one shared password; WPA3 is the newer version. |
| **AES-CCM** | The encryption method used by WPA2. |
| **PSK** | Pre-shared key: the Wi-Fi password. |
| **Management frames** | Wi-Fi control messages, such as "connect" and "disconnect". |
| **Access list** | List of client MAC addresses allowed or refused by the access point. |
| **Default Authenticate** | When off, only clients in the access list may join. |
| **Default Forward / client isolation** | When off, clients of one access point cannot reach each other directly. |
| **WPS** | Wi-Fi Protected Setup: joining by pressing a button instead of typing the password. |
| **Registration table** | List of currently connected Wi-Fi clients or access points, with signal and rates. |
| **Scan / frequency usage** | Tools that list neighbour networks and how busy each frequency is. |
| **MAC address** | The hardware address of a network interface, such as a phone's Wi-Fi card. |
| **IP address** | The logical address of a device in a network, for example `192.168.88.99`. |
| **Subnet, `/24`** | A group of addresses forming one network. `192.168.88.0/24` covers `192.168.88.1` to `192.168.88.254`. |
| **Gateway** | The router address a device sends traffic to for other networks. Here `192.168.88.1`. |
| **Bridge / bridge port** | A bridge joins several interfaces into one switch; each member is a bridge port. |
| **Interface / port** | A network connection on the router: `ether1`–`ether4`, `wlan1`, or a virtual one such as `bridge-lan`. |
| **Flag `I` (inactive)** | The interface exists but is not working, for example a disabled radio. |
| **DHCP server / client / lease** | The server hands out addresses; a client asks for one; a lease is one address given for a limited time. |
| **DNS** | Turns names such as `google.com` into IP addresses. |
| **WAN / LAN** | WAN is the side towards the Internet; LAN is the local network behind the router. |
| **NAT masquerade** | Replaces the LAN address of outgoing traffic with the router's WAN address. |
| **Firewall rule, chain** | An allow or drop decision for matching traffic. `input` is traffic to the router itself; `forward` is traffic passing through it. |
| **Connection state** | Firewall tracking of each connection: `established`, `related`, `invalid`, `new`. |
| **`dstnat`** | Destination NAT, used for port forwarding; `!dstnat` means "not port-forwarded". |
| **Ping** | A test message asking a device to answer. Packet loss is the share of tests without an answer. |
| **WinBox** | MikroTik's graphical tool for configuring a router. It logs in by IP address or by MAC address. |
| **CLI** | Command-line interface: configuring the router by typing commands. |
| **Reset configuration** | Erases all settings; "no default configuration" leaves the router completely empty. |
| **Export (`.rsc`) / backup (`.backup`)** | Export is a readable text copy of the configuration. Backup is a binary copy for restoring the same router. |

## 🗂️ Files

| File | Content |
|---|---|
| [LAB-13.rsc](LAB-13.rsc) | hAP lite export, with `<SERIAL>`, `<SOFTWARE_ID>`, `<HOME_SSID>` and `<CLIENT_MAC>` placeholders; Wi-Fi passwords are not part of an export |
| `*.png`, `*.jpg` | Configuration and test screenshots; passwords, MAC addresses and home network names blacked out |

The binary backup is not published because it holds passwords.

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-12](../LAB-12%20Network%20Tools%20and%20Troubleshooting/) · Next: [LAB-14 — Device Management with hAP lite](../LAB-14%20Device%20Management%20with%20hAP%20lite/)
