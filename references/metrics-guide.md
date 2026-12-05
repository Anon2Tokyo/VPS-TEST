# VPS Benchmark Metrics Interpretation Guide

Use this reference to translate raw benchmark outputs into clear, accurate engineering conclusions.

---

## 1. System, Virtualization & Overselling

| Metric | Good / Healthy | Warning / Watch Out | Red Flag |
| :--- | :--- | :--- | :--- |
| **Virtualization** | `kvm`, `xen` (HVM), `vmware`, dedicated | `lxc` (shared kernel, limited sysctl/Docker quirks) | `openvz` (legacy kernel, no BBR, heavy overselling) |
| **CPU Steal (`%st`)** | `< 1%` | `1% – 5%` (moderate neighbor contention) | `> 5%` (heavily oversold host node) |
| **AES-NI** | Enabled (`aes` in `/proc/cpuinfo`) | — | Missing (slow TLS / WireGuard / encrypted disk) |
| **TCP Congestion Control** | `bbr` / `bbr2` | `cubic` (can usually be switched to `bbr` on KVM) | `cubic` on LXC/OVZ where kernel cannot enable BBR |
| **Swap / Memory** | Dedicated RAM, swap >= 512MB for <=1GB nodes | Zero swap on <=1GB RAM (OOM risk) | High ballooning or swap thrashing under idle load |

---

## 2. Compute (Geekbench 6) & Disk (FIO)

### Geekbench 6 Reference Tiers (Per-vCPU Single-Core)

| Single-Core Score | Typical CPU Class | Practical Feel |
| :--- | :--- | :--- |
| `>= 2000` | AMD EPYC 9xxx (Genoa/Bergamo), Ryzen 7xxx/9xxx | Top-tier snappiness; handles heavy builds & apps effortlessly |
| `1300 – 1999` | AMD EPYC 7xxx (Milan/Rome), Ryzen 5xxx, Xeon Sapphire/Emerald | Very strong modern VPS performance |
| `800 – 1299` | Older Xeon Gold/Silver/Skylake, ARM Ampere Altra | Solid for web apps, containers, proxy, light DB |
| `< 800` | Legacy Xeon E5 v2/v3/v4, throttled burstable vCPU | Fine for light services/tunnels; sluggish for compiling or heavy PHP/Node |

> **Caveat**: Geekbench 6 measures short bursts. Always pair it with `CPU Steal (%st)` and note whether the provider uses burstable CPU credits (e.g., AWS T-series, Oracle/budget fair-share limits).

### FIO Disk I/O Reference Tiers

**4K Random Mixed Read/Write** is the single most important disk metric for OS responsiveness and databases.

| 4K Total IOPS / Bandwidth | Storage Tier | Practical Feel |
| :--- | :--- | :--- |
| `> 50k IOPS` (`> 200 MB/s`) | Local NVMe RAID / high-perf NVMe | Excellent; database & container builds fly |
| `15k – 50k IOPS` (`60 – 200 MB/s`) | Standard NVMe / good SSD / fast Ceph | Smooth for most production workloads |
| `3k – 15k IOPS` (`12 – 60 MB/s`) | Network block storage / throttled SSD | Acceptable for web/proxy; noticeable lag on heavy DB |
| `< 3k IOPS` (`< 12 MB/s`) | HDD / heavily throttled Ceph / noisy neighbor | Expect slow `apt`, DB stalls, high I/O wait |

---

## 3. China Mainland Return Routes (三网回程路由)

Return routing (`VPS -> China`) dominates download, web serving, and proxy experience for mainland users.

### Common ASN & Route Classification

| ISP | Premium / Optimized Routes | Mid-Tier / Decent Direct | Ordinary / Congested at Peak |
| :--- | :--- | :--- | :--- |
| **China Telecom (电信)** | `AS4809` (**CN2 GIA** — 59.43.* throughout, top tier) | `AS4809` (**CN2 GT** — mixed 202.97 + 59.43) | `AS4134` (**163 Backbone** — 202.97.*, heavy evening packet loss) |
| **China Unicom (联通)** | `AS9929` / `AS10099` (**CUII / 9929**, low latency & congestion) | `AS4837` (**169 Backbone** — generally holds up better than 163) | Detoured via EU/US Tier-1 (`Cogent AS174`, `GTT`, `NTT AS2914`) |
| **China Mobile (移动)** | `AS58807` (**CMIN2** — Mobile's equivalent of CN2 GIA) | `AS58453` (**CMI** — direct HK/SG/JP/US peering, good for JP/HK/SG) | Detoured / congested transit (`TATA AS6453`, `Cogent`, `Hurricane Electric`) |

### Common International Transit Providers Seen in Asia/Japan/US VPS

- **`KDDI (AS2516)` / `SoftBank (AS17676)` / `IIJ (AS2497)`**: Japanese carriers. SoftBank is often fast for Unicom/Telecom off-peak; IIJ is stable for Mobile/Unicom; KDDI is solid domestic JP connectivity.
- **`NTT (AS2914)` / `TATA (AS6453)` / `Cogent (AS174)` / `Telia/Arelion (AS1299)`**: Global Tier-1 transit. Great for international connectivity, but often congested into China mainland during 20:00–23:30 UTC+8 unless paired with direct peering.

### Ping / Jitter / Packet Loss

- **Packet Loss**: `0%` is expected. `1–3%` starts hurting TCP throughput noticeably; `> 5%` causes severe stalls.
- **Jitter (mdev)**: `< 3 ms` is rock-solid; `> 15 ms` indicates queue congestion or unstable routing.

---

## 4. IP Quality, Reputation & Unlocking (`IPQuality`)

### IP Ownership & Type
- **Native IP (原生 IP)**: Country of registration (WHOIS/RIR) matches physical server location. Much better for local streaming & geo-locked services.
- **Broadcast IP (广播 IP)**: Registered in one region (e.g., US/EU) and announced via BGP in another (e.g., JP/SG). May trigger geo-mismatches on Netflix/Google/banks.
- **ISP / Residential (双 ISP / 家宽)** vs **Hosting / IDC (机房 IP)**: Residential/ISP IPs have far fewer CAPTCHAs and much higher TikTok/AI/e-commerce compatibility than standard datacenter IPs.

### Risk / Fraud Scores
- **Low Risk (Green)**: Scamalytics `< 25`, IPQS `< 50`, AbuseIPDB `0%`. Minimal CAPTCHAs.
- **Medium Risk (Yellow)**: Occasional Cloudflare Turnstile / Google CAPTCHA.
- **High Risk (Red)**: Scamalytics `>= 70`, IPQS `>= 75`, or listed on Spamhaus/RBL. Expect frequent blocks on OpenAI/Claude/shopping sites.

### Key Unlock Targets
- **AI Services**: OpenAI / ChatGPT, Claude, Google Gemini, Copilot.
- **Streaming**: Netflix (Full vs Originals-only), Disney+, YouTube Premium, TikTok (region).
- **Mail Port 25**: Many cloud providers (AWS, GCP, Vultr, DigitalOcean, etc.) block outbound TCP/25 by default to prevent spam. Only relevant if self-hosting an SMTP mail server.
