#!/usr/bin/env bash
# VPS-TEST: Modular, safe Linux VPS benchmark & audit runner
# https://github.com/Anon2Tokyo/VPS-TEST
# License: MIT

set -u

VERSION="1.0.0"
MODE="lite"
CUSTOM_MODULES=""
OUTPUT_DIR=""
MASK_IP=0
IP_FAMILY="both" # both | 4 | 6
MOD_TIMEOUT=600
FORCE=0

usage() {
    cat <<'EOF'
VPS-TEST — Modular Linux VPS Benchmark & Audit Runner

Usage:
  bash vps-bench.sh [options]

Options:
  --mode <mode>       Preset bundle: lite (default), standard, full, ip-only, route-only
  --modules <csv>     Custom modules (overrides --mode): sys,ping,disk,yabs,route,ip
  --output <dir>      Output directory (default: ./vps-test-output/<host>_<timestamp>)
  --mask-ip           Mask public IPv4/IPv6 addresses in saved logs
  --ipv4-only         Restrict network/IP checks to IPv4
  --ipv6-only         Restrict network/IP checks to IPv6
  --timeout <sec>     Per-module timeout in seconds (default: 600)
  --force             Bypass low-RAM (<1GB) and low-disk (<2GB) safety guards
  -h, --help          Show this help message

Examples:
  bash vps-bench.sh --mode lite --mask-ip
  bash vps-bench.sh --mode standard --output /tmp/vps-report
  bash vps-bench.sh --modules sys,route,ip --ipv4-only
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --mode)
            MODE="${2:-lite}"
            shift 2
            ;;
        --modules)
            CUSTOM_MODULES="${2:-}"
            shift 2
            ;;
        --output)
            OUTPUT_DIR="${2:-}"
            shift 2
            ;;
        --mask-ip)
            MASK_IP=1
            shift
            ;;
        --ipv4-only)
            IP_FAMILY="4"
            shift
            ;;
        --ipv6-only)
            IP_FAMILY="6"
            shift
            ;;
        --timeout)
            MOD_TIMEOUT="${2:-600}"
            shift 2
            ;;
        --force)
            FORCE=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "[ERROR] Unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
done

# Resolve module list
if [[ -n "$CUSTOM_MODULES" ]]; then
    MODULES="$CUSTOM_MODULES"
else
    case "$MODE" in
        lite)       MODULES="sys,ping,route,ip" ;;
        standard)   MODULES="sys,disk,ping,route,ip" ;;
        full)       MODULES="sys,yabs,ping,route,ip" ;;
        ip-only)    MODULES="sys,ip" ;;
        route-only) MODULES="sys,ping,route" ;;
        *)
            echo "[ERROR] Invalid mode: $MODE (use lite|standard|full|ip-only|route-only)" >&2
            exit 1
            ;;
    esac
fi

HOST_TAG="$(hostname 2>/dev/null | tr -cd 'A-Za-z0-9._-' || echo 'vps')"
TIMESTAMP="$(date -u '+%Y%m%d_%H%M%S')"
if [[ -z "$OUTPUT_DIR" ]]; then
    OUTPUT_DIR="./vps-test-output/${HOST_TAG}_${TIMESTAMP}"
fi
mkdir -p "$OUTPUT_DIR"
RAW_LOG="${OUTPUT_DIR}/raw.log"

# Utility helpers
has_cmd() {
    command -v "$1" >/dev/null 2>&1
}

strip_ansi() {
    sed -E 's/\x1B\[[0-9;?]*[ -/]*[@-~]//g; s/\r//g'
}

mask_ips_stream() {
    if [[ "$MASK_IP" -eq 1 ]]; then
        sed -E \
            -e 's/\b(1\.1\.1\.1|8\.8\.8\.8|223\.5\.5\.5|119\.29\.29\.29|127\.[0-9]+\.[0-9]+\.[0-9]+|10\.[0-9]+\.[0-9]+\.[0-9]+|192\.168\.[0-9]+\.[0-9]+)\b/__KEEP__\1__KEEP__/g' \
            -e 's/\b([0-9]{1,3}\.[0-9]{1,3})\.[0-9]{1,3}\.[0-9]{1,3}\b/\1.x.x/g' \
            -e 's/__KEEP__([0-9.]+)__KEEP__/\1/g' \
            -e 's/([0-9a-fA-F]{1,4}:[0-9a-fA-F]{1,4}):([0-9a-fA-F]{0,4}:)+[0-9a-fA-F]{0,4}/\1:xxxx:xxxx/g'
    else
        cat
    fi
}

