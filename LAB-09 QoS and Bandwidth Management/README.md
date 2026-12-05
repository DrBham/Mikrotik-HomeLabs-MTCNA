# LAB-09 — QoS and Bandwidth Management

**The provider router limits and shares customer bandwidth, proven with real speed tests.**

**Status:** Completed · **Tested on:** GNS3 2.2.61, MikroTik CHR RouterOS 7.21.5 (long-term), WinBox 4 · **Evidence:** recorded (2026-12-01)
**Skills:** simple queues, max-limit, burst, PCQ, destinations, limit-at, parent queues, PCQ queue size, bandwidth testing

```mermaid
flowchart LR
    B[BRANCH 192.168.100.253] --> S[Switch1]
    H[HQ 192.168.100.254] --> S
    S --> I[ISP 192.168.100.1<br/>queues + BTest Server]
    classDef cust fill:#DBEAFE,stroke:#2563EB,color:#1E3A8A
    classDef isp fill:#FEF3C7,stroke:#D97706,color:#78350F
    class B,H cust
    class I isp
```

HQ and BRANCH are the customers; the queues and the speed-test server run on the ISP.

## 📝 Plain summary

An Internet provider sells plans: 10 Mbps for one customer, 50 Mbps for another. This lab makes the lab's ISP router act like that provider. It limits how fast its two customers, HQ and BRANCH, may send and receive, and every limit is proven with a real speed test.

| Step | What was done | Result |
|---|---|---|
| 1 | Turned on the speed-test server on the ISP | BRANCH and HQ can measure their speed to the ISP |
| 2 | Measured BRANCH with no limit | About 1,016 / 991 kbps |
| 3 | Limited BRANCH to 256k up / 512k down | 211 / 466 kbps |
| 4 | Allowed short bursts above the limit | A short jump at the start, then back to about 256k |
| 5 | Shared 512k between HQ and BRANCH with PCQ | Each customer about 100–128 kbps |
| 6 | Limited BRANCH only towards one destination | 206 / 220 kbps to the ISP; full speed once the queue no longer matched |
| 7 | Guaranteed each customer a minimum share | Both busy: BRANCH 127 / 113 kbps (128k guaranteed), HQ 347 / 366 kbps (384k guaranteed) |
| 8 | Checked how much traffic a PCQ queue may hold | 50 KiB per customer |
| 9 | Turned the test server off and saved the configuration | ISP export and backup |

## 🗺️ Topology

No new devices. HQ (`192.168.100.254`) and BRANCH (`192.168.100.253`) are the customers of the ISP (`192.168.100.1`) on the transit network. The queues run on the ISP, and the speed tests are started on HQ and BRANCH.

## 📚 Theory

### Bandwidth and kbps

**Bandwidth** is how much data a link carries per second. It is measured in bits per second: **kbps** (thousand), **Mbps** (million). **Upload** is data a device sends; **download** is data it receives.

### QoS and queues

**QoS** (Quality of Service) means deciding who gets how much of a link. A router does this with **queues**: packets wait in line and leave no faster than the configured rate. Packets that arrive faster than they can leave are held back or dropped, so the sender slows down.

### Simple queue

A **simple queue** limits the traffic of one **target**: an IP address or a network. Its main values:

| Setting | Meaning |
|---|---|
| Target | Whose traffic is limited, here `192.168.100.253/32` (BRANCH) |
| Max Limit | The top speed, written **upload/download from the target's point of view** |

Simple queues are checked from top to bottom, and traffic is counted in the first queue whose target matches.

### Burst

**Burst** lets a target go faster for a short time, so that short tasks such as opening a web page feel quick, while long downloads are held to the normal limit.

| Setting | Meaning |
|---|---|
| Burst Limit | The highest speed allowed during a burst (512k) |
| Burst Threshold | Burst is allowed only while the average speed is below this (192k) |
| Burst Time | The period over which that average is calculated (16 s) |

At the start of a transfer the average is low, so the burst speed is allowed. As the average climbs above the threshold, the speed falls back to Max Limit.

