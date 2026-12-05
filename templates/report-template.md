# VPS Evaluation Report — `<Provider / Hostname>`

> **Test Time**: `YYYY-MM-DD HH:MM (UTC+8)`  
> **Test Mode**: `<lite | standard | full | ip-only | route-only>`  
> **IP Address**: `<Masked IP, e.g., 203.0.x.x>`  
> **Region / ASN**: `<City, Country / ASxxxxx Provider>`

---

## 1. Executive Summary (TL;DR)

- **Overall Verdict**: `<1–2 sentence candid summary of strengths and bottlenecks>`
- **Recommended Use Cases**: `<e.g., Daily Proxy / Web Hosting / AI API Relay / Dev Box>`
- **Not Recommended For**: `<e.g., Heavy Database / Self-hosted Mail (Port 25 blocked) / Peak-hour China Direct>`

---

## 2. System, Virtualization & Health

| Item | Value | Assessment |
| :--- | :--- | :--- |
| **OS / Kernel** | `<e.g., Debian 12 / 6.1.0-x>` | |
| **Virtualization** | `<KVM / LXC / Dedicated>` | |
| **CPU** | `<Model, vCPU count, AES-NI>` | |
| **CPU Steal (`%st`)** | `<e.g., 0.2%>` | `<Healthy / Moderate / Oversold>` |
| **Memory / Swap** | `<e.g., 2.0 GiB / 1.0 GiB>` | |
| **Disk Free / Total** | `<e.g., 32G / 40G>` | |
| **TCP CC / Qdisc** | `<e.g., bbr / fq>` | |

---

## 3. Compute & Disk Performance *(standard / full)*

### CPU (Geekbench 6)
| Metric | Score | Tier |
| :--- | :--- | :--- |
| **Single-Core** | `<score or N/A>` | |
| **Multi-Core** | `<score or N/A>` | |

### Disk (FIO Mixed Read/Write)
| Block Size | Read | Write | Total (IOPS) |
| :--- | :--- | :--- | :--- |
| **4k** | `<MB/s>` | `<MB/s>` | `<MB/s (XXk IOPS)>` |
| **64k** | `<MB/s>` | `<MB/s>` | `<MB/s (XXk IOPS)>` |
| **512k** | `<MB/s>` | `<MB/s>` | `<MB/s (XXk IOPS)>` |
| **1m** | `<MB/s>` | `<MB/s>` | `<MB/s (XXk IOPS)>` |

---

## 4. Network Throughput & Latency

### Latency, Jitter & Packet Loss (Quick Probe)
| Target | Avg Latency | Jitter (mdev) | Packet Loss |
| :--- | :--- | :--- | :--- |
| Cloudflare (`1.1.1.1`) | `<ms>` | `<ms>` | `<0%>` |
| Google (`8.8.8.8`) | `<ms>` | `<ms>` | `<0%>` |
| Tokyo / Asia Hub | `<ms>` | `<ms>` | `<0%>` |
| China Mainland Probe | `<ms>` | `<ms>` | `<0%>` |

### International Bandwidth (YABS iperf3) *(full)*
| Provider / Location | Send | Recv | Ping |
| :--- | :--- | :--- | :--- |
| `<e.g., Clouvider London>` | `<Mbps/Gbps>` | `<Mbps/Gbps>` | `<ms>` |
| `<e.g., Leaseweb NYC>` | `<Mbps/Gbps>` | `<Mbps/Gbps>` | `<ms>` |
| `<e.g., Leaseweb Singapore>` | `<Mbps/Gbps>` | `<Mbps/Gbps>` | `<ms>` |

---

## 5. China 3-ISP Return Routes (三网回程路由)

| ISP | Region | Detected Route / ASN | Assessment |
| :--- | :--- | :--- | :--- |
| **China Telecom (电信)** | BJ / SH / GZ | `<e.g., CN2 GIA / 163 / KDDI>` | |
| **China Unicom (联通)** | BJ / SH / GZ | `<e.g., AS9929 / AS4837>` | |
| **China Mobile (移动)** | BJ / SH / GZ | `<e.g., CMIN2 / CMI>` | |

> *Note: In-VPS traceroute measures **return routes (回程)** only. Outbound routes (去程) and evening peak (20:00–23:30 UTC+8) congestion should be verified separately if critical.*

---

## 6. IP Quality, Reputation & Unlocking

| Dimension | Result |
| :--- | :--- |
| **IP Type** | `<Native / Broadcast> · <IDC / ISP / Residential>` |
| **Fraud / Risk Score** | `<Scamalytics / IPQS / AbuseIPDB summary>` |
| **AI Services Unlock** | `OpenAI: <✅/❌>` · `Claude: <✅/❌>` · `Gemini: <✅/❌>` |
| **Streaming Unlock** | `Netflix: <Full/Orig/❌>` · `Disney+: <✅/❌>` · `YouTube: <Region>` · `TikTok: <Region>` |
| **Mail Port 25 & RBL** | `Port 25: <Open/Blocked>` · `Blacklists: <0 / N listed>` |

---

## 7. Pros, Cons & Actionable Advice

**Pros**
- `<Strength 1>`
- `<Strength 2>`

**Cons / Watch-outs**
- `<Caveat 1>`
- `<Caveat 2>`