run_with_timeout() {
    if has_cmd timeout; then
        timeout "$MOD_TIMEOUT" "$@"
    else
        "$@"
    fi
}

log_header() {
    local mod="$1"
    printf "\n============================================================\n"
    printf "=== MODULE: %s (started %s UTC) ===\n" "$mod" "$(date -u '+%Y-%m-%d %H:%M:%S')"
    printf "============================================================\n"
}

get_total_ram_swap_mb() {
    awk '
        /MemTotal:/  { mem=$2 }
        /SwapTotal:/ { swap=$2 }
        END { printf "%d\n", int((mem + swap) / 1024) }
    ' /proc/meminfo 2>/dev/null || echo 0
}

get_free_disk_mb() {
    df -Pm . 2>/dev/null | awk 'NR==2 {print $4}' || echo 0
}

measure_cpu_steal() {
    # Zero-dependency 3-second CPU steal (%) sample from /proc/stat
    if [[ ! -r /proc/stat ]]; then
        echo "N/A"
        return
    fi
    local s1 s2
    s1=$(awk '/^cpu / {print $2,$3,$4,$5,$6,$7,$8,$9}' /proc/stat)
    sleep 3
    s2=$(awk '/^cpu / {print $2,$3,$4,$5,$6,$7,$8,$9}' /proc/stat)
    awk -v a="$s1" -v b="$s2" 'BEGIN {
        split(a, x, " "); split(b, y, " ");
        tot=0;
        for (i=1; i<=8; i++) tot += (y[i] - x[i]);
        steal = y[8] - x[8];
        if (tot <= 0) { printf "0.00%%\n" }
        else { printf "%.2f%%\n", (steal * 100.0) / tot }
    }'
}

detect_virt() {
    if has_cmd systemd-detect-virt; then
        systemd-detect-virt 2>/dev/null || echo "unknown"
    elif [[ -f /proc/user_beancounters ]]; then
        echo "openvz"
    elif grep -qaE 'lxc|container' /proc/1/cgroup 2>/dev/null; then
        echo "lxc"
    elif grep -qi 'hypervisor' /proc/cpuinfo 2>/dev/null; then
        echo "kvm/vm"
    else
        echo "dedicated/unknown"
    fi
}

# -------------------- MODULES --------------------