### PCQ

**PCQ** (Per Connection Queue) splits one queue into a small sub-queue for **every address** it sees, so one customer cannot take the whole link.

| Setting | Meaning |
|---|---|
| Kind `pcq` | Queue type that creates the sub-queues |
| Rate | Speed for each sub-queue (128k per customer) |
| Classifier | How traffic is split: **Src. Address** for upload (one sub-queue per sender), **Dst. Address** for download (one per receiver) |

A simple queue then uses `pcq-up` for upload and `pcq-down` for download, with an overall Max Limit (512k) above them.

### Destinations

A simple queue can also name a **Dst.** (destination). Then it only counts traffic between the target and that destination; traffic from the same target to anywhere else is not limited by it.

### limit-at and parent queues

**Max Limit** is the ceiling; **Limit At** is the guaranteed floor, also called CIR (Committed Information Rate). Guarantees need a **parent** queue that holds the total: each **child** queue below it always gets its Limit At when the link is busy, and when others are idle it may borrow spare bandwidth up to its own Max Limit.

| Queue | Limit At | Max Limit |
|---|---|---|
| `ALL-CUSTOMERS` (parent) | – | 512k |
| `BRANCH-cir` (child) | 128k | 512k |
| `HQ-cir` (child) | 384k | 512k |

### PCQ queue size

Each PCQ sub-queue has a waiting area. **Queue Size** is how much one customer's sub-queue may hold (50 KiB); **Total Queue Size** caps all of them together (2,000 KiB). When it is full, new packets are dropped. A bigger waiting area absorbs bursts better but makes packets wait longer.

### Bandwidth test

**Bandwidth Test** (Tools) sends as much data as possible between two MikroTik routers and reports the speed. One router runs the **BTest Server**; the other runs the test against it. **Tx** is data the testing router sends, **Rx** is what it receives, and **direction `both`** measures both at once.

### CHR free licence

A free CHR licence limits each interface to about **1 Mbps**. That is why the baseline stops near 1,000 kbps and why every limit in this lab is set well below 1 Mbps.

## 🚀 Rebuild and verify

> Steps and expected results are `traced` from the recorded lab run below; they were not re-run while writing this page.

**You need:** the LAB-08 setup and the admin login of the ISP router.

1. On the ISP, turn on **Tools → BTest Server**.
   ✅ Enabled and Authenticate ticked.
2. On BRANCH, run **Tools → Bandwidth Test** to `192.168.100.1`, `tcp`, `both`.
   ✅ About 1 Mbps each way (free CHR licence ceiling).
3. On the ISP, add `BRANCH-plan` (step 3) and test again.
   ✅ About 211 / 466 kbps.
4. Replace it with the PCQ queue `CUSTOMERS` (step 5) and test from HQ and BRANCH together.
   ✅ Each stays near 128 kbps.
5. Build the parent queue with two children (step 8) and test from both at once.
   ✅ BRANCH near its 128k guarantee, HQ about 350 kbps (guarantee 384k).

**Reset:** remove the test queues and turn the BTest Server off.

## 🔧 Configuration

The configuration was done in WinBox. Each step lists the WinBox path, the equivalent CLI, and a screenshot of the result.

### 1. Turn on the BTest Server (ISP)

WinBox: **Tools → BTest Server**.

```routeros
/tool bandwidth-server set enabled=yes authenticate=yes
```

![BTest Server enabled with authentication](<ISP - BTest Server.png>)

### 2. Baseline test with no queue (BRANCH)

WinBox: **Tools → Bandwidth Test**: address `192.168.100.1`, protocol `tcp`, direction `both`, a user and password of the ISP router.

```routeros
/tool bandwidth-test address=192.168.100.1 protocol=tcp direction=both user=admin password=<ISP_PASSWORD>
```

![Bandwidth Test settings, password hidden](<BRANCH - Bandwidth Test Settings.png>)

Total average **1,016.4 / 990.6 kbps**: the free-licence ceiling of about 1 Mbps.

![Baseline result, about 1 Mbps each way](<BRANCH - Bandwidth Test Baseline.png>)

