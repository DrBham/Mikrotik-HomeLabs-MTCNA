# LAB-08 — RouterOS Management and Backup

**Read-only users, synchronized clocks, daily backups, and a restore that proves the backups work.**

**Status:** Completed · **Tested on:** GNS3 2.2.61, MikroTik CHR RouterOS 7.21.5 (long-term), WinBox 4 · **Evidence:** recorded (2026-11-30)
**Skills:** users and groups, management services, clock and NTP, packages, scripts and scheduler, backup vs export, reset and restore

![Lab topology: ISP, HQ with PC1 and PC3, BRANCH with PC2](<Topology.png>)

## 📝 Plain summary

A router that works is not yet a router that is well managed. This lab adds the daily housekeeping of a small office: a read-only account for monitoring staff, the same correct time on every router, an automatic daily backup, and a proof that a backup can bring a router back after it has been wiped.

| Step | What was done | Result |
|---|---|---|
| 1 | Created a read-only user group and user `noc` | `noc` can look but is refused when it tries to change things |
| 2 | Checked which management services are open | Only WinBox and SSH, only from the management network |
| 3 | Set the time zone and NTP on all three routers | HQ and BRANCH take their time from the ISP router |
| 4 | Recorded the RouterOS version and hardware | 7.21.5 long-term, x86_64, 256 MiB RAM |
| 5 | Wrote a backup script and scheduled it daily (extra, beyond the MTCNA outline) | Backup files created; next run planned for 02:00 |
| 6 | Wiped HQ and rebuilt it from a text export | The import stopped halfway: an important lesson |
| 7 | Tested restoring from a binary backup | A test change disappeared after the restore |
| 8 | Rebuilt HQ from the automatic backup | Full configuration and users back |

## 🗺️ Topology

No new devices or cables. The lab runs on the LAB-07 network: ISP, HQ with its bridged LAN (PC1 and PC3), and BRANCH with PC2. All management is done over each router's `ether1`.

## 📚 Theory

### Users, groups and policies

Every login on a RouterOS router belongs to a **group**. The group holds the **policies**, the list of things its members may do. The principle is **least privilege**: give each person only the rights their job needs.

| Policy used in this lab | Allows |
|---|---|
| `read` | Viewing the configuration |
| `winbox` | Logging in with WinBox |
| `ssh` | Logging in with SSH |
| `test` | Running test tools such as ping and traceroute |
| `write` (not given to `noc`) | Changing the configuration |

The built-in `admin` account stays in this lab on purpose: it is a training network that others rebuild on their own computers.

### Management services

A **service** is a program on the router that waits for logins on a network **port** (WinBox on 8291, SSH on 22, Telnet on 23, web on 80). Each open service is a door. In LAB-06 all unused services were switched off and WinBox and SSH were limited to the management network `192.168.56.0/24`. This lab only checks that this is still true.

### Clock, time zone and NTP

Logs and schedules are only useful when every router shows the same, correct time. Otherwise "the link failed at 10:00 on HQ" cannot be matched with what BRANCH logged.

- **Time zone**: the router stores time in UTC and shows it in the chosen zone. Here `Asia/Makassar` (UTC+08:00).
- **NTP** (Network Time Protocol): a **client** asks a **server** for the time and keeps adjusting its clock.
- **Stratum**: the distance from an accurate clock. A server that trusts its own clock announces a stratum (5 here); its clients are one step further away (6).
- **Use Local Clock**: tells an NTP server with no upstream source to serve its own clock. Without it, the server does not answer as a trusted source and clients stay in `waiting`.

### Packages and versions

RouterOS is installed as a **package**. Its version and the hardware architecture must match any upgrade file. MikroTik publishes several release channels; **long-term** (7.21.5 here) favours stability, **stable** (7.25.2 was offered) gets features sooner. The lab has no real Internet upstream, so the router was not upgraded.

### Scripts and scheduler (extra)

