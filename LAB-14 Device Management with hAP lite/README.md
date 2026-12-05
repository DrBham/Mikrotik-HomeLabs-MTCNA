# LAB-14 — Device Management with hAP lite

**One real MikroTik router is reset, reached in six different ways, upgraded, locked out by a broken script, and brought back with Netinstall.**

**Status:** Completed · **Tested on:** MikroTik hAP lite (RB941-2nD r3), RouterOS 7.20.7 (long-term) upgraded to 7.25.2 (stable), WinBox 4.5, Netinstall 7.25.2 for Windows, MikroTik mobile app on Android · **Evidence:** recorded (2026-12-04)
**Skills (MTCNA Module 1 topics that need real hardware):** default configuration, reset, Quick Set, WebFig, MAC-WinBox, mobile app, SSH, RoMON, CLI principles, identity and users, IPv6 defaults, upgrading RouterOS and RouterBOOT, device-mode, licence level, resources, editing an export, Netinstall, Flashfig (theory)

![RouterOS default configuration shown at the first login after the reset](<hAP lite - Default Configuration Script.png>)

## 📝 Plain summary

The other labs run RouterOS as a virtual machine. A real MikroTik box has extra things to look after: the settings it leaves the factory with, its firmware, a safety mode that blocks risky features, and a way to reinstall it when nothing else works. This lab does all of that on one hAP lite: reset it, log in to it six different ways, upgrade it, break it on purpose with an edited configuration file, and repair it with **Netinstall**, MikroTik's reinstall tool.

| Step | What was done | Result |
|---|---|---|
| 1 | Reset to the factory (default) configuration | LAN `192.168.88.1/24`, DHCP, NAT and firewall ready, Internet on `ether1` |
| 2 | Logged in six ways | WinBox by IP and by MAC, WebFig, Quick Set, mobile app, SSH all worked |
| 3 | Turned on RoMON | Refused: "not allowed by device-mode" |
| 4 | Tried the CLI shortcuts | Tab, double Tab, F1, `..` and `/` worked; `?` did not |
| 5 | Set the identity, read users and IPv6 defaults | `hAP-LAB`, one `admin` user, 24 IPv6 firewall rules |
| 6 | Upgraded RouterOS and the RouterBOOT firmware | 7.20.7 → 7.25.2, both |
| 7 | Read device-mode and the licence | Mode `home`, licence level 4 |
| 8 | Looked for health sensors | None on this model; resources recorded instead |
| 9 | Applied an edited export to a blank router | Router became unreachable |
| 10 | Reinstalled with Netinstall, then reset to defaults | RouterOS 7.25.2 and the default configuration back |

## 🗺️ Topology

Real hardware, not GNS3.

```text
Home router (Internet, DHCP)
        |
      ether1 = WAN
   [ hAP lite ]  wlan1 ))) phone (mobile app)
      ether2 = LAN, bridge 192.168.88.1/24
        |
      laptop (WinBox, browser, SSH, Netinstall)

During Netinstall only: laptop -> ether1, home router unplugged
```

| Interface | Role in the default configuration |
|---|---|
| `ether1` | WAN: DHCP client, NAT, firewall drops new connections from it |
| `ether2`–`ether4`, `wlan1` | Ports of `bridge`, the LAN |
| `bridge` | `192.168.88.1/24`, DHCP server `192.168.88.10–254`, DNS |

## 📚 Theory

### Default configuration and reset

A new MikroTik router ships with a **default configuration** (`defconf`): a script that runs on first boot and makes the device usable at home. On the hAP lite it puts `ether2`–`ether4` and `wlan1` in one **bridge** with `192.168.88.1/24`, runs a DHCP server there, makes `ether1` the WAN with a DHCP client and NAT, and adds a firewall that blocks the WAN. Every entry has the comment `defconf`.

**Reset Configuration** erases the settings. Left plain, it runs the default script again. **No Default Configuration** leaves the router empty. **Run After Reset** runs a script of your own instead of the default one. By default RouterOS also saves `auto-before-reset.backup` first.

### Ways to reach a router

