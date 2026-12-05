---
name: vps-test
description: >-
  Comprehensive Linux VPS benchmarking, routing inspection, IP quality audit,
  and structured review report generation. Use when the user asks to benchmark,
  audit, or evaluate a VPS (hardware, Geekbench, FIO disk I/O, iperf3/Speedtest
  bandwidth, China 3-ISP return routes via NextTrace/backtrace, IPQuality
  reputation & streaming/AI unlocking, CPU steal/overselling, or packet loss).
---

# VPS-TEST — Linux VPS Comprehensive Benchmark & Audit Skill

This skill guides an AI agent through running a safe, modular, and comprehensive Linux VPS evaluation over SSH (or locally on a Linux host), interpreting raw benchmark telemetry, and producing a clean, publication-ready Markdown review report with optional IP masking.

---

## When to Use

- The user asks to test, benchmark, or audit a VPS ("测一下我的 VPS", "跑个全面测评", "看看这台小鸡线路和 IP 怎么样").
- The user wants to verify provider claims (CPU/NVMe IOPS, port bandwidth, native/residential IP, CN2 GIA / 9929 / CMIN2 routing, streaming/AI unlocking).
- The user wants a structured Markdown report suitable for blogs, GitHub, or comparing multiple VPS providers.

---

## Core Workflow

### Step 1: Confirm Target & Select Benchmark Tier

Before executing any heavy benchmark on a remote VPS, determine:

1. **Connection method**: SSH alias / `user@host -p port` (or local Linux execution).
2. **Tier / Mode** (default to `lite` if the VPS has small RAM/bandwidth or the user did not specify):

| Mode | Modules Included | Est. Time | Est. Traffic | Best For |
| :--- | :--- | :--- | :--- | :--- |
| `lite` (default) | `sys` + `ping` + `route` + `ip` | 1–2 min | ~50–150 MB | Quick health check, low-traffic / low-RAM VPS, IP & route verification |
| `standard` | `sys` + `disk` + `ping` + `route` + `ip` | 3–6 min | ~200–500 MB | Balanced everyday evaluation (adds FIO 4K/64K/512K/1M disk test) |
| `full` | `sys` + `yabs` (FIO + iperf3 + GB6) + `ping` + `route` + `ip` | 10–15 min | 5–15 GB | Full deep-dive review (blog/comparison grade) |
| `ip-only` | `sys` + `ip` | ~1 min | <50 MB | Checking IP purity, fraud score, Netflix/Disney+/OpenAI/Claude/Gemini unlock, Port 25 |
| `route-only` | `sys` + `ping` + `route` | ~1 min | <20 MB | Checking China Telecom/Unicom/Mobile return routes and latency/jitter |

> **Safety Rule (Mandatory)**:
> - Never run `full` (Geekbench 6 + iperf3) silently on an unknown VPS without warning about **CPU/IO load** and **5–15 GB bandwidth consumption**.
> - If total RAM + Swap < 1024 MB, skip Geekbench 6 unless the user explicitly overrides (`--force`), to avoid OOM kills.
> - Respect provider ToS: do not run continuous stress loops unless the user explicitly asks to test sustained throttling.

---

### Step 2: Execute the Modular Runner

Use the bundled zero-dependency Bash script [`scripts/vps-bench.sh`](./scripts/vps-bench.sh).

#### Option A: Run remotely over SSH (no file left behind on server)

```bash
ssh <target> "bash -s -- --mode lite --mask-ip" < scripts/vps-bench.sh
```

Or copy, run, and retrieve the timestamped log bundle:

```bash
scp scripts/vps-bench.sh <target>:/tmp/vps-bench.sh
ssh <target> "chmod +x /tmp/vps-bench.sh && /tmp/vps-bench.sh --mode standard --output /tmp/vps-report"
scp -r <target>:/tmp/vps-report ./reports/
ssh <target> "rm -rf /tmp/vps-bench.sh /tmp/vps-report"
```

#### Option B: Run directly on the Linux VPS