> [!NOTE]
> Scripts and the scheduler are not part of the MTCNA course outline (2026). They are kept here because they automate the backups that the outline does cover.

A **script** is a saved list of commands. The **scheduler** runs a script at a set time and repeats it after an **interval**. An interval of `00:00:00` means "run once", so a daily job needs `1d 00:00:00`.

### Backup vs export

| | `.backup` (binary backup) | `.rsc` (text export) |
|---|---|---|
| Readable by people | No | Yes |
| Contains users and passwords | Yes | No |
| Restore method | **Files → Restore**; the router reboots into that state | Run the commands again, for example with **Run After Reset** |
| Best for | Getting the same router back exactly | Reading, comparing and rebuilding configurations |
| Safe to publish | No | Yes, after review |

### Reset Configuration

**System → Reset Configuration** erases the configuration. The options used here:

| Option | Meaning |
|---|---|
| No Default Configuration | Start completely empty, without MikroTik's factory settings |
| Do Not Backup | Do not save an automatic backup before erasing |
| Keep users (left unticked) | Users are erased too |
| Run After Reset | A `.rsc` file to run once the router has started empty |

A `.rsc` file runs line by line and **stops at the first error**. Every line after it is skipped, so the Log must always be checked after an import.

## 🚀 Rebuild and verify

> Steps and expected results are `traced` from the recorded lab run below; they were not re-run while writing this page.

**You need:** the LAB-07 setup.

1. Run steps 1–3 below (user group `noc`, services check, clock and NTP).
   ✅ `noc` is refused with `not enough permissions`; NTP clients on HQ and BRANCH show `synchronized`.
2. Run step 5 (backup script and scheduler).
   ✅ **Files** lists `auto-backup.backup` and `auto-export.rsc`; **Next Run** shows the next 02:00.
3. Run step 7 (backup, test change, restore).
   ✅ After the reboot the test address is gone.

**Reset:** `/system backup load name=auto-backup`.

## 🔧 Configuration

The configuration was done in WinBox. Each step lists the WinBox path, the equivalent CLI, and a screenshot of the result.

### 1. Read-only user `noc` (HQ)

WinBox: **System → Users → Groups → New**, then **Users → New**.

```routeros
/user group add name=noc policy=read,winbox,ssh,test
/user add name=noc group=noc password=<NOC_PASSWORD>
```

| Group `noc` | User `noc` |
|---|---|
| ![Group noc with read, winbox, ssh and test](<HQ - User Group noc.png>) | ![New user noc in group noc](<HQ - New User noc.png>) |

Logged in as `noc`, opening a terminal is refused with `not enough permissions`.

![WinBox logged in as noc showing Terminal: not enough permissions](<HQ - noc Not Enough Permissions.png>)

### 2. Management services (HQ)

WinBox: **IP → Services**. Only `ssh` and `winbox` are enabled, both limited to `192.168.56.0/24`. Entries flagged `D` are services in use by other features (DNS resolver, DHCP), and `Dc` lines are the open WinBox sessions.

```routeros
/ip service print
```

![IP services with only winbox and ssh enabled from 192.168.56.0/24](<HQ - IP Services.png>)

### 3. Clock and NTP (ISP, HQ, BRANCH)

WinBox: **System → Clock** on all three routers, **System → NTP Server** on the ISP, **System → NTP Client** on HQ and BRANCH.

```routeros
# All routers
/system clock set time-zone-autodetect=no time-zone-name=Asia/Makassar
# ISP
/system ntp server set enabled=yes use-local-clock=yes
# HQ and BRANCH
/system ntp client set enabled=yes servers=192.168.100.1
```

| HQ clock | BRANCH clock | ISP clock |
|---|---|---|
| ![HQ clock in Asia/Makassar, GMT +08:00](<HQ - Clock.png>) | ![BRANCH clock in Asia/Makassar](<BRANCH - Clock.png>) | ![ISP clock in Asia/Makassar](<ISP - Clock.png>) |