| Method | Needs an IP address | What it is |
|---|---|---|
| WinBox by IP | Yes | MikroTik's Windows program, connecting to an address |
| WinBox by MAC (MAC-WinBox) | No | Same program, connecting to the hardware address on the same cable |
| WebFig | Yes | The same menus in a web browser |
| Quick Set | Yes | One page in WinBox or WebFig for Internet, LAN, Wi-Fi and password |
| Mobile app | Yes | MikroTik's phone app, over the router's Wi-Fi |
| SSH | Yes | Encrypted text terminal, from any SSH program |
| MAC-Telnet | No | Text terminal by MAC address, from another RouterOS device |
| Console cable | No | Serial cable to a console port; the hAP lite has no console port |

The **Neighbors** list in WinBox shows MikroTik devices found on the cable by **neighbor discovery**. In the default configuration, discovery and MAC access answer only on the **LAN** interface list, so a laptop on `ether1` sees nothing.

### RoMON

**RoMON** (Router Management Overlay Network) lets WinBox reach a MikroTik router through other MikroTik routers by MAC address, even across networks without IP. It needs RoMON on every router in the path.

### CLI principles

The RouterOS command line is organised as menus, like folders: `/system`, `/ip/address`. **Tab** completes a word, **Tab twice** lists the choices, **F1** shows help, **↑** recalls the last command, `..` goes up one menu, and `/` goes back to the top (root).

**Command history**: **↑** walks back through earlier commands and **Ctrl+R** searches them. Commands that held sensitive data, such as passwords, are left out. The benefit: repeat or correct a long command without typing it again, and see what was just run. `/system history` is a different list: configuration changes that `/undo` can reverse (LAB-12 step 12).

### IPv6 defaults

RouterOS 7 has IPv6 on by default. Every interface gets a **link-local** address (`fe80::…`) built from its MAC address. The default configuration also adds IPv6 firewall rules that drop anything new from outside the LAN, the same idea as the IPv4 rules.

### RouterOS, packages and RouterBOOT

**RouterOS** is the operating system. It comes as packages: the main `routeros` package plus extras such as `wireless` (Wi-Fi drivers for older radios like the hAP lite), `hotspot` or `tr069-client`. Updates come from **channels**: `long-term` (fewest changes), `stable`, `testing` and `development`. Read the **changelog** before upgrading.

**RouterBOOT** is the small firmware that starts RouterOS, like the BIOS of a PC. It is upgraded separately: after a RouterOS upgrade, **System → RouterBOARD → Upgrade** copies the new firmware, and the next reboot activates it. `Current Firmware` should then equal `Upgrade Firmware`.

### Device-mode

**Device-mode** switches off features that attackers like to abuse, such as the scheduler, `fetch`, socks proxy, packet sniffer and RoMON. Home devices ship in mode `home`. Changing the mode needs someone to press the router's button or cut its power within a few minutes, so a remote attacker cannot do it. On this lab's CHR routers the same features are open, which is why LAB-12 could use the sniffer and bandwidth test.

### Licence level

Each RouterBOARD has a fixed RouterOS **licence level** (0–6) tied to its **software ID**. Level 4, the hAP lite's level, allows normal router and access-point use. CHR in the GNS3 labs uses a separate licence model.

### Health and resources

**Health** shows voltage and temperature on devices with sensors. **Resources** shows CPU, memory, storage and uptime on every device.

### Export, editing and Run After Reset

An **export** (`.rsc`) is a text file of commands that recreates the configuration. It can be edited in any text editor and applied with **Run After Reset**. Two traps: the commands run in the order written, and at boot the Wi-Fi interface may not be ready yet. If a command fails, the script stops there and the rest is never applied (see LAB-08).

### Netinstall

**Netinstall** is a Windows (or Linux) program that erases a RouterBOARD and installs RouterOS over Ethernet. It is the repair tool for a router that does not boot, has a lost password, or is locked out. The router starts in **Etherboot** mode (reset button held at power-on) and loads RouterOS from the PC. The packages must match the router's **architecture**; the hAP lite is `smips`.

### Flashfig (theory)

**Flashfig** sends a prepared configuration to many new MikroTik devices as they power up on the same network, for example in an ISP warehouse. It was not tried here because it needs several new devices to be useful.

## 🚀 Rebuild and verify

> Steps and expected results are `traced` from the recorded lab run below; they were not re-run while writing this page.

