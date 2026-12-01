# LAB-14 — Device Management with hAP lite

**Status:** Planned — guide ready, not yet performed · **Evidence:** none yet; commands are `traced` from RouterOS documentation and earlier labs and have not been run
**Platform:** MikroTik hAP lite (RB941-2nD), WinBox, WebFig, MikroTik mobile app, Netinstall; home network with Internet
**Skills (MTCNA Module 1 topics that need real hardware):** default configuration, Quick Set, WebFig, MAC-WinBox and MAC-Telnet, RoMON, CLI principles, IPv6 defaults, upgrading RouterOS and RouterBOOT, device-mode, license level, editing an export, reset, Netinstall, Flashfig

## 📝 Goal

The GNS3 labs run RouterOS as a virtual machine (CHR). Some Module 1 topics only exist on a physical RouterBOARD: factory defaults, firmware, device-mode, licence level and reinstallation. This lab covers them on the hAP lite. It can be done before or after LAB-13.

> [!WARNING]
> Reset, Netinstall and Flashfig **erase the device**. Save a `.backup` and an export of the hAP lite to your PC first, and keep a cable connection to `ether2`–`ether4` during every step.

## 🗺️ Topology

```text
Home router (Internet) ── ether1 [hAP lite] ether2 ── laptop
```

## 🔧 Steps

### 1. Default configuration and first login

Reset to the factory configuration (**System → Reset Configuration**, leave **No Default Configuration** unticked), then log in from the laptop on `ether2`.

```routeros
/system default-configuration print
/system reset-configuration
```

Record: default LAN address `192.168.88.1/24`, DHCP server on the bridge, DHCP client and masquerade on `ether1`, default firewall, and whether a password is required (printed on the sticker of newer devices).

### 2. Ways to access the router

| Method | How |
|---|---|
| WinBox by IP | Connect to `192.168.88.1` |
| WinBox by MAC (MAC-WinBox) | **Neighbors** tab, click the MAC address; works without an IP address |
| WebFig | Browser to `http://192.168.88.1` |
| Quick Set | WinBox or WebFig **Quick Set**: one page for Internet, LAN, Wi-Fi and password |
| Mobile app | MikroTik app on the phone over Wi-Fi |
| MAC-Telnet | From another RouterOS device: `/tool mac-telnet <MAC>` (theory if none is available) |
| SSH | `ssh admin@192.168.88.1` from the laptop |
| Console cable | Not available on the hAP lite (theory) |

Screenshot each method you used.

### 3. RoMON

**RoMON** (Router Management Overlay Network) reaches MikroTik devices through other MikroTik devices, even without IP. With one RouterBOARD, enable it and show the settings; reaching a second device through it needs another RoMON router.

```routeros
/tool romon set enabled=yes
/tool romon print
```

### 4. CLI principles

In **New Terminal**: press `<Tab>` to complete a command, double `<Tab>` to list options, `F1` (or `?`) for help, `↑` for command history, `/` to return to the root menu, and `..` to go up one level. Record one example of each.

### 5. Identity, logins and IPv6 defaults

```routeros
/system identity set name=hAP-LAB
/user print
/ipv6 settings print
/ipv6 firewall filter print
```

Record which IPv6 features are on by default and which default IPv6 firewall rules exist.

### 6. Upgrade RouterOS and RouterBOOT

**System → Packages → Check For Updates**: note the channel (long-term, stable, testing), read the **changelog**, then **Download & Install**. After the reboot, upgrade the firmware:

```routeros
/system package update check-for-updates
/system package print
/system routerboard print
/system routerboard upgrade
/system reboot
```

Expected: `current-firmware` equals `upgrade-firmware` after the second reboot. Note the package types (main `routeros` package and optional extra packages).

### 7. Device-mode and licence level

**Device-mode** limits risky features (for example scheduler or socks) on home devices; changing it needs a physical button press.

```routeros
/system device-mode print
/system license print
```

Record the mode and the licence level (RouterBOARDs ship with a fixed level; CHR in the other labs uses a different licence model).

### 8. Edit an export file

```routeros
/export file=hap-before
```

Download `hap-before.rsc`, change one comment or the identity in a text editor, upload it as `hap-edited.rsc`, and apply it on a blank configuration:

```routeros
/system reset-configuration no-defaults=yes skip-backup=yes run-after-reset=hap-edited.rsc
```

Check the Log for errors (see LAB-08: an import stops at its first failing line).

### 9. Netinstall

**Netinstall** reinstalls RouterOS from a Windows PC over Ethernet, used when a device no longer boots or its password is lost.

1. Download **Netinstall** and the matching `routeros-<VERSION>-mipsbe.npk` from mikrotik.com.
2. Give the laptop a static address, start Netinstall, set the boot server address.
3. Power the hAP lite with the reset button held until it appears in Netinstall, select it and click **Install**.

Record the steps and the version installed.

### 10. Flashfig (theory)

**Flashfig** applies a prepared configuration to many new MikroTik devices at once, as they are powered up. Describe when it is useful; trying it is optional.

### 11. Health and sources of information

```routeros
/system health print
```

Record the voltage and temperature values available on the hAP lite (CHR has none). List where help is found: the official manual, the MikroTik forum, and distributor or consultant support.

## 📷 Evidence to capture

| File name | Shows |
|---|---|
| `hAP - Default Configuration.png` | Default config after reset |
| `hAP - MAC-WinBox.png`, `hAP - WebFig.png`, `hAP - Quick Set.png`, `hAP - Mobile App.png` | Access methods |
| `hAP - RoMON.png` | RoMON settings |
| `hAP - CLI Tab Help.png` | Tab completion and help |
| `hAP - IPv6 Settings.png` | IPv6 defaults |
| `hAP - Packages Update.png`, `hAP - RouterBOARD Firmware.png` | Upgrade results |
| `hAP - Device-Mode.png`, `hAP - License.png` | Device-mode and licence level |
| `hAP - Edited Export Import.png` | Edited export applied, log without errors |
| `hAP - Netinstall.png` | Netinstall finished |
| `hAP - Health.png` | Voltage and temperature |
| `LAB-14.rsc` | Final export |

## ✅ Done when

- [ ] Default configuration recorded and every access method tried or explained.
- [ ] RouterOS and RouterBOOT upgraded, versions recorded.
- [ ] Device-mode, licence level and IPv6 defaults recorded.
- [ ] Edited export applied on a blank configuration.
- [ ] Netinstall completed.
- [ ] README rewritten as a completed lab with theory and glossary.

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-13](../LAB-13%20Wireless%20with%20hAP%20lite/)