![ISP NTP server enabled with Use Local Clock, stratum 5](<ISP - NTP Server.png>)

| HQ NTP client | BRANCH NTP client |
|---|---|
| ![HQ NTP client synchronized to 192.168.100.1, stratum 6](<HQ - NTP Client.png>) | ![BRANCH NTP client synchronized to 192.168.100.1, stratum 6](<BRANCH - NTP Client.png>) |

### 4. Packages and resources (HQ)

WinBox: **System → Packages** and **System → Resources**.

```routeros
/system package print
/system resource print
```

| Packages | Resources |
|---|---|
| ![Package routeros 7.21.5](<HQ - Packages.png>) | ![Resources: x86_64, 256 MiB RAM, 89.2 MiB disk, 7.21.5 long-term](<HQ - Resources.png>) |

### 5. Backup script and daily schedule (HQ) — extra, beyond the MTCNA outline

WinBox: **System → Scripts → New**, **Run Script**, then **System → Scheduler → New**.

```routeros
/system script add name=backup-script \
    source="/system backup save name=auto-backup\n/export file=auto-export"
/system script run backup-script
/system scheduler add name=daily-backup start-time=02:00:00 interval=1d on-event=backup-script
```

| Script | Run Script |
|---|---|
| ![backup-script with two commands](<HQ - Backup Script.png>) | ![Script run count 1, Action Run Script ok](<HQ - Run Script.png>) |

The run left both files:

![Files list with auto-backup.backup and auto-export.rsc](<HQ - Files Auto Backup.png>)

![Scheduler daily-backup, interval 1d, next run 2026-12-01 02:00](<HQ - Scheduler.png>)

### 6. Wipe HQ and rebuild it from the text export

WinBox: **System → Reset Configuration** with **No Default Configuration**, **Do Not Backup**, and **Run After Reset** `LAB-07.rsc`.

```routeros
/system reset-configuration no-defaults=yes skip-backup=yes run-after-reset=LAB-07.rsc
```

![Reset Configuration with Run After Reset LAB-07.rsc](<HQ - Reset Configuration.png>)

After the reboot the Log shows the import adding the pool, DHCP server, bridge and address, then `error while running run-after-reset script: failure: dhcp-client ...`. The script stopped there, so the WAN client, DNS, firewall, NAT and the route to BRANCH were never created.

![Log with the run-after-reset error at the DHCP client line](<HQ - Log Import Error.png>)

### 7. Restore from a binary backup

A backup is taken, a test change is made, and the backup is restored.

WinBox: **Files → Backup**, **IP → Addresses → New**, then **Files → Restore**.

```routeros
/system backup save name=before-change
/ip address add address=99.99.99.1/24 interface=ether5 comment="test change"
/system backup load name=before-change
```

| Backup | Test change |
|---|---|
| ![Backup named before-change](<HQ - Backup Before Change.png>) | ![Test address 99.99.99.1/24 on ether5](<HQ - Test Change Address.png>) |

![Restore of before-change.backup](<HQ - Restore Backup.png>)

After the reboot the test address is gone:

![Address list without the test address](<HQ - IP Address After Backup Restore.png>)

### 8. Rebuild HQ from the automatic backup

`auto-backup.backup` from step 5 was taken before the reset, so restoring it brings HQ back in full, including the `noc` user that a text export cannot carry.

WinBox: **Files → `auto-backup.backup` → Restore**.

```routeros
/system backup load name=auto-backup
```

| Addresses, with the WAN back on `ether3` | Users `admin` and `noc` |
|---|---|
| ![IP addresses with LAN, management and WAN](<HQ - IP Address After Restore.png>) | ![Users admin and noc after restore](<HQ - Users After Restore.png>) |

![Firewall filter with all twelve rules back](<HQ - Firewall After Restore.png>)

The scheduler, created after that backup, was added again (step 5).

### 9. Backup and export

```routeros
/export file=LAB-08
/system backup save name=LAB-08
```

![HQ export and backup](<HQ - Backup & Export.png>)