**You need:** a MikroTik RouterBOARD with a default configuration (any hAP), a Windows laptop with an Ethernet port, a cable to a home router for Internet, and a phone for the mobile app.

> [!WARNING]
> Steps 9 and 10 erase the router. Save a `.backup` and an export to the laptop first. Never cut the power during an upgrade.

Verify:

1. Step 1. ✅ **IP → Addresses** shows `192.168.88.1/24` on `bridge` and a dynamic address on `ether1`.
2. Step 6. ✅ **System → RouterBOARD** shows the same version in `Current Firmware` and `Upgrade Firmware`.
3. Step 7. ✅ `/system device-mode print` shows `mode: home`.
4. Step 10. ✅ After Netinstall and a reset, the default configuration window appears again.

**Reset:** load `LAB-14.rsc` on a blank router after filling in `<ROUTER_MAC>`, or simply reset to the default configuration.

## 🔧 Configuration

Done in WinBox unless stated. Each step lists the WinBox path, the equivalent CLI, and screenshots. The router's MAC address, IPv6 link-local address, serial number and software ID are blacked out.

### 1. Reset to the default configuration

WinBox: **System → Reset Configuration**, all options unticked. After the reboot, log in from **Neighbors** by MAC address; the **RouterOS Default Configuration** window lists what was installed (top image). Click **OK** to keep it.

```routeros
/system reset-configuration
/system default-configuration print
```

![Reset Configuration with every option unticked](<hAP lite - Reset Configuration.png>)

| LAN on the bridge, WAN address from the home router | DHCP server on the bridge |
|---|---|
| ![192.168.88.1 on bridge, dynamic 192.168.1.8 on ether1](<hAP lite - IP Address.png>) | ![DHCP server defconf on bridge, pool default-dhcp](<hAP lite - DHCP Server.png>) |

| DHCP client on ether1 | NAT masquerade |
|---|---|
| ![DHCP client on ether1, bound](<hAP lite - DHCP Client.png>) | ![defconf masquerade rule in srcnat](<hAP lite - NAT Masquerade.png>) |

The default firewall accepts replies and ICMP, drops anything to the router not coming from the LAN, uses FastTrack, and drops new traffic from the WAN that is not port-forwarded.

![Twelve default IPv4 filter rules](<hAP lite - Firewall Filter Rules.png>)

The interfaces: `bridge`, `ether1`–`ether4`, loopback `lo`, `pwr-line1` (power over the line) and `wlan1`. Flag `S` marks bridge ports.

![Interface list with bridge, ether1-4, lo, pwr-line1, wlan1](<hAP lite - Interfaces.png>)

### 2. Ways to reach the router

**WinBox by IP and by MAC.** The Neighbors list shows the router with identity `MikroTik` and RouterOS 7.20.7. Connecting to `192.168.88.1` opens a session by IP; clicking the MAC address opens one without IP.

```routeros
/ip neighbor print
/tool mac-server mac-winbox print
```

| Login by IP | Login by MAC |
|---|---|
| ![Connect to 192.168.88.1](<hAP lite - WinBox Login by IP.png>) | ![Connect to the MAC address from Neighbors](<hAP lite - WinBox Login by MAC.png>) |

| Session by IP | Session by MAC |
|---|---|
| ![Title bar admin@192.168.88.1, Files open](<hAP lite - WinBox Connected by IP.png>) | ![Title bar with the MAC address](<hAP lite - WinBox Connected by MAC.png>) |

**WebFig and Quick Set.** Browser to `http://192.168.88.1`. **Quick Set** uses the template **Home AP** and shows the Wi-Fi name `MikroTik-47F674`, country `indonesia`, Internet by DHCP (`192.168.1.8`, gateway `192.168.1.1`), the firewall switch on, and the LAN `192.168.88.1`. It was only read; **Apply Configuration** was not clicked.

```routeros
/ip service print where name=www
```

| WebFig login | WebFig menus |
|---|---|
| ![WebFig login page](<Browser - WebFig Login.png>) | ![WebFig Advanced view](<Browser - WebFig.png>) |

![Quick Set Home AP template](<Browser - WebFig Quick Set.png>)