### 3. Simple queue with max-limit (ISP)

WinBox: **Queues → Simple Queues → New**.

```routeros
/queue simple add name=BRANCH-plan target=192.168.100.253/32 max-limit=256k/512k
```

![Simple queue BRANCH-plan, 256k upload and 512k download](<ISP - Simple Queue BRANCH-plan.png>)

The same test now averages **211.0 / 465.9 kbps**. The graph drops from about 1 Mbps to the new limit when the queue takes effect.

![Max-limit result, about 211 / 466 kbps](<BRANCH - Bandwidth Test Max-Limit.png>)

### 4. Burst (ISP)

```routeros
/queue simple set [find name=BRANCH-plan] max-limit=256k/256k \
    burst-limit=512k/512k burst-threshold=192k/192k burst-time=16s/16s
```

![BRANCH-plan with burst limit 512k, threshold 192k, time 16 s](<ISP - Simple Queue Burst.png>)

The graph jumps to about 480 kbps right at the start, then settles around 256k. Total average **212.1 / 239.0 kbps**.

![Burst result, short peak then about 256k](<BRANCH - Bandwidth Test Burst.png>)

### 5. PCQ for HQ and BRANCH (ISP)

`BRANCH-plan` is removed first; otherwise BRANCH would match it before the PCQ queue.

WinBox: **Queues → Queue Types → New** twice, then **Simple Queues → New** with the queue types on the **Advanced** tab.

```routeros
/queue simple remove [find name=BRANCH-plan]
/queue type add name=pcq-up kind=pcq pcq-rate=128k pcq-classifier=src-address
/queue type add name=pcq-down kind=pcq pcq-rate=128k pcq-classifier=dst-address
/queue simple add name=CUSTOMERS target=192.168.100.253/32,192.168.100.254/32 \
    max-limit=512k/512k queue=pcq-up/pcq-down
```

| `pcq-up` (per sender) | `pcq-down` (per receiver) |
|---|---|
| ![Queue type pcq-up, 128k, classifier Src. Address](<ISP - Queue Type pcq-up.png>) | ![Queue type pcq-down, 128k, classifier Dst. Address](<ISP - Queue Type pcq-down.png>) |

![Queue Types list with pcq-up and pcq-down next to the built-in types](<ISP - Queue Types.png>)

| Queue `CUSTOMERS`: targets and limit | Queue `CUSTOMERS`: queue types |
|---|---|
| ![CUSTOMERS with targets .253 and .254, 512k/512k](<ISP - Simple Queue CUSTOMERS.png>) | ![CUSTOMERS using pcq-up and pcq-down](<ISP - Simple Queue CUSTOMERS Queue Type.png>) |

Tests from BRANCH and HQ at the same time. Each customer stays near its own 128k share although the queue allows 512k in total.

| BRANCH | HQ |
|---|---|
| ![BRANCH under PCQ, about 104 / 103 kbps](<BRANCH - Bandwidth Test PCQ.png>) | ![HQ under PCQ, download about 119 kbps](<HQ - Bandwidth Test PCQ.png>) |

### 6. Save part A (ISP)

```routeros
/tool bandwidth-server set enabled=no
/export file=LAB-09-ISP
/system backup save name=LAB-09-ISP
```

![ISP export and backup](<ISP - Backup & Export.png>)

### 7. Destinations (ISP)

`CUSTOMERS` is disabled first so it does not limit the test. The new queue limits BRANCH only for traffic to the ISP address.

```routeros
/queue simple disable [find name=CUSTOMERS]
/queue simple add name=BRANCH-to-ISP target=192.168.100.253/32 dst=192.168.100.1/32 max-limit=256k/256k
```

![Queue BRANCH-to-ISP with target .253 and Dst. 192.168.100.1](<ISP - Simple Queue Dst.png>)

BRANCH → `192.168.100.1` now averages **205.5 / 219.9 kbps**.

![Test towards the destination, about 206 / 220 kbps](<BRANCH - Bandwidth Test Dst.png>)