mod_sys() {
    log_header "sys"
    echo "VPS-TEST Version : $VERSION"
    echo "Mode / Modules   : $MODE ($MODULES)"
    echo "Timestamp (UTC)  : $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
    echo "Hostname         : $HOST_TAG"

    local os_pretty="Unknown"
    if [[ -r /etc/os-release ]]; then
        os_pretty=$(awk -F= '/^PRETTY_NAME=/ {gsub(/"/,"",$2); print $2}' /etc/os-release)
    fi
    echo "OS               : $os_pretty"
    echo "Kernel           : $(uname -r) ($(uname -m))"
    echo "Virtualization   : $(detect_virt)"
    echo "Uptime           : $(uptime -p 2>/dev/null || uptime)"

    local cpu_model cpu_cores aes_flag vmx_flag
    cpu_model=$(awk -F: '/model name|Model Name|Hardware/ {gsub(/^[ \t]+/,"",$2); print $2; exit}' /proc/cpuinfo 2>/dev/null || echo "Unknown")
    cpu_cores=$(nproc 2>/dev/null || grep -c '^processor' /proc/cpuinfo 2>/dev/null || echo "?")
    grep -qwi 'aes' /proc/cpuinfo 2>/dev/null && aes_flag="Enabled" || aes_flag="Disabled"
    grep -qwiE 'vmx|svm' /proc/cpuinfo 2>/dev/null && vmx_flag="Enabled" || vmx_flag="Disabled"
    echo "CPU Model        : $cpu_model"
    echo "CPU Cores        : $cpu_cores vCPU"
    echo "AES-NI / VMX     : AES-NI=$aes_flag | NestedVirt=$vmx_flag"
    echo "CPU Steal (3s)   : $(measure_cpu_steal)"

    if has_cmd free; then
        echo "--- Memory & Swap ---"
        free -h
    fi

    echo "--- Disk Usage (/) ---"
    df -h / 2>/dev/null || df -h

    local tcp_cc tcp_qdisc
    tcp_cc=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || cat /proc/sys/net/ipv4/tcp_congestion_control 2>/dev/null || echo "unknown")
    tcp_qdisc=$(sysctl -n net.core.default_qdisc 2>/dev/null || cat /proc/sys/net/core/default_qdisc 2>/dev/null || echo "unknown")
    echo "TCP CC / Qdisc   : $tcp_cc / $tcp_qdisc"

    if has_cmd curl; then
        echo "--- Public IP & ASN ---"
        if [[ "$IP_FAMILY" != "6" ]]; then
            local ip4_info
            ip4_info=$(curl -4 -sS --max-time 8 https://ipinfo.io/json 2>/dev/null | tr '\n' ' ' || true)
            echo "IPv4 Info        : ${ip4_info:-unavailable}"
        fi
        if [[ "$IP_FAMILY" != "4" ]]; then
            local ip6_addr
            ip6_addr=$(curl -6 -sS --max-time 6 https://api6.ipify.org 2>/dev/null || true)
            echo "IPv6 Addr        : ${ip6_addr:-unavailable}"
        fi
    fi
}

mod_ping() {
    log_header "ping"
    if ! has_cmd ping; then
        echo "[WARN] ping command not found, skipping latency/jitter probe."
        return
    fi

    local targets=(
        "Cloudflare_Anycast|1.1.1.1"
        "Google_Anycast|8.8.8.8"
        "China_AliDNS|223.5.5.5"
        "China_DNSPod|119.29.29.29"
    )

    for entry in "${targets[@]}"; do
        local label="${entry%%|*}"
        local host="${entry##*|}"
        echo ">>> Ping $label ($host, 10 packets)"
        ping -c 10 -i 0.2 -W 2 "$host" 2>&1 | tail -n 3 || echo "[WARN] ping failed for $host"
    done
}

mod_disk() {
    log_header "disk"
    local free_mb
    free_mb=$(get_free_disk_mb)
    if [[ "$FORCE" -eq 0 && "$free_mb" -lt 2048 ]]; then
        echo "[SKIP] Free disk space (${free_mb} MB) < 2048 MB. Pass --force to override."
        return
    fi
    if ! has_cmd curl; then
        echo "[ERROR] curl is required to run YABS FIO disk benchmark."
        return
    fi
    echo "[INFO] Running YABS FIO-only disk benchmark (-i -g)..."
    run_with_timeout bash -c 'curl -sL https://yabs.sh | bash -s -- -i -g'
}

mod_yabs() {
    log_header "yabs"
    if ! has_cmd curl; then
        echo "[ERROR] curl is required to run YABS."
        return
    fi

    local yabs_flags=()
    local ram_swap_mb free_mb
    ram_swap_mb=$(get_total_ram_swap_mb)
    free_mb=$(get_free_disk_mb)

    if [[ "$FORCE" -eq 0 && "$ram_swap_mb" -lt 1024 ]]; then
        echo "[GUARD] Total RAM+Swap (${ram_swap_mb} MB) < 1024 MB; auto-skipping Geekbench 6 (-g) to prevent OOM. Pass --force to override."
        yabs_flags+=("-g")
    fi
    if [[ "$FORCE" -eq 0 && "$free_mb" -lt 2048 ]]; then
        echo "[GUARD] Free disk (${free_mb} MB) < 2048 MB; auto-skipping FIO (-f). Pass --force to override."
        yabs_flags+=("-f")
    fi
    if [[ "$IP_FAMILY" == "4" ]]; then
        yabs_flags+=("-4")
    elif [[ "$IP_FAMILY" == "6" ]]; then
        yabs_flags+=("-6")
    fi

    echo "[INFO] Running YABS with flags: ${yabs_flags[*]:-(default full)}"
    run_with_timeout bash -c "curl -sL https://yabs.sh | bash -s -- ${yabs_flags[*]:-}"
}

mod_route() {
    log_header "route"
    if has_cmd curl; then
        echo ">>> China 3-ISP Return Route Summary (backtrace)"
        local arch bt_arch bt_tmp bt_runner=""
        arch="$(uname -m)"
        case "$arch" in
            x86_64|amd64)  bt_arch="amd64" ;;
            aarch64|arm64) bt_arch="arm64" ;;
            *)             bt_arch="" ;;
        esac
        if [[ -n "$bt_arch" ]]; then
            bt_tmp="$(mktemp -d)"
            if [[ "$(id -u)" -ne 0 ]] && has_cmd sudo && sudo -n true 2>/dev/null; then
                bt_runner="sudo"
            fi
            if curl -sSL "https://github.com/zhanghanyun/backtrace/releases/latest/download/backtrace-linux-${bt_arch}.tar.gz" | tar -xz -C "$bt_tmp" 2>/dev/null; then
                run_with_timeout $bt_runner "${bt_tmp}/backtrace" || echo "[WARN] backtrace failed (requires root/CAP_NET_RAW for raw ICMP)"
            else
                echo "[WARN] failed to download backtrace binary for linux-${bt_arch}"
            fi
            rm -rf "$bt_tmp"
        else
            echo "[WARN] unsupported architecture ($arch) for backtrace binary"
        fi
    else
        echo "[WARN] curl not found; cannot run backtrace."
    fi

    if has_cmd nexttrace; then
        echo ">>> Detailed NextTrace Return Probes (Shanghai CT / CU / CM)"
        run_with_timeout nexttrace -q 1 -M 202.96.209.133 || true
        run_with_timeout nexttrace -q 1 -M 210.22.97.1 || true
        run_with_timeout nexttrace -q 1 -M 211.136.112.200 || true
    else
        echo "[INFO] nexttrace not installed; using backtrace summary above."
    fi
}