**Mobile app.** The phone joined the router's Wi-Fi and opened the MikroTik app. It shows the model RB941-2nD, RouterOS 7.20.7, CPU and memory, one Wi-Fi client, and a warning: **minimum recommended version 7.24.2 or 7.23.4** (security update). Step 6 answers that warning.

<img src="Phone - MikroTik App.jpg" alt="MikroTik app: hAP lite, RouterOS 7.20.7, security update warning" width="300">

**SSH.** From PowerShell on the laptop:

```powershell
ssh admin@192.168.88.1
```

The first try failed with `REMOTE HOST IDENTIFICATION HAS CHANGED`. The laptop had saved the router's SSH key from LAB-13; the reset created a new one. Because the cause was known, the old key was removed with `ssh-keygen -R 192.168.88.1` and the login worked. On a real network, this warning can mean someone is intercepting the connection and must be checked first.

| Host key warning | SSH session (after step 10) |
|---|---|
| ![Host key verification failed](<Laptop - SSH Host Key Changed.png>) | ![RouterOS 7.25.2 banner, prompt admin@hAP](<Laptop - SSH Login.png>) |

**MAC-Telnet and console cable** were not tried: MAC-Telnet needs a second RouterOS device, and the hAP lite has no console port.

### 3. RoMON

WinBox: **Tools → RoMON**, tick **Enabled**, **OK**.

```routeros
/tool romon set enabled=yes
```

RouterOS saved the setting but kept RoMON off with the message **inactivated, not allowed by device-mode** (see step 7).

![RoMON enabled but inactivated by device-mode](<hAP lite - RoMON Device-Mode.png>)

### 4. CLI principles

WinBox: **New Terminal**.

```routeros
sys<Tab>
system/<Tab><Tab>
system/..
system/
backup/<Tab><Tab>
/
/system <F1>
```

| Before Tab | After Tab | Tab twice |
|---|---|---|
| ![sys typed](<hAP lite - CLI Tab Before.png>) | ![completed to system/](<hAP lite - CLI Tab Complete.png>) | ![list of /system commands](<hAP lite - CLI Double Tab.png>) |

| `..` goes up | Into a menu and back to root with `/` |
|---|---|
| ![system/.. returns to the root prompt](<hAP lite - CLI Up One Level.png>) | ![prompt /system>, /system/backup>, then root](<hAP lite - CLI Menu Navigation.png>) |

`?` did not open help in the WinBox terminal: it appeared as a red, invalid character. **F1** did the same job.

| `?` typed as text | F1 help for `/system` |
|---|---|
| ![red question mark after /ip](<hAP lite - CLI Question Mark.png>) | ![/system help list with descriptions](<hAP lite - CLI F1 Help.png>) |

The login banner itself says "Press F1 for help".

![Terminal banner, RouterOS 7.20.7](<hAP lite - CLI Banner.png>)

### 4b. Command history

> Recorded on 2026-12-05 on RouterOS 7.25.2. Nothing is changed.

WinBox: **New Terminal**. Run two commands, then press **↑** twice: the first command comes back on the prompt, ready to run again without retyping.

```routeros
/system identity print
/ip address print
```

![Up arrow brings back system identity print](<hAP lite - CLI History Up Arrow.png>)

Then press **Ctrl+R** and type `ident`. The prompt changes to `[]>`, which marks history search mode, and the matching command `system identity print` appears. **Ctrl+C** leaves search mode without running it.

![Ctrl+R search finds system identity print](<hAP lite - CLI History Search.png>)

### 5. Identity, users and IPv6 defaults

WinBox: **System → Identity**; **System → Users**; **IPv6 → Settings**; **IPv6 → Firewall → Filter Rules**.

```routeros
/system identity set name=hAP-LAB
/user print
/ipv6 settings print
/ipv6 firewall filter print
```

| Identity | Users |
|---|---|
| ![Identity hAP-LAB](<hAP lite - Identity.png>) | ![one user admin, group full](<hAP lite - Users.png>) |

IPv6 is on (**Disable IPv6** unticked) with forwarding and Fast Path allowed. The router accepts redirects and router advertisements only when forwarding is off.

| IPv6 settings | Fast Path and FastTrack counters |
|---|---|
| ![IPv6 forward on, fast path allowed](<hAP lite - IPv6 Settings.png>) | ![IPv6 FastTrack active](<hAP lite - IPv6 Settings Fast Path.png>) |