After the queue was edited so that it no longer matched BRANCH's traffic to the ISP, the same test ran at **990.5 / 991.6 kbps**: traffic that does not match the target and destination is not limited.

![Test after the queue stopped matching, about 1 Mbps](<BRANCH - Bandwidth Test Dst Not Matched.png>)

### 8. limit-at with a parent queue (ISP)

WinBox: **Simple Queues → New** for the parent, then two children with **Limit At** and **Parent** on the **Advanced** tab.

```routeros
/queue simple disable [find name=BRANCH-to-ISP]
/queue simple add name=ALL-CUSTOMERS target=192.168.100.253/32,192.168.100.254/32 max-limit=512k/512k
/queue simple add name=BRANCH-cir parent=ALL-CUSTOMERS target=192.168.100.253/32 \
    limit-at=128k/128k max-limit=512k/512k
/queue simple add name=HQ-cir parent=ALL-CUSTOMERS target=192.168.100.254/32 \
    limit-at=384k/384k max-limit=512k/512k
```

| `BRANCH-cir`: Limit At 128k, parent | `HQ-cir`: Limit At 384k, parent |
|---|---|
| ![BRANCH-cir with limit-at 128k under ALL-CUSTOMERS](<ISP - Simple Queue BRANCH-cir Limit-At.png>) | ![HQ-cir with limit-at 384k under ALL-CUSTOMERS](<ISP - Simple Queue HQ-cir Limit-At.png>) |

![Simple queue list with the parent ALL-CUSTOMERS and its two children](<ISP - Simple Queue Parent.png>)

BRANCH alone borrows HQ's unused share: **440.2 / 451.4 kbps**, near the 512k ceiling.

![BRANCH alone, about 440 / 451 kbps](<BRANCH - Bandwidth Test Limit-At Alone.png>)

With both testing at once, each falls back towards its guarantee (10-second averages). HQ measured a little under its 384k:

| BRANCH: 126.8 / 112.6 kbps | HQ: 346.8 / 366.4 kbps |
|---|---|
| ![BRANCH while HQ also tests, about 127 / 113 kbps](<BRANCH - Bandwidth Test Limit-At Shared.png>) | ![HQ while BRANCH also tests, about 347 / 366 kbps](<HQ - Bandwidth Test Limit-At Shared.png>) |

### 9. PCQ queue size (ISP)

WinBox: **Queues → Queue Types**, column **Queue Size (KiB)**.

```routeros
/queue type print detail where name~"pcq-"
```

![Queue Types with Queue Size 50 KiB for pcq-up and pcq-down](<ISP - Queue Types Size.png>)

`pcq-up` and `pcq-down` keep the default 50 KiB per sub-queue.

### 10. Keep the test queues as reference and save (ISP)

The part B queues stay in the configuration as examples but are switched off: `BRANCH-to-ISP` and the parent `ALL-CUSTOMERS` are disabled, with `BRANCH-cir` and `HQ-cir` kept under that disabled parent. `CUSTOMERS` (PCQ) is the active queue again, and the speed-test server is turned off.

```routeros
/queue simple disable [find name=ALL-CUSTOMERS]
/queue simple enable [find name=CUSTOMERS]
/tool bandwidth-server set enabled=no
/export file=LAB-09-ISP
/system backup save name=LAB-09-ISP
```

![ISP export and backup after part B](<ISP - Backup & Export Part B.png>)

## 📊 Results

All results are `recorded`: screenshots and exports from the lab run on 2026-12-01.

| Test | Setting | Measured (total average) |
|---|---|---|
| Baseline | None | 1,016.4 / 990.6 kbps |
| Max-limit | 256k / 512k | 211.0 / 465.9 kbps |
| Burst | 256k, burst 512k, threshold 192k, 16 s | Peak about 480k, then 212.1 / 239.0 kbps |
| PCQ, BRANCH | 128k per address, 512k total | 104.1 / 103.4 kbps |
| PCQ, HQ (same time) | 128k per address, 512k total | Download 119.4 kbps |
| Destination, BRANCH → ISP | 256k, Dst. `192.168.100.1` | 205.5 / 219.9 kbps |
| Destination no longer matching | Same queue, edited | 990.5 / 991.6 kbps |
| limit-at, BRANCH alone | 128k guaranteed, 512k max | 440.2 / 451.4 kbps |
| limit-at, both at once | BRANCH 128k / HQ 384k guaranteed | BRANCH 126.8 / 112.6, HQ 346.8 / 366.4 kbps (10 s average) |