## 📊 Results

All results are `recorded`: screenshots and exports from the lab run on 2026-11-30.

| Test | Result |
|---|---|
| `noc` user | Can log in and view; terminal refused with `not enough permissions` |
| Management services | Only WinBox and SSH, from `192.168.56.0/24` |
| Time | All routers on `Asia/Makassar`; HQ and BRANCH `synchronized` to `192.168.100.1`, stratum 6 |
| Backup script | `auto-backup.backup` (28.6 KiB) and `auto-export.rsc` (3,776 B) created |
| Scheduler | Daily at 02:00, next run 2026-12-01 |
| Rebuild from `.rsc` after reset | Stopped at the DHCP client line; partial configuration only |
| Restore from `.backup` | Test change removed; HQ fully recovered with users |

## 🛠️ Troubleshooting

| Symptom | Cause | Solution |
|---|---|---|
| HQ and BRANCH NTP clients stay `waiting` | The ISP NTP server had no time source and did not answer as a trusted server | Tick **Use Local Clock** on the ISP NTP server |
| BRANCH still `waiting` after that change | The client had given up before the server was fixed | Disable and enable the NTP client; it synchronized within a minute |
| Import after reset stopped halfway | A `.rsc` file stops at its first failing line (the DHCP client) | Check the Log after every import; recover with a `.backup`, which restores the exact state |
| Scheduler would run only once | Interval left at `00:00:00` | Set the interval to `1d 00:00:00`; **Next Run** shows the following day |
| No `ping` policy for the user group | RouterOS 7 has no separate `ping` policy | Use `test`, which covers ping and traceroute |

## ⚠️ Limitations

- The built-in `admin` account stays enabled on purpose: others rebuild this lab on their own PCs.
- RouterOS was not upgraded: the lab has no real Internet upstream (7.25.2 was offered).
- Rebuilding HQ from a `.rsc` export after a reset stopped at the first failing line; the full recovery used a `.backup`.

## 💡 Lessons learned

- A read-only account is the safe default for anyone who only needs to look.
- An NTP server without an upstream source must be told to trust its own clock.
- A schedule needs an interval; `00:00:00` means once.
- A text export is good for reading and rebuilding, but it does not carry users and an import stops at the first error.
- A backup is only proven once it has been restored.

## 📖 Glossary

| Term | Meaning |
|---|---|
| **Router** | A device that connects networks and forwards traffic between them. |
| **CHR** | Cloud Hosted Router: MikroTik RouterOS running as a virtual machine. |
| **GNS3** | Software that simulates a network of routers and PCs on one computer. |
| **WinBox** | MikroTik's graphical tool for configuring a router. |
| **CLI / Terminal** | Configuring the router by typing commands. |
| **IP address** | The address of a device in a network, for example `192.168.10.1`. |
| **Management network** | The separate network (`192.168.56.0/24`) used only to log in to the routers. |
| **LAN / WAN** | LAN is the office network behind the router; WAN is the link towards the provider. |
| **DHCP client** | Lets an interface get its IP address automatically (HQ's WAN `ether3`). |
| **Bridge (`bridge-lan`)** | A software switch that joins several router ports into one LAN (built in LAB-07). |
| **Firewall rule** | An allow or drop decision for matching traffic. |
| **Log** | The router's diary of events and errors. |
| **Reboot** | Restarting the router. |
| **KiB / MiB** | Units of size: 1 KiB = 1,024 bytes, 1 MiB = 1,024 KiB. |

## 🗂️ Files

| File | Content |
|---|---|
| [LAB-08.rsc](LAB-08.rsc) | Final CHR-HQ-1 export |
| [auto-export.rsc](auto-export.rsc) | Export written by the backup script |
| `*.png` | Configuration and test screenshots |

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-07](../LAB-07%20Bridging%20and%20ARP/) · Next: [LAB-09 — QoS and Bandwidth Management](../LAB-09%20QoS%20and%20Bandwidth%20Management/)
