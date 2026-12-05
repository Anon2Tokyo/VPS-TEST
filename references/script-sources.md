# Upstream Benchmark Scripts & Resource Budgets

`VPS-TEST` orchestrates well-maintained, widely trusted open-source Linux benchmark tools rather than reinventing low-level probes or relying on deprecated scripts (such as legacy LemonBench or discontinued BestTrace databases).

---

## Trusted Upstream Scripts

| Role | Project | Upstream Source | Notes & Non-Interactive Usage |
| :--- | :--- | :--- | :--- |
| **Hardware & Intl Bandwidth** | **YABS** (Yet-Another-Bench-Script) | `https://github.com/masonr/yet-another-bench-script` (`https://yabs.sh`) | Industry standard for FIO, iperf3 (IPv4/IPv6), and Geekbench 6. Flags: `-i` (skip iperf3), `-g` (skip Geekbench), `-f` (skip FIO), `-4`/`-6` (IP family). |
| **China 3-ISP Return Route (Fast)** | **backtrace** | `https://github.com/zhanghanyun/backtrace` | Fast, zero-bloat Go binary that probes Beijing/Shanghai/Guangzhou Telecom, Unicom, Mobile & CERNET return routes and classifies CN2 GIA / 9929 / CMIN2 / 163 / 4837 automatically. |
| **Detailed Traceroute (Optional)** | **NextTrace** | `https://github.com/nxtrace/NTrace-core` | Modern replacement for BestTrace with up-to-date ASN & GeoIP database (`LeoMoeAPI`). Used automatically if installed on the host. |
| **IP Quality & Unlocking** | **IPQuality** (`check.place`) | `https://github.com/xykt/IPQuality` (`https://IP.Check.Place`) | 6-section IP audit: Geo/ASN, IP type matrix, multi-DB risk score, risk factors, Streaming & AI unlock, Port 25 & RBL blacklists. Flags: `-y` (auto-confirm deps), `-n` (skip OS check/minimal prompt), `-4`/`-6`, `-E` (English). |

---

## Why Legacy Scripts Were Replaced

- **LemonBench**: Original repository has been unmaintained for years; its CPU/FIO tests duplicate YABS, and many hardcoded Speedtest nodes are dead.
- **BestTrace**: Upstream IP database is deprecated and produces outdated ASN/location mappings compared to `NextTrace` and `backtrace`.

---

## Resource & Bandwidth Budgets by Mode

| Mode | CPU Load | Disk Write | Network Traffic | Safe on 512MB RAM? |
| :--- | :--- | :--- | :--- | :--- |
| `lite` | Very Low | Negligible | ~50–150 MB | Yes |
| `standard` | Low–Med | ~2–4 GB temp (FIO) | ~200–500 MB | Yes (if >=2 GB free disk) |
| `full` | High (GB6) | ~2–4 GB temp (FIO) | 5–15 GB (iperf3) | No (GB6 auto-skipped unless `--force`) |
| `ip-only` | Very Low | Negligible | <50 MB | Yes |
| `route-only` | Very Low | None | <20 MB | Yes |