Measured rates stay a little under each limit, most likely because the limit counts whole packets including headers while the test reports the data it moved.

## 🛠️ Troubleshooting

| Symptom | Cause | Solution |
|---|---|---|
| Baseline only about 1 Mbps | Free CHR licence limit per interface | Keep test limits well below 1 Mbps |
| Would a queue on the ISP limit traffic started by BRANCH itself? | Unclear before testing | Tested in step 3: the queue limits it, so no extra client machine was needed |
| A typo created an extra queue type `pcq-uo` | Name typed wrong | Removed it; only `pcq-up` and `pcq-down` remain in the export |
| Bandwidth Test shows `can't connect` | The BTest Server on the ISP was still off from part A | Turn on **Tools → BTest Server** before testing |
| A screenshot showed the test password | The Password field is part of the Bandwidth Test window | Field hidden before publishing; capture only the results area |

![Bandwidth Test stopped with can't connect while the BTest Server was off](<BRANCH - Bandwidth Test Cant Connect.png>)

## ⚠️ Limitations

- The free CHR licence caps each interface at about 1 Mbps, so all limits are below 1 Mbps.
- The queues shape traffic that HQ and BRANCH generate themselves (Bandwidth Test); no separate client machine was used.

## 💡 Lessons learned

- Max Limit is written from the target's point of view: upload first, download second.
- Burst gives short tasks a speed boost without raising the long-term limit.
- PCQ shares one limit fairly between many users without writing one queue per user.
- Queue order matters: traffic is counted in the first simple queue that matches.
- Always measure a baseline first, otherwise a limit cannot be told apart from a licence or hardware ceiling.
- Dst. narrows a queue to one destination; traffic elsewhere is not affected.
- Limit At guarantees a share only under a parent queue; idle shares are lent to the others.

## 📖 Glossary

| Term | Meaning |
|---|---|
| **Router** | A device that connects networks and forwards traffic between them. |
| **ISP** | Internet Service Provider; here a CHR router that plays the provider. |
| **CHR** | Cloud Hosted Router: MikroTik RouterOS running as a virtual machine. |
| **GNS3** | Software that simulates a network of routers and PCs on one computer. |
| **WinBox** | MikroTik's graphical tool for configuring a router. |
| **CLI** | Configuring the router by typing commands. |
| **IP address, `/32`** | The address of one device; `/32` means exactly that one address. |
| **TCP** | The protocol used for the test; it slows down by itself when packets are dropped. |
| **CPU load** | How busy the router's processor is during the test. |
| **Parent / child queue** | A queue that holds a total (parent) and the queues that share it (children). |
| **CIR** | Committed Information Rate: the guaranteed minimum speed (Limit At). |
| **KiB** | Kibibyte, 1,024 bytes; used for queue sizes. |
| **BTest Server** | The RouterOS service that answers Bandwidth Test requests. |
| **Export (`.rsc`) / backup (`.backup`)** | Export is a readable text copy of the configuration; backup is a binary copy for restoring the same router. |

## 🗂️ Files

| File | Content |
|---|---|
| [LAB-09-ISP.rsc](LAB-09-ISP.rsc) | CHR-ISP-1 export after part B: `CUSTOMERS` (PCQ) active, part B queues kept but disabled |
| `*.png` | Configuration and test screenshots |

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-08](../LAB-08%20RouterOS%20Management%20and%20Backup/) · Next: [LAB-10 — Advanced Firewall and Port Forwarding](../LAB-10%20Advanced%20Firewall%20and%20Port%20Forwarding/)