mod_ip() {
    log_header "ip"
    if ! has_cmd curl; then
        echo "[ERROR] curl is required to run IPQuality."
        return
    fi

    export TERM="${TERM:-xterm}"
    local ipq_flags=("-y" "-n")
    if [[ "$IP_FAMILY" == "4" ]]; then
        ipq_flags+=("-4")
    elif [[ "$IP_FAMILY" == "6" ]]; then
        ipq_flags+=("-6")
    fi

    echo "[INFO] Running IPQuality (check.place) with flags: ${ipq_flags[*]}"
    run_with_timeout bash -c "TERM=xterm bash <(curl -Ls https://IP.Check.Place) ${ipq_flags[*]}" || echo "[WARN] IPQuality exited with non-zero status"
}

# -------------------- MAIN --------------------

echo "[VPS-TEST] Starting benchmark | mode=$MODE | modules=$MODULES | output=$OUTPUT_DIR"

IFS=',' read -r -a MOD_ARR <<< "$MODULES"
for mod in "${MOD_ARR[@]}"; do
    mod_clean="$(echo "$mod" | tr -d '[:space:]')"
    mod_file="${OUTPUT_DIR}/${mod_clean}.log"
    case "$mod_clean" in
        sys|ping|disk|yabs|route|ip)
            "mod_${mod_clean}" 2>&1 | strip_ansi | mask_ips_stream | tee "$mod_file" | tee -a "$RAW_LOG"
            ;;
        "")
            ;;
        *)
            echo "[WARN] Unknown module '$mod_clean' skipped." | tee -a "$RAW_LOG"
            ;;
    esac
done

echo ""
echo "[VPS-TEST] Completed! Logs saved to: $OUTPUT_DIR"
echo "  - Combined log: $RAW_LOG"
