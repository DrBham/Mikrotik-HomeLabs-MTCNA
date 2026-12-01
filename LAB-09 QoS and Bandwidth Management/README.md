# LAB-09 — QoS and Bandwidth Management

**The provider router limits and shares customer bandwidth, proven with real speed tests.**

**Status:** Completed · **Tested on:** GNS3 2.2.61, MikroTik CHR RouterOS 7.21.5 (long-term), WinBox 4 · **Evidence:** recorded (2026-12-01)
**Skills:** simple queues, max-limit, burst, PCQ, bandwidth testing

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
| 6 | Turned the test server off and saved the configuration | ISP export and backup |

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

### 6. Save the configuration (ISP)

```routeros
/tool bandwidth-server set enabled=no
/export file=LAB-09-ISP
/system backup save name=LAB-09-ISP
```

![ISP export and backup](<ISP - Backup & Export.png>)

## 📊 Results

All results are `recorded`: screenshots and exports from the lab run on 2026-12-01.

| Test | Setting | Measured (total average) |
|---|---|---|
| Baseline | None | 1,016.4 / 990.6 kbps |
| Max-limit | 256k / 512k | 211.0 / 465.9 kbps |
| Burst | 256k, burst 512k, threshold 192k, 16 s | Peak about 480k, then 212.1 / 239.0 kbps |
| PCQ, BRANCH | 128k per address, 512k total | 104.1 / 103.4 kbps |
| PCQ, HQ (same time) | 128k per address, 512k total | Download 119.4 kbps |

Measured rates stay a little under each limit, most likely because the limit counts whole packets including headers while the test reports the data it moved.

## 🛠️ Troubleshooting

| Symptom | Cause | Solution |
|---|---|---|
| Baseline only about 1 Mbps | Free CHR licence limit per interface | Keep test limits well below 1 Mbps |
| Would a queue on the ISP limit traffic started by BRANCH itself? | Unclear before testing | Tested in step 3: the queue limits it, so no extra client machine was needed |
| A typo created an extra queue type `pcq-uo` | Name typed wrong | Removed it; only `pcq-up` and `pcq-down` remain in the export |
| A screenshot showed the test password | The Password field is part of the Bandwidth Test window | Field hidden before publishing; capture only the results area |

## ⚠️ Limitations

- The free CHR licence caps each interface at about 1 Mbps, so all limits are below 1 Mbps.
- The queues shape traffic that HQ and BRANCH generate themselves (Bandwidth Test); no separate client machine was used.
- Part B (destinations, limit-at, PCQ queue size) is still planned.

## 💡 Lessons learned

- Max Limit is written from the target's point of view: upload first, download second.
- Burst gives short tasks a speed boost without raising the long-term limit.
- PCQ shares one limit fairly between many users without writing one queue per user.
- Queue order matters: traffic is counted in the first simple queue that matches.
- Always measure a baseline first, otherwise a limit cannot be told apart from a licence or hardware ceiling.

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
| **Export (`.rsc`) / backup (`.backup`)** | Export is a readable text copy of the configuration; backup is a binary copy for restoring the same router. |

## 🛣️ Roadmap: Part B (planned)

The MTCNA outline (2026) also lists **Destinations**, **limit-at** and **PCQ queue size** for simple queues. These steps add them on the same ISP router.

### B1. Destinations

A queue with a **Dst.** value only counts traffic between the target and that destination. Traffic to anywhere else passes without this limit.

```routeros
/queue simple add name=BRANCH-to-ISP target=192.168.100.253/32 dst=192.168.100.1/32 \
    max-limit=256k/256k place-before=[find name=CUSTOMERS]
```

Test from BRANCH to `192.168.100.1` (limited to 256k), then disable the queue and compare.

### B2. limit-at: a guaranteed minimum

**Max Limit** is the ceiling; **limit-at** is the guaranteed floor. Under a parent queue, each child always gets its limit-at, and spare bandwidth is shared up to its max-limit.

```routeros
/queue simple disable [find name=CUSTOMERS]
/queue simple add name=ALL-CUSTOMERS target=192.168.100.253/32,192.168.100.254/32 max-limit=512k/512k
/queue simple add name=BRANCH-cir parent=ALL-CUSTOMERS target=192.168.100.253/32 \
    limit-at=128k/128k max-limit=512k/512k
/queue simple add name=HQ-cir parent=ALL-CUSTOMERS target=192.168.100.254/32 \
    limit-at=384k/384k max-limit=512k/512k
```

Run the test from BRANCH alone (it may use up to 512k), then from both at once (BRANCH near 128k, HQ near 384k).

### B3. PCQ queue size

**Queue Size** (`pcq-limit`) is how much data one sub-queue may hold before packets are dropped; **Total Queue Size** (`pcq-total-limit`) caps all sub-queues together. Bigger queues absorb bursts but add delay.

```routeros
/queue type set [find name=pcq-up] pcq-limit=50KiB pcq-total-limit=2000KiB
/queue type print detail where name~"pcq-"
```

### Part B evidence

| File name | Shows |
|---|---|
| `ISP - Simple Queue Dst.png` | Queue with Dst. `192.168.100.1` |
| `BRANCH - Bandwidth Test Dst.png` | Test limited only towards the destination |
| `ISP - Simple Queue Parent.png` | Parent `ALL-CUSTOMERS` with two children |
| `BRANCH - Bandwidth Test Limit-At.png` / `HQ - Bandwidth Test Limit-At.png` | Shares when both test at once |
| `ISP - Queue Type Size.png` | PCQ queue size settings |

## 🗂️ Files

| File | Content |
|---|---|
| [LAB-09-ISP.rsc](LAB-09-ISP.rsc) | CHR-ISP-1 export with the PCQ queue |
| `*.png` | Configuration and test screenshots |

## ⬅️ Back to index

[All labs](../README.md) · Previous: [LAB-08](../LAB-08%20RouterOS%20Management%20and%20Backup/) · Next: [LAB-10 — Advanced Firewall and Port Forwarding](../LAB-10%20Advanced%20Firewall%20and%20Port%20Forwarding/)
