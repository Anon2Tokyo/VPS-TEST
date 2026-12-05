# VPS-TEST

> A modular, safety-guarded **Agent Skill** & CLI toolkit for comprehensive Linux VPS benchmarking, China 3-ISP return routing inspection, IP quality auditing, and structured Markdown report generation.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE)

---

## Why VPS-TEST?

Most VPS reviews manually stitch together 4–5 scripts (YABS, LemonBench, BestTrace/NextTrace, IPQuality) — often hitting outdated scripts, blowing through 15 GB of monthly bandwidth on a small VPS, or OOM-crashing 512 MB instances during Geekbench 6.

**VPS-TEST** packages the modern, best-in-class Linux VPS audit stack into a single **Agent Skill** + zero-dependency Bash runner:

- **Modern Tooling**: Combines native system/CPU-steal probes, **YABS** (FIO + iperf3 + Geekbench 6), **backtrace / NextTrace** (China Telecom/Unicom/Mobile return routes), and **IPQuality (`check.place`)** (IP reputation, AI & streaming unlock, Port 25 & RBL). Replaces unmaintained LemonBench & BestTrace.
- **Tiered Modes (`lite` / `standard` / `full` / `ip-only` / `route-only`)**: Choose the right depth for your VPS without wasting bandwidth or triggering provider ToS limits.
- **Built-in Safety Guards**: Auto-skips Geekbench 6 if `RAM + Swap < 1 GB` and skips FIO if `Free Disk < 2 GB` (override with `--force`).
- **Overselling Detection**: Measures real-time **CPU Steal (`%st`)** directly from `/proc/stat` with zero extra packages.
- **Privacy & Publication Ready**: Built-in `--mask-ip` flag and Python report scaffolder (`scripts/parse_report.py`) to produce clean, IP-masked Markdown reviews.

---

## Repository Structure

```text
VPS-TEST/
├── SKILL.md                     # Agent Skill entrypoint (Antigravity / Claude Code / Codex compatible)
├── scripts/
│   ├── vps-bench.sh             # Zero-dependency Bash runner for Linux VPS
│   └── parse_report.py          # ANSI cleaner, IP masker & Markdown report scaffolder
├── references/
│   ├── metrics-guide.md         # Interpretation guide (Geekbench, FIO, ASNs, CN2/9929/CMIN2, IPQuality)
│   └── script-sources.md        # Trusted upstream scripts & traffic/resource budgets
└── templates/
    └── report-template.md       # Structured Markdown review template
```

---

## Quick Start

### 1. Install as an Agent Skill

Copy or symlink this repository into your agent's skills directory:

- **Antigravity (Global)**: `~/.gemini/config/skills/vps-test/`
- **Project-local (`.agents`)**: `.agents/skills/vps-test/`

Then simply ask your agent:
> *"Run a `lite` VPS-TEST audit on my server `root@your-vps` and give me a masked Markdown report."*

### 2. Run Directly via SSH (Zero Footprint on Target)

```bash
# Quick health check: System + CPU Steal + Ping + 3-ISP Return Route + IPQuality
ssh root@your-vps "bash -s -- --mode lite --mask-ip" < scripts/vps-bench.sh

# Standard audit (adds FIO 4K/64K/512K/1M disk benchmark)
ssh root@your-vps "bash -s -- --mode standard --mask-ip" < scripts/vps-bench.sh

# Full deep-dive review (adds Geekbench 6 + iperf3 international bandwidth)
ssh root@your-vps "bash -s -- --mode full --mask-ip" < scripts/vps-bench.sh
```

### 3. Generate a Clean Markdown Summary

```bash
python3 scripts/parse_report.py \
  --input ./vps-test-output/<host>_<timestamp>/raw.log \
  --output ./reports/vps-review.md \
  --mask-ip
```

---

## Benchmark Modes & Budgets

| Mode | Modules | Est. Time | Est. Traffic | Safe on 512MB RAM? |
| :--- | :--- | :--- | :--- | :--- |
| `lite` *(default)* | `sys` + `ping` + `route` + `ip` | 1–2 min | ~50–150 MB | Yes |
| `standard` | `sys` + `disk` + `ping` + `route` + `ip` | 3–6 min | ~200–500 MB | Yes (needs >=2GB free disk) |
| `full` | `sys` + `yabs` + `ping` + `route` + `ip` | 10–15 min | 5–15 GB | Auto-guards Geekbench 6 |
| `ip-only` | `sys` + `ip` | ~1 min | <50 MB | Yes |
| `route-only` | `sys` + `ping` + `route` | ~1 min | <20 MB | Yes |

Custom combinations are also supported:
```bash
bash scripts/vps-bench.sh --modules sys,disk,route,ip --ipv4-only --mask-ip
```

---

## Upstream Credits

This skill orchestrates and builds upon the work of these great open-source projects:
- [YABS (Yet-Another-Bench-Script)](https://github.com/masonr/yet-another-bench-script)
- [IPQuality (`check.place`)](https://github.com/xykt/IPQuality)
- [backtrace](https://github.com/zhanghanyun/backtrace)
- [NextTrace](https://github.com/nxtrace/NTrace-core)

## License

[MIT](./LICENSE)