The default IPv6 firewall has 24 rules: accept replies, ICMPv6, UDP traceroute, DHCPv6 prefix delegation and IPsec, then drop everything else not coming from the LAN, in both `input` and `forward`.

| Rules 0–13 | Rules 10–23 |
|---|---|
| ![IPv6 input rules](<hAP lite - IPv6 Firewall Filter 1.png>) | ![IPv6 forward rules](<hAP lite - IPv6 Firewall Filter 2.png>) |

### 6. Upgrade RouterOS and RouterBOOT

WinBox: **System → Packages → Check For Updates**, channel `stable`, read the changelog, **Download&Install**. After the reboot: **System → RouterBOARD → Upgrade**, then **System → Reboot**.

```routeros
/system package update set channel=stable
/system package update check-for-updates
/system package update install
/system routerboard upgrade
/system reboot
```

| Checking | Changelog of 7.25.2 | Downloading |
|---|---|---|
| ![Installed 7.20.7, finding latest](<hAP lite - Check For Updates.png>) | ![Latest 7.25.2, changelog dated 2026-11-20](<hAP lite - Update Changelog.png>) | ![Downloaded 14 %](<hAP lite - Update Downloading.png>) |

The router rebooted by itself and WinBox lost the session for a moment.

![Connection lost, device not responding during the reboot](<hAP lite - Reboot Connection Lost.png>)

After the reboot both installed packages, `routeros` and `wireless`, were 7.25.2. `hotspot` and `tr069-client` are available extras, not installed.

![Packages routeros and wireless 7.25.2](<hAP lite - Packages After Upgrade.png>)

The firmware stayed at 7.20.7 until **Upgrade** and a second reboot.

| Before | Upgrade done, reboot needed | After the reboot |
|---|---|---|
| ![Current 7.20.7, upgrade 7.25.2](<hAP lite - RouterBOARD Before Upgrade.png>) | ![Firmware upgraded successfully, please reboot](<hAP lite - RouterBOARD Upgraded.png>) | ![Current 7.25.2 equals upgrade 7.25.2](<hAP lite - RouterBOARD Firmware.png>) |

### 7. Device-mode and licence level

WinBox: **New Terminal** for device-mode (WinBox 4.5 has no window for it); **System → License**.

```routeros
/system device-mode print
/system license print
```

Mode `home`. Turned off: `scheduler`, `socks`, `fetch`, `bandwidth-test`, `traffic-gen`, `sniffer`, `romon`, `proxy`, `hotspot`, `email`, `zerotier`, `container`, `partitions`, `routerboard`, `install-any-version`. Allowed: `pptp`, `l2tp`, `ipsec`, `smb`. `allowed-versions` reads `7.23.7+` and `6.49.22+`: the RouterOS versions this device accepts.

![device-mode home with the feature list](<hAP lite - Device-Mode.png>)

Licence level **4**.

![License level 4, software ID and serial blacked out](<hAP lite - License.png>)

### 8. Health and resources

The **System** menu has no **Health** entry: the hAP lite has no voltage or temperature sensors. **System → Resources** was recorded instead (after step 10).

```routeros
/system resource print
```

| System menu without Health | Resources |
|---|---|
| ![System menu: Certificates to Watchdog, no Health](<hAP lite - System Menu No Health.png>) | ![MIPS 24Kc 650 MHz, 32 MiB RAM, 16 MiB storage, smips](<hAP lite - Resources.png>) |

### 9. Edit an export and apply it to a blank router

WinBox: **New Terminal** for the export; drag the file from **Files** to the laptop; change `name=hAP-LAB` to `name=hAP-EDITED` in Notepad; drag `hap-edited.rsc` back into **Files**; **System → Reset Configuration** with **No Default Configuration** ticked and **Run After Reset** `hap-edited.rsc`.

```routeros
/export file=hap-before
/system reset-configuration no-defaults=yes run-after-reset=hap-edited.rsc
```

| Export saved | The one edited line |
|---|---|
| ![export file=hap-before](<hAP lite - Export hap-before.png>) | ![set name=hAP-EDITED](<Notepad - Edited Identity.png>) |