```bash
bash scripts/vps-bench.sh --mode lite
# Custom module selection:
bash scripts/vps-bench.sh --modules sys,disk,route,ip --mask-ip
```

#### Runner CLI Flags

- `--mode <lite|standard|full|ip-only|route-only>`: Preset module bundle (default: `lite`).
- `--modules <csv>`: Explicit comma-separated modules (`sys,disk,yabs,ping,route,ip`).
- `--output <dir>`: Directory to save `raw.log` and per-module logs (default: `./vps-test-output/<host>_<timestamp>`).
- `--mask-ip`: Mask public IPv4/IPv6 addresses in output logs for safe sharing.
- `--ipv4-only` / `--ipv6-only`: Restrict network/IP checks to a single IP family.
- `--timeout <sec>`: Per-module timeout in seconds (default: `600`).
- `--force`: Bypass low-RAM (<1 GB) and low-disk (<2 GB) safety guards.

---

### Step 3: Parse, Sanitize & Interpret Results

1. Optionally run [`scripts/parse_report.py`](./scripts/parse_report.py) on the collected `raw.log` to strip ANSI escapes, mask any remaining IPs, and pre-fill the structured report skeleton:

   ```bash
   python scripts/parse_report.py --input ./reports/raw.log --output ./reports/summary.md --mask-ip
   ```

2. Read [`references/metrics-guide.md`](./references/metrics-guide.md) to accurately interpret:
   - **Virtualization & Overselling**: KVM vs LXC/OpenVZ, AES-NI, BBR, and **CPU Steal (`%st`)** thresholds.
   - **Compute & Disk**: Geekbench 6 single/multi-core tiers, FIO 4K random IOPS vs sequential throughput.
   - **Routing & Latency**: Identifying premium vs standard China return routes (`AS4809 CN2 GIA`, `AS9929`, `AS58807 CMIN2`, `AS4134 163`, `AS4837`, `KDDI`, `TATA`, `NTT`, `Cogent`), plus packet loss & jitter.
   - **IP Quality**: Native vs Broadcast, Residential/ISP vs Hosting/IDC, fraud score interpretation, AI/Streaming unlock status, Port 25 & RBL blacklists.

3. Note what cannot be measured from inside the VPS alone:
   - **Outbound route (去程路由)**: Mention clearly that in-VPS traceroute only measures **return routes (回程)**; recommend checking outbound routing via external looking glasses (e.g. `ping.pe` / `itdog.cn`) if needed.
   - **Peak-hour variance (晚高峰波动)**: Note the local test timestamp (UTC+8). Off-peak results on ordinary routes (163/NTT/Cogent) may degrade significantly between 20:00–23:30 UTC+8.

---

### Step 4: Deliver the Structured Review Report

Format the final response (or saved Markdown file) using [`templates/report-template.md`](./templates/report-template.md). Always include:

1. **Executive Summary & Verdict** (1-paragraph TL;DR + suitability tags: e.g. Web Hosting / Proxy / AI API / Dev / Mail Server).
2. **Test Metadata** (Timestamp in UTC+8, Mode, Provider/Region if known, Masked IP).
3. **Structured Tables** for System & Virtualization, Compute & Disk, Network & Latency, China 3-ISP Return Routes, and IP Quality & Unlocking.
4. **Honest Pros, Cons & Caveats** (explicitly flag high CPU steal, weak 4K IOPS, non-optimized return routes, high IP fraud score, or missing Port 25).

---

## Reference Files

- [`scripts/vps-bench.sh`](./scripts/vps-bench.sh) — Modular Linux VPS benchmark runner with safety guards.
- [`scripts/parse_report.py`](./scripts/parse_report.py) — Raw log cleaner, IP masker, and Markdown report scaffolder.
- [`references/metrics-guide.md`](./references/metrics-guide.md) — Interpretation thresholds for CPU, FIO, ASNs, routes, and IP quality.
- [`references/script-sources.md`](./references/script-sources.md) — Upstream script registry, flags, and bandwidth/resource budgets.
- [`templates/report-template.md`](./templates/report-template.md) — Publication-ready VPS review Markdown template.