| Both files on the router | Reset with Run After Reset |
|---|---|
| ![hap-before.rsc and hap-edited.rsc in Files](<hAP lite - Files Export.png>) | ![No Default Configuration ticked, run hap-edited.rsc](<hAP lite - Reset Run After Reset.png>) |

After the reboot the router did not appear under **Neighbors** on `ether2`, `ether3` or `ether4`, and `192.168.88.1` did not answer, even with a static address on the laptop.

![Neighbors list empty](<hAP lite - Neighbors Empty After Script.png>)

**Likely cause** (`traced` from [hap-edited.rsc](hap-edited.rsc); the router's log was lost in step 10): the export lists commands in menu order, not in a safe order. Near the top, `/ip neighbor discovery-settings` and `/tool mac-server` limit access to the interface list `LAN`, which is still empty. The bridge, its address and its `LAN` membership come much later, after the `wlan1` settings. At boot `wlan1` is often not ready yet, so its command fails and the script stops. The router is left with no IP address and MAC access limited to an empty list. The usual fixes are a `:delay` at the top of the script, or applying the file with `/import` on a running router.

### 10. Netinstall, then back to the default configuration

On the laptop:

1. Download **Netinstall (Win64)** and, for the same version, `routeros-7.25.2-smips.npk` plus `wireless-7.25.2-smips.npk` from the extra packages.
2. Set the laptop's Ethernet to a static `192.168.88.2/24`, turn Wi-Fi off, unplug the home router, and cable the laptop to `ether1`.
3. Run Netinstall as administrator. **Net booting**: tick **Boot Server enabled**, client IP `192.168.88.3`.
4. Unplug the hAP lite, hold the reset button, plug it in, and keep holding until `RB941` appears in the list.
5. Select the router, **Browse** to the package folder, tick both packages, **Install**.

| Netinstall download page | Waiting, no router yet |
|---|---|
| ![Netinstall and Flashfig on the MikroTik downloads page](<Browser - Netinstall Download.png>) | ![Netinstall lists only the PC's disks](<Netinstall - Waiting.png>) |

| Boot server settings | Router found in Etherboot, architecture smips |
|---|---|
| ![Boot Server enabled, client 192.168.88.3](<Netinstall - Net Booting.png>) | ![RB941 Ready, smips](<Netinstall - Router Detected.png>) |

![Installation finished successfully, routeros and wireless 7.25.2 smips](<Netinstall - Installation Finished.png>)

**Apply default config** was left unticked, so the router came back with RouterOS 7.25.2 and no configuration: identity `hAP`, no IPv4 address (`0.0.0.0`). With no configuration, discovery answers on every port, so it was visible even from `ether1`.

| Neighbors after Netinstall | Logged in by MAC, empty router |
|---|---|
| ![Three entries identity hAP, version 7.25.2, one with 0.0.0.0](<hAP lite - Neighbors After Netinstall.png>) | ![Session to hAP, RouterOS 7.25.2](<hAP lite - Login After Netinstall.png>) |

A normal reset then restored the default configuration.

```routeros
/system reset-configuration
```

| Reset, every option unticked | Default configuration again |
|---|---|
| ![Reset Configuration on 7.25.2](<hAP lite - Reset To Defaults.png>) | ![RouterOS Default Configuration window](<hAP lite - Default Configuration After Reset.png>) |

![192.168.88.1 on bridge, dynamic address on ether1](<hAP lite - IP Address After Reset.png>)

### 11. Final export

```routeros
/export file=LAB-14
/system backup save name=LAB-14 dont-encrypt=yes
```

[LAB-14.rsc](LAB-14.rsc) is the default configuration of RouterOS 7.25.2 on the hAP lite. Compared with `hap-before.rsc` (7.20.7 plus this lab's changes), it has no identity, RoMON or SSH key lines, and the 7.25.2 default adds `add-dns-entries=yes` to neighbor discovery and the DHCP server.

## 📊 Results

All results are `recorded`: screenshots and exports from the lab run on 2026-12-04.

| Test | Result |
|---|---|
| Default configuration | `192.168.88.1/24` on `bridge`, DHCP server, DHCP client on `ether1`, masquerade, 12 IPv4 and 24 IPv6 filter rules |
| WinBox by IP / by MAC | Both connected |
| WebFig and Quick Set | Login and Home AP page shown |
| Mobile app | Connected; security update warning for 7.20.7 |
| SSH | Failed on an old host key; worked after removing it |
| RoMON | Not allowed by device-mode |
| CLI | Tab, double Tab, F1, `..`, `/` worked; `?` did not |
| RouterOS upgrade | 7.20.7 (long-term) → 7.25.2 (stable) |
| RouterBOOT upgrade | 7.20.7 → 7.25.2 after a second reboot |
| Device-mode | `home`, 15 features off |
| Licence level | 4 |
| Health | No sensors; Resources: 650 MHz CPU, 32 MiB RAM, 16 MiB storage |
| Edited export on a blank router | Router unreachable by MAC and IP |
| Netinstall | `routeros` and `wireless` 7.25.2 installed, status Done |
| Reset after Netinstall | Default configuration restored |

## 🛠️ Troubleshooting

| Symptom | Cause | Solution |
|---|---|---|
| `REMOTE HOST IDENTIFICATION HAS CHANGED` on SSH | The reset made a new SSH host key; the laptop kept the old one | `ssh-keygen -R 192.168.88.1`, then connect and accept the new key |
| `?` shows as a red character | The WinBox terminal reads `?` as text | Press **F1** |
| Router missing from Neighbors after Run After Reset | Script stopped before the LAN existed (step 9) | Netinstall, or hold the reset button at power-on to restore the default configuration |
| Netinstall lists no packages | Wrong folder, or no `.npk` files in it | **Browse** to the folder holding the `.npk` files |
| Wrong packages for the router | hAP lite is `smips`, not `mipsbe` | Read the **Architecture** column in Netinstall or **System → Resources** |
| No Wi-Fi after Netinstall | On RouterOS 7 the hAP lite's Wi-Fi driver is the separate `wireless` package | Install `wireless-<version>-smips.npk` with `routeros` |
| Router does not appear in Netinstall | Wrong port, firewall, or wrong network adapter | Cable to `ether1`, allow Netinstall in Windows Firewall, turn off Wi-Fi and virtual adapters, run as administrator |
| Router does not appear in Neighbors from `ether1` | Default configuration allows discovery only on the LAN | Use `ether2`–`ether4` |
| Router has no IP after Netinstall | **Apply default config** was not ticked | Tick it, or reset the configuration afterwards |

## ⚠️ Limitations

- One RouterBOARD: RoMON across routers and MAC-Telnet were not tested (RoMON is also blocked by device-mode `home`).
- Device-mode was read, not changed; changing it needs the physical button press.
- No console port on the hAP lite.
- No health sensors on the hAP lite.
- Flashfig was not tried.
- The cause of the step 9 lockout is traced from the script; the router log was erased by Netinstall.

## 💡 Lessons learned

- A reset changes the SSH host key. Expect the warning after a reset; anywhere else, treat it as an alarm.
- Upgrading RouterOS does not upgrade RouterBOOT. Check `Current Firmware` against `Upgrade Firmware` after every upgrade.
- Device-mode `home` explains features that "do not work" on a home device, such as RoMON.
- An export is not a safe boot script. Commands run in menu order and stop at the first error; add a delay or import it on a running router.
- Keep Netinstall and the matching `.npk` files ready before experimenting. They turned a locked router into a working one in minutes.
- Download packages for the architecture the router reports (`smips` here), and include the `wireless` package on older Wi-Fi devices.

## 📖 Glossary

| Term | Meaning |
|---|---|
| **Command history** | The list of earlier CLI commands, recalled with ↑ or searched with Ctrl+R. |
| **hAP lite (RB941-2nD)** | A small MikroTik router with four Ethernet ports and a 2.4 GHz Wi-Fi radio. |
| **RouterBOARD** | MikroTik's name for its own router hardware. |
| **RouterOS** | The operating system on MikroTik routers. |
| **CHR** | Cloud Hosted Router: RouterOS as a virtual machine, used in the GNS3 labs. |
| **Default configuration (`defconf`)** | Factory settings script that makes a new router usable at home. |
| **Reset Configuration** | Erases the settings and, unless told otherwise, runs the default script again. |
| **Run After Reset** | Runs a chosen script on the empty router instead of the default one. |
| **WinBox** | MikroTik's graphical Windows program for configuring a router. |
| **MAC-WinBox** | WinBox connecting by MAC address, without an IP address. |
| **Neighbors / neighbor discovery** | List of MikroTik devices found on the same cable or network. |
| **WebFig** | WinBox's menus in a web browser. |
| **Quick Set** | One-page setup for the most common settings. |
| **SSH / host key** | Encrypted remote terminal; the host key is the router's identity that the laptop remembers. |
| **MAC-Telnet** | Text terminal to a MikroTik device by MAC address. |
| **Console port** | Serial port for a cable terminal; missing on the hAP lite. |
| **RoMON** | Router Management Overlay Network: reaching routers through other routers by MAC. |
| **CLI** | Command-line interface: configuring the router by typing commands. |
| **Tab completion / F1** | Tab finishes or lists commands; F1 shows help. |
| **Identity** | The router's name, shown in WinBox and the prompt. |
| **IPv4 / IPv6** | The two versions of IP addresses; IPv6 addresses are longer, such as `fe80::…`. |
| **Link-local address** | IPv6 address (`fe80::…`) that every interface makes for itself; works only on its own cable. |
| **MAC address** | The hardware address of a network interface. |
| **IP address, `/24`** | The logical address of a device; `/24` means the first three numbers name the network. |
| **Bridge / bridge port** | A bridge joins interfaces into one switch; each member is a port. |
| **Interface list (LAN, WAN)** | Named groups of interfaces used by firewall and access rules. |
| **DHCP server / client** | The server hands out addresses; the client asks for one. |
| **NAT masquerade** | Replaces LAN addresses with the router's WAN address on the way out. |
| **Firewall filter, `input` / `forward`** | Allow or drop rules; `input` is traffic to the router, `forward` is traffic through it. |
| **ICMP / ICMPv6** | Control messages of IPv4 and IPv6, used by ping and traceroute. |
| **IPsec** | Standard for encrypted tunnels between networks. |
| **DHCPv6 prefix delegation** | An ISP handing a router a block of IPv6 addresses for its LAN. |
| **FastTrack / Fast Path** | Shortcuts that skip most firewall checks for known connections, to save CPU. |
| **Package (`.npk`)** | A RouterOS software part, such as `routeros` or `wireless`. |
| **Channel (long-term, stable)** | Update track; long-term changes least, stable gets fixes sooner. |
| **Changelog** | List of changes in a new version. |
| **RouterBOOT / firmware** | The boot program that starts RouterOS, upgraded separately. |
| **Device-mode** | Safety switch that turns off risky features; changing it needs physical access. |
| **Licence level / software ID** | Feature level of RouterOS on this device, tied to its software ID. |
| **Health / Resources** | Sensor readings (voltage, temperature) / CPU, memory, storage and uptime. |
| **Export (`.rsc`) / backup (`.backup`)** | Export is a readable command file; backup is a binary copy for restoring the same router. |
| **Netinstall** | Program that erases a RouterBOARD and installs RouterOS over Ethernet. |
| **Etherboot** | Start mode in which the router loads its system from the network. |
| **Architecture (`smips`, `mipsbe`)** | Processor family; packages must match it. |
| **Flashfig** | Tool that sends one configuration to many new MikroTik devices. |

## 🗂️ Files

| File | Content |
|---|---|
| [LAB-14.rsc](LAB-14.rsc) | Final export: default configuration on RouterOS 7.25.2 |
| [hap-before.rsc](hap-before.rsc) | Export before step 9 (identity `hAP-LAB`, RoMON on) |
| [hap-edited.rsc](hap-edited.rsc) | The same file with one changed line, used in step 9 |
| `*.png`, `*.jpg` | Configuration and test screenshots |

In the exports and screenshots the router's MAC address, IPv6 link-local address, serial number and software ID are replaced by `<ROUTER_MAC>`, `<SERIAL>` and `<SOFTWARE_ID>` or blacked out. The binary backup is not published because it can hold passwords.

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-13 — Wireless with hAP lite](../LAB-13%20Wireless%20with%20hAP%20lite/)
