#!/bin/sh
# 免责声明：本项目仅供学习与技术研究，请在获得授权的环境中使用。
# 使用者应遵守适用法律法规，并自行承担使用产生的风险；本项目按 LICENSE 原样提供。
# POSIX bootstrap: Alpine/minimal images may not have Bash yet.
bootstrap_needs_bash=1
if [ -n "${BASH_VERSION:-}" ] && [ "${BASH_VERSINFO[0]:-0}" -ge 4 ]; then
    bootstrap_needs_bash=0
fi
if [ "$bootstrap_needs_bash" = 1 ]; then
    bootstrap_script="$0"
    bootstrap_temp=0
    bootstrap_source_is_script=0
    bootstrap_source_shebang=""
    if [ -f "$bootstrap_script" ] && [ -r "$bootstrap_script" ]; then
        IFS= read -r bootstrap_source_shebang < "$bootstrap_script" || :
        [ "$bootstrap_source_shebang" = '#!/bin/sh' ] && bootstrap_source_is_script=1
    fi
    if [ "$bootstrap_source_is_script" != 1 ]; then
        bootstrap_script="/tmp/onebox-bootstrap.$$.sh"
        bootstrap_suffix=0
        while ! (umask 077; set -C; : > "$bootstrap_script") 2>/dev/null; do
            bootstrap_suffix=$((bootstrap_suffix + 1))
            [ "$bootstrap_suffix" -le 9 ] || { echo '[错误] 无法创建安全的临时启动文件。' >&2; exit 1; }
            bootstrap_script="/tmp/onebox-bootstrap.$$.${bootstrap_suffix}.sh"
        done
        bootstrap_temp=1
        trap 'rm -f "$bootstrap_script"' 0
        bootstrap_url='https://raw.githubusercontent.com/liuarui/onebox/main/install.sh'
        bootstrap_wget() {
            set -- -T 15 -q -O "$bootstrap_script" "$bootstrap_url"
            # BusyBox wget has no retry option and does not use GNU's retry loop.
            case "$(wget --help 2>&1)" in *--tries*) set -- -t 1 "$@" ;; esac
            if command -v timeout >/dev/null 2>&1; then timeout -k 2 30 wget "$@"
            else wget "$@"; fi
        }
        if command -v curl >/dev/null 2>&1 && curl -fsSL --connect-timeout 10 --max-time 30 "$bootstrap_url" -o "$bootstrap_script"; then :
        elif command -v wget >/dev/null 2>&1 && bootstrap_wget; then :
        else
            echo '[错误] 无法从标准输入启动：请确认 curl/wget 可通过 HTTPS 访问 GitHub Raw。' >&2
            exit 2
        fi
        [ -s "$bootstrap_script" ] || { echo '[错误] 下载的启动脚本为空。' >&2; exit 2; }
        IFS= read -r bootstrap_shebang < "$bootstrap_script"
        [ "$bootstrap_shebang" = '#!/bin/sh' ] || { echo '[错误] 下载的启动脚本格式无效。' >&2; exit 2; }
    fi
    bootstrap_have_bash=0
    if command -v bash >/dev/null 2>&1 && bash -c '[ "${BASH_VERSINFO[0]}" -ge 4 ]' >/dev/null 2>&1; then
        bootstrap_have_bash=1
    fi
    if [ "$bootstrap_have_bash" != 1 ]; then
        case "${1:-}" in
            kns) echo '[错误] KNS 命令需要预先安装 Bash 4+；为避免低进程额度容器触发包管理器，不会自动安装 Bash。' >&2; exit 3 ;;
            -h|--help|help) printf '%s\n' '用法: sh install.sh [install|add|delete|list|links|status|check|start|stop|restart|update|cert|outbound|bbr|uninstall] [选项]' '运行命令时会自动安装 Bash；完整参数说明见 README.md。'; exit 0 ;;
        esac
        bootstrap_skip_value=0
        for bootstrap_arg do
            if [ "$bootstrap_skip_value" = 1 ]; then bootstrap_skip_value=0; continue; fi
            case "$bootstrap_arg" in
                doctor|status|logs) echo '[错误] 只读查看需要 Bash 4 或更高版本，请先自行安装 Bash。' >&2; exit 3 ;;
                --protocol|--tag|--port|--uuid|--password|--password-file|--tunnel-token-file|--cf-token-file|--cert|--method|--sni|--sni-region|--sni-category|--sni-hosts|--sni-jobs|--sni-samples|--sni-timeout|--domain|--version|--validation|--address|--edge|--strategy|--dns-server|--firewall|--lines|--source|--hop-ports|--hop-interval|--format|--look|--tun-addr|--listen-ports|--transport|--tsubasa-version) bootstrap_skip_value=1 ;;
                -*) ;;
                *) break ;;
            esac
        done
        [ "$(uname -s)" = Linux ] || { echo '[错误] 仅支持 Linux。' >&2; exit 3; }
        [ "$(id -u)" = 0 ] || { echo '[错误] 安装 Bash 需要 root，请使用 sudo sh install.sh ...。' >&2; exit 3; }
        echo '[信息] 缺少 Bash，正在自动安装。' >&2
        if command -v apk >/dev/null 2>&1; then apk add --no-cache bash ca-certificates
        elif command -v apt-get >/dev/null 2>&1; then
            apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends bash ca-certificates
        elif command -v dnf >/dev/null 2>&1; then dnf install -y bash ca-certificates
        elif command -v yum >/dev/null 2>&1; then yum install -y bash ca-certificates
        elif command -v zypper >/dev/null 2>&1; then zypper --non-interactive install bash ca-certificates
        elif command -v pacman >/dev/null 2>&1; then pacman -Syu --noconfirm --needed bash ca-certificates
        else echo '[错误] 不支持的包管理器，无法自动安装 Bash。' >&2; exit 3
        fi
        [ "$?" = 0 ] && command -v bash >/dev/null 2>&1 && bash -c '[ "${BASH_VERSINFO[0]}" -ge 4 ]' >/dev/null 2>&1 || { echo '[错误] Bash 4+ 安装失败，请检查软件源和网络。' >&2; exit 1; }
    fi
    if [ "$bootstrap_temp" = 1 ]; then
        bash -n "$bootstrap_script" || { echo '[错误] 下载的启动脚本语法检查失败。' >&2; exit 2; }
        bash "$bootstrap_script" "$@"
        bootstrap_rc=$?
        exit "$bootstrap_rc"
    fi
    exec bash "$bootstrap_script" "$@"
fi

[ "${BASH_VERSINFO[0]}" -ge 4 ] || { echo '[错误] 需要 Bash 4 或更高版本。' >&2; exit 3; }

umask 077

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
PLAIN='\033[0m'

if [ ! -t 1 ] || [ "${TERM:-dumb}" = dumb ] || [ -n "${NO_COLOR:-}" ]; then
    RED='' GREEN='' YELLOW='' CYAN='' PLAIN=''
fi
CONFIG_DIR="/etc/onebox"
CONFIG_FILE="$CONFIG_DIR/config.json"
CERT_DIR="$CONFIG_DIR/cert"
SECRETS_FILE="$CONFIG_DIR/.secrets"
FW_PORTS_FILE="$CONFIG_DIR/.fw_ports"
HOPPING_FILE="$CONFIG_DIR/port_hopping.json"
HOPPING_HELPER="/usr/local/lib/onebox/port-hopping"
TSUBASA_STATE_FILE="$CONFIG_DIR/tsubasa.json"
TSUBASA_CONFIG_FILE="$CONFIG_DIR/tsubasa.toml"
TSUBASA_BIN="/usr/local/lib/onebox/tsubasa-tun"
TSUBASA_SERVICE="onebox-tsubasa"
TSUBASA_DEFAULT_VERSION="310.34"
TSUBASA_DEFAULT_PORT="15300"
TSUBASA_DEFAULT_TUN_ADDR="10.9.0.1/24"
ACME_HOME="/var/lib/onebox/acme"
KNS_STATE_DIR="$CONFIG_DIR/kns"
KNS_INSTANCES_DIR="$KNS_STATE_DIR/instances"
KNS_CERTS_DIR="$KNS_STATE_DIR/certs"
KNS_REQUEST_DIR="/run/onebox/kns/requests"
ONEBOX_SCRIPT_VERSION="1.0.16"
KNS_ADAPTER_VERSION="1.9.0"
DEFAULT_SELF_SNI="www.python.org"
MENU_RECOVERY_FAILED=76

KERNEL_TMP_DIR=""
declare -a SB_OWNED_TEMP_FILES=()
declare -a SB_OWNED_TEMP_DIRS=()

SB_SNI_PID=""
TSUBASA_PROBE_IF=""
run_step() {
    local label="$1" log rc=0
    shift
    mkdir -p /var/log/onebox && chmod 700 /var/log/onebox || return 1
    log=$(mktemp /var/log/onebox/step.XXXXXX) || return 1
    chmod 600 "$log" || { rm -f "$log"; return 1; }
    # Keep installation transactions free of background animation jobs and their waits.
    printf '[进行中] %s\n' "$label" >&2
    if "$@" >"$log" 2>&1; then rc=0; else rc=$?; fi
    if [ "$rc" -eq 0 ]; then
        printf '[完成] %s\n' "$label" >&2
        rm -f "$log"
    else
        printf '[失败] %s（退出码 %s）\n日志：%s\n' "$label" "$rc" "$log" >&2
        printf '[诊断] Bash %s；系统架构 %s；包管理器 %s。\n' "$BASH_VERSION" "${ARCH:-未知}" "${PACKAGE_MANAGER:-未知}" >&2
        tail -n 15 "$log" >&2
    fi
    return "$rc"
}

cleanup_on_exit() {
    stop_sni_selection
    if [ -n "${CONFIG_TX_DIR:-}" ] && [ "${CONFIG_TX_RECOVERING:-0}" != 1 ]; then
        CONFIG_TX_RECOVERING=1
        restore_config_and_service || printf '事务恢复失败，备份保留: %s\n' "$CONFIG_TX_DIR" >&2
    fi
    [ -n "$KERNEL_TMP_DIR" ] && rm -rf "$KERNEL_TMP_DIR" 2>/dev/null
    if [ -n "${TSUBASA_PROBE_IF:-}" ]; then
        ip link del "$TSUBASA_PROBE_IF" >/dev/null 2>&1 || :
        TSUBASA_PROBE_IF=""
    fi
    local owned_temp
    for owned_temp in "${SB_OWNED_TEMP_FILES[@]}"; do
        [ -n "$owned_temp" ] && rm -f -- "$owned_temp" 2>/dev/null
    done
    for owned_temp in "${SB_OWNED_TEMP_DIRS[@]}"; do
        [ -n "$owned_temp" ] && rm -rf -- "$owned_temp" 2>/dev/null
    done
    local kns_request_name="${KNS_REQUEST_FILE#${KNS_REQUEST_DIR:-/run/onebox/kns/requests}/}"
    if [ -n "${KNS_REQUEST_FILE:-}" ] && [ -n "$kns_request_name" ] && [ "$kns_request_name" != . ] && [ "$kns_request_name" != .. ] && [[ "$kns_request_name" != */* ]]; then
        rm -f -- "${KNS_REQUEST_DIR:-/run/onebox/kns/requests}/$kns_request_name" 2>/dev/null
    fi
    return 0
}
cleanup_on_interrupt() {
    echo -e "\n${RED}[INFO] 接收到中断信号 (Ctrl+C)，正在清理临时文件并彻底退出...${PLAIN}" >&2
    cleanup_on_exit
    exit 130
}
NON_INTERACTIVE=0
ASSUME_YES=0
SERVICE_MANAGER=""
PACKAGE_MANAGER=""

die() { printf '[错误] %s\n' "$1" >&2; exit "${2:-1}"; }

detect_environment() {
    [ "$(uname -s)" = Linux ] || die '仅支持 Linux。' 3
    [ "$EUID" = 0 ] || die '请以 root 身份运行（sudo sh install.sh ...）。' 3
    local pm
    for pm in apk apt-get dnf yum zypper pacman; do
        if command -v "$pm" >/dev/null 2>&1; then PACKAGE_MANAGER="$pm"; break; fi
    done
    [ -n "$PACKAGE_MANAGER" ] || die '不支持的包管理器；支持 apk、apt-get、dnf、yum、zypper、pacman。' 3
    ARCH=$(uname -m)
    case "$ARCH" in
        x86_64|amd64) SB_ARCH=amd64; CF_ARCH=amd64 ;;
        aarch64|arm64) SB_ARCH=arm64; CF_ARCH=arm64 ;;
        i386|i486|i586|i686) SB_ARCH=386; CF_ARCH=386 ;;
        armv7l|armv7*) SB_ARCH=armv7; CF_ARCH=arm ;;
        armv6l|armv6*) SB_ARCH=armv6; CF_ARCH=arm ;;
        riscv64|s390x|ppc64le) SB_ARCH="$ARCH"; CF_ARCH="" ;;
        *) die "不支持的系统架构：$ARCH。" 3 ;;
    esac
    if [ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1 &&
       systemctl show --property=Version --value >/dev/null 2>&1; then
        SERVICE_MANAGER=systemd
    elif command -v rc-service >/dev/null 2>&1 && command -v rc-update >/dev/null 2>&1 &&
         [ -f /run/openrc/softlevel ]; then
        SERVICE_MANAGER=openrc
    else
        die '未检测到正在运行的 systemd 或 OpenRC。无 init 的 Docker/WSL、SysVinit、runit 等环境不支持服务管理。' 3
    fi
}

GLOBAL_IP=""
IP_LOOKUP_SKIPPED=0
GLOBAL_LATEST_VER=""
KERNEL_REINSTALLED=0

ask() {
    local __prompt="$1"
    local __var="$2"
    local __val
    if [ "$NON_INTERACTIVE" = 1 ]; then
        case "$__var" in
            proto_idx) __val="$CLI_PROTOCOL_INDEX" ;;
            PORT) __val="${CLI_PORT:-}" ;;
            input_tag) __val="${CLI_TAG:-}" ;;
            c_idx) case "$CLI_CERT" in self) __val=2 ;; real) __val=1 ;; esac ;;
            ARGO_TOKEN) __val="${CLI_TUNNEL_TOKEN:-}" ;;
            PASS) __val="${CLI_PASSWORD:-}" ;;
            auto_fw) __val="$CLI_FIREWALL" ;;
            ru) __val=y ;;
            v_mode) case "$CLI_VALIDATION" in http) __val=1 ;; dns) __val=2 ;; esac ;;
            NEW_CF_Key) __val="${CF_Key:-}" ;;
            NEW_CF_Email) __val="${CF_Email:-}" ;;
            confirmed) [ "$CLI_HTTP01_READY" = 1 ] || die 'HTTP-01 需要显式指定 --http01-ready。' 2; __val=y ;;
            un) [ "$ASSUME_YES" = 1 ] || die '无交互卸载必须指定 --yes。' 2; __val=y ;;
            reply) [ "$CLI_RESTORE_BBR" = 1 ] && __val=y || __val=n ;;
            rebuild) die '配置损坏，请先备份并手动修复；无交互模式不会清空现有节点。' ;;
            *) die "无交互操作缺少参数或遇到未支持的提示：$__prompt" 2 ;;
        esac
        printf -v "$__var" '%s' "$__val"
        return 0
    fi
    local __secret=0
    case "$__prompt" in *密码*|*Token*|*API\ Key*) __secret=1 ;; esac
    if [ "$__secret" = 1 ]; then
        IFS= read -r -s -p "$__prompt" __val; local __rc=$?; printf '\n' >&2
    else
        IFS= read -r -p "$__prompt" __val; local __rc=$?
    fi
    if [ "$__rc" != 0 ]; then
        echo -e "\n${RED}输入流已结束(检测到 EOF)，无法继续交互。${PLAIN}" >&2
        echo -e "${YELLOW}如果您是用管道方式运行(例如 curl ... | bash)，请改为:${PLAIN}" >&2
        echo -e "${YELLOW}  先下载再执行，或执行 onebox 命令进入面板。${PLAIN}" >&2
        exit 1
    fi
    printf -v "$__var" '%s' "$__val"
}

pause() {
    [ "$NON_INTERACTIVE" = 0 ] || return 0
    while read -r -t 0.1; do :; done
    echo ""
    ask "按回车键继续..." _PAUSE_DUMMY
}

lookup_public_ip_endpoint() {
    # Viewing a node must not inherit wget retries or wait on a failing proxy.
    # Prefer one downloader per endpoint and keep the entire request bounded.
    if command -v curl >/dev/null 2>&1; then
        if command -v timeout >/dev/null 2>&1; then
            timeout -k 1 3 curl -q --noproxy '*' -fsS --connect-timeout 1 --max-time 2 --retry 0 "$1" 2>/dev/null
        else
            curl -q --noproxy '*' -fsS --connect-timeout 1 --max-time 2 --retry 0 "$1" 2>/dev/null
        fi
    elif command -v timeout >/dev/null 2>&1 && command -v wget >/dev/null 2>&1; then
        timeout -k 1 3 wget -T 2 -qO - "$1" 2>/dev/null
    else
        return 1
    fi
}

get_ip() {
    IP_LOOKUP_SKIPPED=0
    if [ -n "${CLI_ADDRESS:-}" ]; then GLOBAL_IP="$CLI_ADDRESS"; return 0; fi
    if [ -z "$GLOBAL_IP" ]; then
        local IP_CACHE="$CONFIG_DIR/.ip_cache"
        local IP_TTL=300 c_time='' c_ip='' now=''
        local valid_cache_ip=0
        # Read the tiny cache with Bash builtins so a full cgroup PID budget
        # does not trigger several failing forks before we can show node data.
        if [ -r "$IP_CACHE" ]; then
            { IFS= read -r c_time || :; IFS= read -r c_ip || :; } < "$IP_CACHE"
            if [[ "$c_ip" =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}$ ]] ||
               [[ "$c_ip" == *:* && "$c_ip" =~ ^[0-9a-fA-F:]+$ ]]; then
                valid_cache_ip=1
            fi
        fi

        # The probe reads procfs/cgroup files using shell builtins. Leave room
        # for the command-substitution shell, timeout, and curl before trying
        # the network; Bash may otherwise retry a failed fork indefinitely.
        onebox_probe_pids_budget
        local pid_headroom="$sni_pid_headroom" pid_source="$sni_pid_source"

        # Bash's printf time format avoids forking date just to validate a cache.
        printf -v now '%(%s)T' -1 2>/dev/null || now=''
        # Bash 4.0/4.1 lack printf's %T format; use date only when there is
        # enough process headroom to do so safely.
        if [ -z "$now" ] && { [ "$pid_headroom" -lt 0 ] || [ "$pid_headroom" -ge 8 ]; }; then
            now=$(date +%s 2>/dev/null)
        fi
        if [ "$valid_cache_ip" = 1 ] && [[ "$c_time" =~ ^[0-9]+$ && "$now" =~ ^[0-9]+$ ]] &&
           [ "$c_time" -le "$now" ] && [ $((now-c_time)) -le "$IP_TTL" ]; then
            GLOBAL_IP="$c_ip"
            return 0
        fi

        if [ "$pid_headroom" -ge 0 ] && [ "$pid_headroom" -lt 8 ]; then
            IP_LOOKUP_SKIPPED=1
            printf '[提示] 剩余进程额度不足（%s），已跳过公网 IP 查询；节点详情仍会显示，分享链接请稍后重试或用 --address 指定。\n' \
                "$pid_source" >&2
            return 1
        fi

        printf '[信息] 正在查询公网地址（超时后可用 onebox links --address 手动指定）...\n' >&2
        local ip
        ip=$(lookup_public_ip_endpoint https://ipv4.icanhazip.com)
        if [[ "$ip" =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}$ ]]; then
            GLOBAL_IP="$ip"
        else
            ip=$(lookup_public_ip_endpoint https://ipv6.icanhazip.com)
            if [[ "$ip" == *:* && "$ip" =~ ^[0-9a-fA-F:]+$ ]]; then
                GLOBAL_IP="$ip"
            fi
        fi

        if [ -n "$GLOBAL_IP" ] && [ "${ONEBOX_LOCKED:-0}" = 1 ]; then
            # CONFIG_DIR normally exists already; create it only on a
            # successful lookup, and rely on the script's umask 077.
            [ -d "$CONFIG_DIR" ] || mkdir -p "$CONFIG_DIR" 2>/dev/null || :
            printf -v now '%(%s)T' -1 2>/dev/null || now=''
            if [ -z "$now" ] && { [ "$pid_headroom" -lt 0 ] || [ "$pid_headroom" -ge 8 ]; }; then
                now=$(date +%s 2>/dev/null)
            fi
            if [[ "$now" =~ ^[0-9]+$ ]]; then
                printf '%s\n%s\n' "$now" "$GLOBAL_IP" > "$IP_CACHE" 2>/dev/null || :
            fi
        fi
    fi
    [ -n "$GLOBAL_IP" ] || { printf '[提示] 未查到公网 IP；节点配置仍可查看，分享链接请用 --address 指定。\n' >&2; return 1; }
    return 0
}

get_latest_version() {
    mkdir -p "$CONFIG_DIR" 2>/dev/null
    local CACHE_FILE="$CONFIG_DIR/.version_cache"
    [ -f "$CACHE_FILE" ] && chmod 600 "$CACHE_FILE" 2>/dev/null

    local CACHE_TTL=3600
    local NOW
    NOW=$(date +%s)

    if [ -z "$GLOBAL_LATEST_VER" ]; then
        if [ -f "$CACHE_FILE" ]; then
            local CACHE_TIME
            CACHE_TIME=$(head -n 1 "$CACHE_FILE" 2>/dev/null)
            local CACHE_VER
            CACHE_VER=$(tail -n 1 "$CACHE_FILE" 2>/dev/null)
            if [[ "$CACHE_TIME" =~ ^[0-9]+$ ]] && [ $((NOW - CACHE_TIME)) -le $CACHE_TTL ] && [ -n "$CACHE_VER" ]; then
                GLOBAL_LATEST_VER="$CACHE_VER"
                echo "$GLOBAL_LATEST_VER"
                return
            fi
        fi

        local res
        res=$(http_get "https://api.github.com/repos/SagerNet/sing-box/releases/latest" \
              | grep '"tag_name":' \
              | sed -E 's/.*"tag_name"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/' \
              | head -n 1)
        if [[ "$res" =~ ^v?[0-9]+\.[0-9]+\.[0-9]+ ]]; then
            GLOBAL_LATEST_VER=${res#v}
            echo "$NOW" > "$CACHE_FILE"
            echo "$GLOBAL_LATEST_VER" >> "$CACHE_FILE"
            chmod 600 "$CACHE_FILE" 2>/dev/null
        fi
    fi
    echo "$GLOBAL_LATEST_VER"
}

JQ_DNS_LOCAL='.dns.servers |= (. // []) |
  if (.dns.servers | map(select(.tag == "dns-local")) | length == 0) then
    .dns.servers += [{"tag": "dns-local", "type": "local"}]
  else . end'

sb_bin_ge_112() {
    local bin="${1:-/usr/local/lib/onebox/sing-box}"
    local ver
    ver=$( ( "$bin" version ) 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n 1)
    [ -z "$ver" ] && return 1
    local major minor
    major=$(echo "$ver" | cut -d. -f1)
    minor=$(echo "$ver" | cut -d. -f2)
    [[ "$major" =~ ^[0-9]+$ ]] && [[ "$minor" =~ ^[0-9]+$ ]] || return 1
    [ "$major" -gt 1 ] && return 0
    { [ "$major" -eq 1 ] && [ "$minor" -ge 12 ]; } && return 0
    return 1
}

sb_ge_112() {
    sb_bin_ge_112 "/usr/local/lib/onebox/sing-box"
}

upgrade_config_schema() {
    local target_file="${1:-$CONFIG_FILE}"
    local is_112="${2:-0}"
    [ -f "$target_file" ] || return 0
    local tmp
    tmp=$(mktemp "${target_file}.upg.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$tmp")
    cp -p "$target_file" "$tmp" || { rm -f "$tmp"; return 1; }

    local filter='(.route.rules[]? | select(has("geoip") and .geoip == "private")) |= (del(.geoip) | .ip_is_private = true) |
      if ((.outbounds? // []) | map(select(.tag=="direct")) | length) == 0 then
        .outbounds = ((.outbounds // []) + [{"type":"direct","tag":"direct"}])
      else . end'

    if [ "$is_112" -eq 1 ]; then
        filter="$filter |
          (.dns.servers[]? | select(.tag==\"onebox-outbound-dns\" and has(\"address\"))) |=
            (if .address == \"local\" then {tag:.tag,type:\"local\"}
             else {tag:.tag,type:\"udp\",server:(.address | sub(\"^udp://\";\"\") | ltrimstr(\"[\") | rtrimstr(\"]\"))} end) |
          (.route.rules[]? | select(.outbound==\"block\")) |= (del(.outbound) | .action=\"reject\") |
          .outbounds |= map(select(.type!=\"block\")) |
          if (([.outbounds[]? | select(has(\"domain_strategy\") or has(\"domain_resolver\"))] | length) > 0) then
            $JQ_DNS_LOCAL |
            (any(.dns.servers[]?; .tag==\"onebox-outbound-dns\")) as \$managed_dns |
            (.outbounds[] | select(has(\"domain_strategy\"))) |= (.domain_resolver = {\"server\": (if \$managed_dns and (.tag==\"direct\" or .tag==\"onebox-youtube\") then \"onebox-outbound-dns\" else \"dns-local\" end), \"strategy\": .domain_strategy} | del(.domain_strategy)) |
            (.outbounds[] | select(has(\"domain_resolver\"))) |= (if (.domain_resolver | type) == \"object\" then (if .domain_resolver.server == null or .domain_resolver.server == \"\" then .domain_resolver.server = \"dns-local\" else . end) else . end)
          else . end"
    fi

    if jq "$filter" "$target_file" > "$tmp" &&
       jq -e 'type == "object" and (.inbounds | type == "array")' "$tmp" >/dev/null &&
       chmod 600 "$tmp" && mv -f "$tmp" "$target_file"; then
        return 0
    fi
    rm -f "$tmp"
    return 1
}

check_port_in_config() {
    local port="$1"
    local proto="${2:-both}"
    local exclude_tag="${3:-}"
    if [ "$proto" != tcp ] && hopping_port_reserved "$port"; then return 0; fi
    if [ "$proto" != tcp ] && [ -f "$TSUBASA_STATE_FILE" ] && [ ! -L "$TSUBASA_STATE_FILE" ]; then
        local ts_tag ts_start ts_end
        IFS=$'\t' read -r ts_tag ts_start ts_end < <(
            jq -r 'select(.schema == 1 and (.node | type) == "object") |
              [.node.tag // "", .node.port // 0, .node.end_port // .node.port // 0] | @tsv' "$TSUBASA_STATE_FILE" 2>/dev/null
        )
        if [ -n "$ts_tag" ] && [ "$ts_tag" != "$exclude_tag" ] &&
           [ "$port" -ge "$ts_start" ] && [ "$port" -le "$ts_end" ]; then
            return 0
        fi
    fi
    [ -f "$CONFIG_FILE" ] || return 1
    local existing
    existing=$(jq -r --argjson p "$port" --arg ex "$exclude_tag" '
      .inbounds[]?
      | select(.listen_port == $p and .tag != $ex)
      | "\(.type)|\(if .transport.type == "ws" then "ws" else "" end)"
    ' "$CONFIG_FILE" 2>/dev/null)
    [ -z "$existing" ] && return 1
    local e_type _e_ws e_proto
    while IFS='|' read -r e_type _e_ws; do
        [ -z "$e_type" ] && continue
        case "$e_type" in
            hysteria2|tuic) e_proto="udp" ;;
            anytls|vless)   e_proto="tcp" ;;
            shadowsocks)    e_proto="both" ;;
            *)              e_proto="both" ;;
        esac
        if [ "$proto" = "both" ] || [ "$e_proto" = "both" ] || [ "$proto" = "$e_proto" ]; then
            return 0
        fi
    done <<< "$existing"
    return 1
}

check_port() {
    local port=$1
    local proto=${2:-both}
    local exclude_tag=${3:-}
    if check_port_in_config "$port" "$proto" "$exclude_tag"; then
        return 0
    fi
    local ss_arg="-tuln"
    [ "$proto" == "tcp" ] && ss_arg="-tln"
    [ "$proto" == "udp" ] && ss_arg="-uln"

    local listeners
    if command -v ss >/dev/null 2>&1; then
        listeners=$(ss "$ss_arg" 2>/dev/null) || { echo '[错误] 无法读取监听端口。' >&2; return 0; }
    else
        echo '[错误] 缺少 ss，无法确认端口空闲。' >&2
        return 0
    fi
    printf '%s\n' "$listeners" | grep -qE "[^[:space:]]:${port}([[:space:]]|$)"
}

rand_port() {
    local port attempt
    for ((attempt=0; attempt<100; attempt++)); do
        port=$(( ( (RANDOM << 15) | RANDOM ) % 55001 + 10000 ))
        if ! check_port "$port" both; then printf '%s\n' "$port"; return 0; fi
    done
    printf '[错误] 无法找到空闲端口。\n' >&2
    return 1
}

url_encode() {
    jq -rn --arg s "$1" '$s|@uri'
}

wrap_ipv6() {
    local ip=$1
    if [[ "$ip" == *":"* ]]; then
        echo "[$ip]"
    else
        echo "$ip"
    fi
}

save_secret() {
    local key=$1
    local val=$2
    [[ "$key" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || return 1
    [[ "$val" != *$'\n'* && "$val" != *$'\r'* && "$val" != *"'"* ]] || {
        printf '%s\n' 'secrets 值包含不支持的换行或单引号，未写入。' >&2
        return 1
    }
    mkdir -p "$CONFIG_DIR" 2>/dev/null
    touch "$SECRETS_FILE" || return 1
    local tmp
    tmp=$(mktemp "${SECRETS_FILE}.tmp.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$tmp")
    grep -v "^${key}=" "$SECRETS_FILE" > "$tmp" 2>/dev/null
    local rc=$?
    if [ "$rc" -le 1 ] && echo "${key}='${val}'" >> "$tmp"; then
        if chmod 600 "$tmp" && mv -f "$tmp" "$SECRETS_FILE"; then return 0; fi
        rm -f "$tmp"
        printf '%s\n' 'secrets 原子替换失败。' >&2
        return 1
    fi
    rm -f "$tmp"
    echo -e "${RED}[错误] 写入 secrets 失败，已保留原文件！${PLAIN}" >&2
    return 1
}

remove_secret() {
    local key="$1" tmp rc
    [[ "$key" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || return 1
    [ -f "$SECRETS_FILE" ] || return 0
    tmp=$(mktemp "${SECRETS_FILE}.tmp.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$tmp")
    grep -v "^${key}=" "$SECRETS_FILE" > "$tmp"
    rc=$?
    if [ "$rc" -le 1 ] && chmod 600 "$tmp" && mv -f "$tmp" "$SECRETS_FILE"; then return 0; fi
    rm -f "$tmp"
    return 1
}

load_secrets() {
    local line key val
    for key in $(compgen -A variable); do
        case "$key" in
            REAL_DOMAIN|SELF_DOMAIN|REAL_CERT_OWNED|INSTALLER_SRC|CERT_TYPE|DOMAIN|ARGO_SERVICES|OUTBOUND_STATE|TSUBASA_PASSWORD) unset "$key" || return 1 ;;
            REALITY_PUB_*|ARGO_IP_*|ARGO_DOMAIN_*)
                [[ "$key" =~ ^(REALITY_PUB|ARGO_IP|ARGO_DOMAIN)_[0-9]+$ ]] && { unset "$key" || return 1; } ;;
        esac
    done
    [ -f "$SECRETS_FILE" ] || return 0
    [ -r "$SECRETS_FILE" ] || return 1
    while IFS= read -r line || [ -n "$line" ]; do
        [[ "$line" =~ ^([A-Za-z_][A-Za-z0-9_]*)=\'(.*)\'$ ]] || continue
        key="${BASH_REMATCH[1]}"
        val="${BASH_REMATCH[2]}"
        case "$key" in
            REAL_DOMAIN|SELF_DOMAIN|REAL_CERT_OWNED|INSTALLER_SRC|CERT_TYPE|DOMAIN|ARGO_SERVICES|OUTBOUND_STATE|TSUBASA_PASSWORD) ;;
            *) [[ "$key" =~ ^(REALITY_PUB|ARGO_IP|ARGO_DOMAIN)_[0-9]+$ ]] || continue ;;
        esac
        printf -v "$key" '%s' "$val" || return 1
    done < "$SECRETS_FILE"
    return 0
}

apply_jq_config() {
    local filter="$1" tmp
    shift
    tmp=$(mktemp "${CONFIG_FILE}.tmp.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$tmp")
    if jq "$@" "$filter" "$CONFIG_FILE" > "$tmp" &&
       jq -e 'type == "object" and (.inbounds | type == "array")' "$tmp" >/dev/null &&
       chmod 600 "$tmp" && mv -f "$tmp" "$CONFIG_FILE"; then
        return 0
    fi
    rm -f "$tmp"
    printf '%s\n' '配置生成或写入失败，原文件未主动删除。' >&2
    return 1
}

wget_fetch_once() {
    local url="$1" out="$2" network_timeout="$3" total_timeout="$4"
    local -a retry_options=()
    case "$(wget --help 2>&1)" in *--tries*) retry_options=(-t 1) ;; esac
    if command -v timeout >/dev/null 2>&1; then
        timeout -k 2 "$total_timeout" wget -T "$network_timeout" "${retry_options[@]}" -qO "$out" "$url"
    else
        wget -T "$network_timeout" "${retry_options[@]}" -qO "$out" "$url"
    fi
}

http_get() {
    local url="$1" body
    if command -v curl >/dev/null 2>&1; then
        if body=$(curl -fsSL --connect-timeout 5 --max-time 10 "$url" 2>/dev/null); then
            printf '%s' "$body"
            return 0
        fi
    fi
    if command -v wget >/dev/null 2>&1; then
        if body=$(wget_fetch_once "$url" - 10 12 2>/dev/null); then
            printf '%s' "$body"
            return 0
        fi
    fi
    return 1
}

copy_or_fetch_script() {
    local installer="$1" target="$2"
    if [ -n "$installer" ] && [[ "$installer" != /dev/* ]] && [ -f "$installer" ]; then
        cp -- "$installer" "$target"
    else
        fetch_url "https://raw.githubusercontent.com/liuarui/onebox/main/install.sh" "$target"
    fi
}
valid_script_file() {
    local script="$1"
    [ -s "$script" ] \
        && head -n 1 "$script" | grep -q '^#!/bin/sh' \
        && tail -n 5 "$script" | grep -q '^# ONEBOX_ENTRYPOINT$' \
        && grep -q '^install_kernel() {' "$script" \
        && grep -q '^add_config() {' "$script" \
        && bash -n "$script" 2>/dev/null
}

prepare_script_path() {
    local source="$1" dir
    case "$source" in
        /dev/fd/*|/proc/*/fd/*|/dev/stdin)
            # Process substitution is a consumed stream; fetch a reusable file
            # for the flock child and the installed onebox command.
            ensure_deps curl || return 1
            dir=$(mktemp -d /tmp/onebox-bootstrap.XXXXXX) || return 1
            SB_OWNED_TEMP_DIRS+=("$dir")
            ONEBOX_SELF="$dir/install.sh"
            if ! copy_or_fetch_script "" "$ONEBOX_SELF" || ! valid_script_file "$ONEBOX_SELF"; then
                printf '[错误] 无法下载或校验启动脚本，请检查 GitHub Raw 连接后重试。\n' >&2
                return 1
            fi ;;
        *)
            ONEBOX_SELF=$(readlink -f -- "$source") || return 1
            if [ ! -f "$ONEBOX_SELF" ] || [ ! -r "$ONEBOX_SELF" ]; then
                printf '[错误] 无法读取脚本文件：%s\n' "$source" >&2
                return 1
            fi ;;
    esac
}

fetch_script() {
    local t
    local installer="${1:-}"
    mkdir -p /usr/local/bin || return 1
    t=$(mktemp /usr/local/bin/.onebox.XXXXXX) || return 1
    SB_OWNED_TEMP_FILES+=("$t")
    if copy_or_fetch_script "$installer" "$t" && valid_script_file "$t"; then
        if chmod 755 "$t" && mv -f "$t" /usr/local/bin/onebox; then
            return 0
        fi
        rm -f "$t"
        printf '%s\n' '脚本写入失败，未完成更新。' >&2
        return 1
    fi
    rm -f "$t"
    return 1
}

register_argo_service() {
    local svc="$1"
    [[ "$svc" =~ ^cloudflared-[a-zA-Z0-9_-]+$ ]] || return 1
    load_secrets || return 1
    case ",${ARGO_SERVICES:-}," in
        *",$svc,"*) return 0 ;;
    esac
    local updated="${ARGO_SERVICES:+${ARGO_SERVICES},}${svc}"
    save_secret ARGO_SERVICES "$updated" || return 1
    ARGO_SERVICES="$updated"
}

unregister_argo_service() {
    local target="$1" svc updated=""
    local -a registered=()
    [[ "$target" =~ ^cloudflared-[A-Za-z0-9_-]+$ ]] || return 1
    load_secrets || return 1
    [ -n "${ARGO_SERVICES:-}" ] || return 0
    IFS=',' read -r -a registered <<< "$ARGO_SERVICES"
    for svc in "${registered[@]}"; do
        [ -n "$svc" ] || continue
        [ "$svc" = "$target" ] && continue
        updated="${updated:+${updated},}${svc}"
    done
    if [ -n "$updated" ]; then
        save_secret ARGO_SERVICES "$updated" || return 1
        ARGO_SERVICES="$updated"
    else
        remove_secret ARGO_SERVICES || return 1
        unset ARGO_SERVICES
    fi
    return 0
}

cleanup_node_secrets() {
    local port="$1" type="$2" is_argo="${3:-0}"
    if [ "$is_argo" -eq 1 ]; then
        remove_secret "ARGO_IP_${port}" || return 1
        remove_secret "ARGO_DOMAIN_${port}" || return 1
    elif [ "$type" == "vless" ]; then
        remove_secret "REALITY_PUB_${port}" || return 1
    fi
    return 0
}

hopping_load() {
    HOPPING_STATE='{}'
    [ -e "$HOPPING_FILE" ] || [ -L "$HOPPING_FILE" ] || return 0
    [ -f "$HOPPING_FILE" ] && [ ! -L "$HOPPING_FILE" ] || return 1
    HOPPING_STATE=$(jq -ce '
      def integer: type == "number" and floor == .;
      select(type == "object") | select(all(to_entries[];
        (.key | test("^[A-Za-z0-9_-]+$")) and
        (.value | type == "object" and
          (.start | integer and . >= 1 and . <= 65535) and
          (.end | integer and . >= 1 and . <= 65535) and .start < .end and
          (.interval | integer and . >= 5 and . <= 3600))))
    ' "$HOPPING_FILE") || { printf '[错误] 端口跳跃记录无法读取，已取消操作。\n' >&2; return 1; }
}

hopping_write() {
    local tmp
    tmp=$(mktemp "$CONFIG_DIR/.hopping.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$tmp")
    if ! printf '%s\n' "$HOPPING_STATE" > "$tmp" || ! chmod 600 "$tmp" || ! mv -f "$tmp" "$HOPPING_FILE"; then
        rm -f "$tmp"; return 1
    fi
}

hopping_port_reserved() {
    [ -e "$HOPPING_FILE" ] || [ -L "$HOPPING_FILE" ] || return 1
    hopping_load || return 0
    jq -e --argjson p "$1" 'any(.[]; .start <= $p and $p <= .end)' <<< "$HOPPING_STATE" >/dev/null
}

valid_hopping_range() {
    [[ "$1" =~ ^([1-9][0-9]{0,4})-([1-9][0-9]{0,4})$ ]] &&
        [ "${BASH_REMATCH[1]}" -lt "${BASH_REMATCH[2]}" ] && [ "${BASH_REMATCH[2]}" -le 65535 ]
}

# Also emitted into the boot helper. It must not depend on the operation lock:
# systemd/OpenRC invokes it while the parent OneBox transaction holds that lock.
hopping_rules() (
    local mode="${1:-apply}" tables owned=0 rules rows tag start end port address interval state
    [ "$EUID" = 0 ] || return 1
    case "$mode" in apply|clear|check) ;; *) return 2 ;; esac
    command -v nft >/dev/null 2>&1 && command -v jq >/dev/null 2>&1 || return 1
    mkdir -p /run/lock || return 1
    exec 9>/run/lock/onebox-hopping.lock || return 1
    flock -w 15 -x 9 || return 1
    tables=$(nft -j list tables) || return 1
    if jq -e 'any(.nftables[]; .table.family? == "inet" and .table.name? == "onebox_hopping")' <<< "$tables" >/dev/null; then
        tables=$(nft -j list table inet onebox_hopping) || return 1
        jq -e 'any(.nftables[]; .chain.name? == "onebox_owned_v1")' <<< "$tables" >/dev/null || {
            printf '[错误] 同名 nftables 表不属于 OneBox，拒绝覆盖。\n' >&2; return 1;
        }
        owned=1
    fi
    if [ "$mode" = clear ]; then
        [ "$owned" = 0 ] || nft delete table inet onebox_hopping || return 1
        return 0
    fi
    if [ "$mode" = check ]; then state="$2"
    else hopping_load || return 1; state="$HOPPING_STATE"; fi
    rows=''
    if [ "$state" != '{}' ]; then
        # Validate the complete desired state before changing any live rules.
        rows=$(jq -er --argjson hops "$state" '
          def udp: .type as $t | if $t == "hysteria2" or $t == "tuic" then true
            elif .network == "tcp" then false
            elif (["vless","anytls","trojan","vmess"] | index($t)) != null then false else true end;
          .inbounds as $ins |
          [$hops | to_entries[] | .key as $tag | .value as $h |
            [$ins[] | select(.tag == $tag)] as $nodes |
            if ($nodes | length) != 1 then error("hopping node missing or duplicated") else $nodes[0] end |
            . as $node |
            if .type != "hysteria2" or (["::","0.0.0.0"] | index($node.listen // "::")) == null
              then error("unsupported hopping listener") else . end |
            {tag:$tag,start:$h.start,end:$h.end,interval:$h.interval,port:.listen_port,address:(.listen // "::")}] as $rules |
          if any($rules[]; . as $a | any($rules[]; .tag != $a.tag and .start <= $a.end and .end >= $a.start))
            then error("overlapping hopping ranges")
          elif any($rules[]; . as $r | any($ins[]; udp and .listen_port >= $r.start and .listen_port <= $r.end))
            then error("hopping range overlaps a UDP listener")
          else $rules[] | [.tag,.start,.end,.port,.address,.interval] | @tsv end
        ' "$CONFIG_FILE") || return 1
    fi
    rules=$(mktemp /run/onebox-hopping.XXXXXX) || return 1
    trap 'rm -f "$rules"' EXIT
    if [ "$owned" = 1 ]; then printf 'delete table inet onebox_hopping\n' > "$rules" || return 1; fi
    if [ -n "$rows" ]; then
        printf '%s\n' 'table inet onebox_hopping {' '  chain onebox_owned_v1 {}' \
            '  chain prerouting {' '    type nat hook prerouting priority dstnat; policy accept;' >> "$rules" || return 1
        while IFS=$'\t' read -r tag start end port address interval; do
            # Never redirect traffic being routed through this host. NAT then
            # reaches INPUT on the original listener, using its existing permit.
            if [ "$address" = 0.0.0.0 ]; then printf '    meta nfproto ipv4 ' >> "$rules" || return 1
            else printf '    ' >> "$rules" || return 1; fi
            printf 'fib daddr type local udp dport %s-%s counter redirect to :%s\n' "$start" "$end" "$port" >> "$rules" || return 1
        done <<< "$rows"
        printf '  }\n}\n' >> "$rules" || return 1
    fi
    [ -s "$rules" ] || return 0
    nft --check --file "$rules" || return 1
    [ "$mode" = check ] || nft --file "$rules"
)

hopping_setup() {
    local tmp unit=/etc/systemd/system/onebox.service.d/30-onebox-hopping.conf
    ensure_deps nft jq flock || return 1
    if { [ -e "$HOPPING_HELPER" ] || [ -L "$HOPPING_HELPER" ]; } &&
       { [ -L "$HOPPING_HELPER" ] || ! grep -q '^# Managed by OneBox port hopping v1$' "$HOPPING_HELPER"; }; then
        printf '[错误] 端口跳跃辅助程序路径已被其他文件占用。\n' >&2; return 1
    fi
    mkdir -p /usr/local/lib/onebox || return 1
    tmp=$(mktemp /usr/local/lib/onebox/.hopping.XXXXXX) || return 1
    SB_OWNED_TEMP_FILES+=("$tmp")
    {
        printf '#!/usr/bin/env bash\n# Managed by OneBox port hopping v1\numask 077\n'
        printf 'CONFIG_DIR=%q\nCONFIG_FILE=%q\nHOPPING_FILE=%q\n' "$CONFIG_DIR" "$CONFIG_FILE" "$HOPPING_FILE"
        declare -f hopping_load hopping_rules
        printf 'hopping_rules "$@"\n'
    } > "$tmp" || return 1
    chmod 755 "$tmp" && mv -f "$tmp" "$HOPPING_HELPER" || return 1
    if [ "$SERVICE_MANAGER" = openrc ]; then
        # Existing custom hooks need explicit integration; do not overwrite them.
        [ -f /etc/init.d/onebox ] || return 0
        if grep -q '^# Managed by OneBox port hopping v1$' /etc/init.d/onebox; then return 0; fi
        if ! grep -q '^command="/usr/local/lib/onebox/sing-box"$' /etc/init.d/onebox ||
           ! grep -q '^depend() { need net; }$' /etc/init.d/onebox ||
           grep -qE '^[[:space:]]*(start_pre|stop_post)[[:space:]]*\(' /etc/init.d/onebox; then
            printf '[错误] OpenRC 启动脚本含自定义设置，无法自动加入端口跳跃钩子。\n' >&2; return 1
        fi
        tmp=$(mktemp /etc/init.d/.onebox-hopping.XXXXXX) || return 1
        SB_OWNED_TEMP_FILES+=("$tmp")
        sed 's/^depend() { need net; }$/depend() { need net; after nftables iptables ip6tables firewalld ufw; }/' /etc/init.d/onebox > "$tmp" || return 1
        cat >> "$tmp" <<'EOF'

# Managed by OneBox port hopping v1
start_pre() { /usr/local/lib/onebox/port-hopping apply; }
stop_post() { /usr/local/lib/onebox/port-hopping clear; }
EOF
        chmod 755 "$tmp" && mv -f "$tmp" /etc/init.d/onebox || return 1
    else
        if { [ -e "$unit" ] || [ -L "$unit" ]; } &&
           { [ -L "$unit" ] || ! grep -q '^# Managed by OneBox port hopping v1$' "$unit"; }; then
            printf '[错误] 端口跳跃服务钩子路径已被其他文件占用。\n' >&2; return 1
        fi
        mkdir -p "${unit%/*}" || return 1
        tmp=$(mktemp "${unit}.XXXXXX") || return 1
        SB_OWNED_TEMP_FILES+=("$tmp")
        cat > "$tmp" <<'EOF'
# Managed by OneBox port hopping v1
[Unit]
After=nftables.service firewalld.service ufw.service
[Service]
ExecStartPre=/usr/local/lib/onebox/port-hopping apply
ExecStopPost=/usr/local/lib/onebox/port-hopping clear
EOF
        chmod 644 "$tmp" && mv -f "$tmp" "$unit" && systemctl daemon-reload || return 1
    fi
}

hopping_check_available() {
    local tag="$1" range="$2" start="${2%-*}" end="${2#*-}" sockets endpoint p _state _recv _send _rest
    valid_hopping_range "$range" || { printf '[错误] 跳跃范围须为 START-END（1–65535，起点小于终点）。\n' >&2; return 1; }
    if tsubasa_state_present; then
        local ts_tag ts_start ts_end
        if tsubasa_load_state; then
            IFS=$'\t' read -r ts_tag ts_start ts_end < <(jq -r '.node | [.tag,.port,.end_port] | @tsv' <<< "$TSUBASA_STATE")
            if [ -n "$ts_tag" ] && [ "$start" -le "$ts_end" ] && [ "$end" -ge "$ts_start" ]; then
                printf '[错误] 跳跃范围与 Tsubasa 节点 %s 的 UDP 端口 %s-%s 重叠。\n' "$ts_tag" "$ts_start" "$ts_end" >&2
                return 1
            fi
        fi
    fi
    hopping_load || return 1
    if jq -e --arg tag "$tag" --argjson a "$start" --argjson b "$end" \
        'any(to_entries[]; .key != $tag and .value.start <= $b and .value.end >= $a)' <<< "$HOPPING_STATE" >/dev/null; then
        printf '[错误] 跳跃范围与另一个节点重叠。\n' >&2; return 1
    fi
    sockets=$(ss -H -lun) || return 1
    while read -r _state _recv _send endpoint _rest; do
        p="${endpoint##*:}"
        if [[ "$p" =~ ^[0-9]+$ ]] && [ "$p" -ge "$start" ] && [ "$p" -le "$end" ]; then
            printf '[错误] 跳跃范围包含已占用的 UDP 端口 %s。\n' "$p" >&2; return 1
        fi
    done <<< "$sockets"
}

hopping_set() {
    local tag="$1" range="$2" interval="${3:-30}" file
    hopping_load || return 1
    if [ "$range" = off ]; then
        jq -e --arg tag "$tag" 'has($tag)' <<< "$HOPPING_STATE" >/dev/null || return 0
        HOPPING_STATE=$(jq -c --arg tag "$tag" 'del(.[$tag])' <<< "$HOPPING_STATE") || return 1
    else
        jq -e --arg tag "$tag" '.inbounds[] | select(.tag == $tag and .type == "hysteria2")' "$CONFIG_FILE" >/dev/null || {
            printf '[错误] 端口跳跃仅支持 Hysteria2 节点。\n' >&2; return 1;
        }
        for file in "$KNS_INSTANCES_DIR"/*.json; do
            [ -f "$file" ] || continue
            if jq -e --arg tag "$tag" '.tag == $tag' "$file" >/dev/null; then
                printf '[错误] KNS 尚不支持端口跳跃；请使用独立 OneBox 节点。\n' >&2; return 1
            fi
        done
        hopping_check_available "$tag" "$range" || return 1
        HOPPING_STATE=$(jq -c --arg tag "$tag" --argjson a "${range%-*}" --argjson b "${range#*-}" --argjson i "$interval" \
            '.[$tag]={start:$a,end:$b,interval:$i}' <<< "$HOPPING_STATE") || return 1
        ensure_deps nft jq flock || return 1
        # Check kernel capability and the exact desired batch before installing
        # any permanent service hooks or interrupting the original listener.
        hopping_rules check "$HOPPING_STATE" || return 1
        hopping_setup || return 1
    fi
    hopping_write
}

hopping_configure() {
    local tag="$1" range="$2" interval="${3:-30}"
    jq -e --arg tag "$tag" '.inbounds[] | select(.tag == $tag and .type == "hysteria2")' "$CONFIG_FILE" >/dev/null || {
        printf '[错误] 找不到指定的 Hysteria2 节点。\n' >&2; return 1;
    }
    backup_config || return 1
    if ! hopping_set "$tag" "$range" "$interval" || ! restart_service; then
        restore_config_and_service || return 1
        printf '[错误] 端口跳跃设置失败，已恢复原配置。\n' >&2; return 1
    fi
    commit_config || return 1
    printf '[完成] 端口跳跃设置已保存。云安全组需放行所选 UDP 范围；客户端间隔为 %s 秒。\n' "$interval"
}

record_fw_port() {
    local port="$1" proto="$2" tmp_fw
    tmp_fw=$(mktemp "${FW_PORTS_FILE}.tmp.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$tmp_fw")
    if ! ( if [ -f "$FW_PORTS_FILE" ]; then cat "$FW_PORTS_FILE" || return 1; fi; printf '%s/%s\n' "$port" "$proto" ) > "$tmp_fw"; then
        rm -f "$tmp_fw"; return 1
    fi
    if sort -u -o "$tmp_fw" "$tmp_fw" && chmod 600 "$tmp_fw" && mv -f "$tmp_fw" "$FW_PORTS_FILE"; then return 0; fi
    rm -f "$tmp_fw"
    return 1
}

iptables_rule_state() {
    local tool="$1" port="$2" proto="$3" rc=0 rules listed=0
    "$tool" -C INPUT -p "$proto" --dport "$port" -m comment --comment onebox -j ACCEPT >/dev/null 2>&1 || rc=$?
    case "$rc" in 0) return 0 ;; 1) ;; *) return 2 ;; esac
    # Exit 1 can also mean an operational error. Confirm absence using a readable
    # chain; a matching listed rule makes the failed check inconclusive.
    rules=$("$tool" -S INPUT 2>/dev/null) || return 2
    printf '%s\n' "$rules" | awk -v port="$port" -v proto="$proto" '
      { p=""; d=""; c=""
        for (i=1; i<NF; i++) {
          if ($i=="-p" || $i=="--protocol") p=$(i+1)
          if ($i=="--dport" || $i=="--destination-port") d=$(i+1)
          if ($i=="--comment") { c=$(i+1); gsub(/[\047\042]/,"",c) }
        }
        if ((p==proto || (proto=="tcp" && p=="6") || (proto=="udp" && p=="17")) && d==port && c=="onebox") found=1
      }
      END { exit !found }' || listed=$?
    [ "$listed" = 1 ] || return 2
    return 1
}

open_fw_port() {
    local port=$1
    local proto=$2
    if [ "$proto" == "both" ]; then
        open_fw_port "$port" "tcp" || return 1
        open_fw_port "$port" "udp" || return 1
        return 0
    fi
    local success=0 fw_recorded=0 ufw_active=0 ufw_status=""
    local fw_found=0

    if command -v ufw >/dev/null 2>&1; then
        ufw_status=$(LC_ALL=C ufw status 2>/dev/null) || {
            printf '[错误] 无法读取 ufw 状态，取消修改防火墙。\n' >&2; return 1;
        }
        if printf '%s\n' "$ufw_status" | grep -q '^Status: active$'; then ufw_active=1; fi
    fi
    if [ "$ufw_active" = 1 ]; then
        fw_found=1
        if printf '%s\n' "$ufw_status" | awk -v p="$port/$proto" '$1 == p && ($2 == "ALLOW" || ($2 == "(v6)" && $3 == "ALLOW")) {found=1} END {exit !found}'; then return 0; fi
        record_fw_port "$port" "$proto" || return 1
        fw_recorded=1
        if ufw allow "${port}"/"${proto}" comment 'onebox' >/dev/null 2>&1; then
            success=1
        fi
    elif command -v firewall-cmd >/dev/null 2>&1 && firewall-cmd --state >/dev/null 2>&1; then
        fw_found=1
        local permanent_rc=0 runtime_rc=0
        firewall-cmd --query-port="$port/$proto" --permanent >/dev/null 2>&1 || permanent_rc=$?
        firewall-cmd --query-port="$port/$proto" >/dev/null 2>&1 || runtime_rc=$?
        [ "$permanent_rc" -le 1 ] && [ "$runtime_rc" -le 1 ] || return 1
        if [ "$permanent_rc" = 0 ]; then
            # Keep pre-existing administrator rules; activate the saved rule
            # directly without reloading unrelated firewalld runtime changes.
            if [ "$runtime_rc" != 0 ]; then
                firewall-cmd --add-port="$port/$proto" >/dev/null 2>&1 || return 1
                firewall-cmd --query-port="$port/$proto" >/dev/null 2>&1 || return 1
            fi
            return 0
        elif [ "$runtime_rc" = 0 ]; then
            printf '[提示] 复用现有 firewalld 临时规则 %s/%s；重载或重启后可能失效，请自行持久化。\n' "$port" "$proto" >&2
            return 0
        fi
        # Record ownership before changing either scope so partial failures
        # remain recoverable by uninstall. Both scopes were absent above.
        record_fw_port "$port" "$proto" || return 1
        fw_recorded=1
        if firewall-cmd --add-port="$port/$proto" --permanent >/dev/null 2>&1 &&
           firewall-cmd --add-port="$port/$proto" >/dev/null 2>&1 &&
           firewall-cmd --query-port="$port/$proto" --permanent >/dev/null 2>&1 &&
           firewall-cmd --query-port="$port/$proto" >/dev/null 2>&1; then success=1; fi
    elif command -v iptables >/dev/null 2>&1; then
        fw_found=1
        record_fw_port "$port" "$proto" || return 1
        fw_recorded=1
        success=1
        local tool query_rc
        for tool in iptables ip6tables; do
            command -v "$tool" >/dev/null 2>&1 || continue
            query_rc=0
            iptables_rule_state "$tool" "$port" "$proto" || query_rc=$?
            case "$query_rc" in
                0) ;;
                1) "$tool" -I INPUT -p "$proto" --dport "$port" -m comment --comment onebox -j ACCEPT >/dev/null 2>&1 || success=0 ;;
                *) printf '[错误] 无法确认 %s 规则状态；保留端口记录。\n' "$tool" >&2; return 1 ;;
            esac
            [ "$success" = 1 ] || break
        done
        if command -v netfilter-persistent >/dev/null 2>&1; then
            netfilter-persistent save >/dev/null 2>&1 || echo '[提示] 防火墙规则已添加，但持久化失败；规则记录将保留。' >&2
        else
            echo '[提示] iptables 规则仅在当前运行期生效；请配置本机防火墙持久化。' >&2
        fi
    fi

    if [ "$fw_found" -eq 1 ] && [ "$success" -eq 1 ]; then
        [ "$fw_recorded" = 1 ] || record_fw_port "$port" "$proto" || return 1
        echo -e "${GREEN}[完成] 放行端口 ${port}/${proto} 成功${PLAIN}" >&2
    elif [ "$fw_found" -eq 0 ]; then
        echo -e "${YELLOW}[提示] 未检测到系统内置防火墙工具，请确保云服务商后台和本机系统放行了 ${port} 端口！${PLAIN}" >&2
    else
        printf '放行端口 %s/%s 失败。\n' "$port" "$proto" >&2
        return 1
    fi
    return 0
}

close_fw_port() {
    local port=$1
    local proto=$2
    if [ "$proto" == "both" ]; then
        local failed=0
        close_fw_port "$port" "tcp" || failed=1
        close_fw_port "$port" "udp" || failed=1
        return "$failed"
    fi

    # A rule belonging to another node or administrator must not be removed.
    if [ "${UNINSTALLING:-0}" != 1 ]; then check_port_in_config "$port" "$proto" && return 0; fi
    [ -f "$FW_PORTS_FILE" ] && grep -Fxq "$port/$proto" "$FW_PORTS_FILE" || return 0
    local ufw_active=0 ufw_status=""
    if command -v ufw >/dev/null 2>&1; then
        ufw_status=$(LC_ALL=C ufw status 2>/dev/null) || {
            printf '[错误] 无法读取 ufw 状态；保留端口记录。\n' >&2; return 1;
        }
        if printf '%s\n' "$ufw_status" | grep -q '^Status: active$'; then ufw_active=1; fi
    fi
    if [ "$ufw_active" = 1 ]; then
        if printf '%s\n' "$ufw_status" | awk -v p="$port/$proto" '$1 == p && ($2 == "ALLOW" || ($2 == "(v6)" && $3 == "ALLOW")) && /# onebox([[:space:]]|$)/ {found=1} END {exit !found}'; then
            ufw delete allow "${port}"/"${proto}" >/dev/null 2>&1 || return 1
            ufw_status=$(LC_ALL=C ufw status 2>/dev/null) || return 1
            printf '%s\n' "$ufw_status" | grep -q '^Status: active$' || return 1
            if printf '%s\n' "$ufw_status" | awk -v p="$port/$proto" '$1 == p && ($2 == "ALLOW" || ($2 == "(v6)" && $3 == "ALLOW")) && /# onebox([[:space:]]|$)/ {found=1} END {exit !found}'; then return 1; fi
        else
            printf '[提示] 未确认 ufw 规则归属，保留 %s/%s。\n' "$port" "$proto" >&2
        fi
    elif command -v firewall-cmd >/dev/null 2>&1 && firewall-cmd --state >/dev/null 2>&1; then
        local scope query_rc
        for scope in permanent runtime; do
            local -a scope_args=()
            [ "$scope" != permanent ] || scope_args+=(--permanent)
            query_rc=0
            firewall-cmd --query-port="$port/$proto" "${scope_args[@]}" >/dev/null 2>&1 || query_rc=$?
            case "$query_rc" in
                0) firewall-cmd --remove-port="$port/$proto" "${scope_args[@]}" >/dev/null 2>&1 || return 1 ;;
                1) ;;
                *) return 1 ;;
            esac
            query_rc=0
            firewall-cmd --query-port="$port/$proto" "${scope_args[@]}" >/dev/null 2>&1 || query_rc=$?
            [ "$query_rc" = 1 ] || return 1
        done
    elif command -v iptables >/dev/null 2>&1; then
        local tool query_rc
        for tool in iptables ip6tables; do
            command -v "$tool" >/dev/null 2>&1 || continue
            while :; do
                query_rc=0
                iptables_rule_state "$tool" "$port" "$proto" || query_rc=$?
                case "$query_rc" in
                    0) "$tool" -D INPUT -p "$proto" --dport "$port" -m comment --comment onebox -j ACCEPT >/dev/null 2>&1 || return 1 ;;
                    1) break ;;
                    *) printf '[错误] 无法确认 %s 规则已清理；保留端口记录。\n' "$tool" >&2; return 1 ;;
                esac
            done
        done
        if command -v netfilter-persistent >/dev/null 2>&1; then
            netfilter-persistent save >/dev/null 2>&1 || return 1

        fi
    else
        echo '无法确认防火墙规则已删除，保留追踪记录。' >&2
        return 1
    fi
    return 0
}

remove_all_fw_rules() {
    local port proto failed=0
    local UNINSTALLING=1
    [ -f "$FW_PORTS_FILE" ] || return 0
    while IFS="/" read -r port proto; do
        [ -n "$port" ] && [ -n "$proto" ] || continue
        if ! close_fw_port "$port" "$proto"; then failed=1; fi
    done < "$FW_PORTS_FILE"
    if [ "$failed" != 0 ]; then
        echo '部分防火墙规则未清理，记录已保留；请处理后重试。' >&2
        return 1
    fi
    rm -f "$FW_PORTS_FILE"
}

migrate_certs() {
    load_secrets || return 1
    [ -f "$CERT_DIR/fullchain.cer" ] || return 0
    (
        umask 077
        local kind=self d changed=0 complete=0 f
        [ "${CERT_TYPE:-}" != real ] || kind=real
        [ -f "$CERT_DIR/private.key" ] || { printf '%s\n' '旧证书私钥缺失，取消迁移。' >&2; exit 1; }
        for f in "$CERT_DIR/$kind.cer" "$CERT_DIR/$kind.key"; do
            [ ! -e "$f" ] && [ ! -L "$f" ] || { printf '%s\n' '证书迁移目标已存在，保留全部原文件。' >&2; exit 1; }
        done
        d=$(mktemp -d "$CONFIG_DIR/.cert-migrate.XXXXXX") || exit 1
        migration_finish() {
            local rc=$? failed=0 tmp
            trap - EXIT
            trap '' HUP INT TERM
            if [ "$changed" = 1 ] && [ "$complete" = 0 ]; then
                tmp=$(mktemp "${CONFIG_FILE}.restore.XXXXXX") || failed=1
                if [ "$failed" = 0 ]; then
                    if ! cp -p "$d/config" "$tmp" || ! mv -f "$tmp" "$CONFIG_FILE"; then rm -f "$tmp"; failed=1; fi
                fi
                if [ -f "$d/secrets.absent" ]; then
                    rm -f "$SECRETS_FILE" || failed=1
                elif [ -f "$d/secrets" ]; then
                    tmp=$(mktemp "${SECRETS_FILE}.restore.XXXXXX") || failed=1
                    if [ "$failed" = 0 ]; then
                        if ! cp -p "$d/secrets" "$tmp" || ! mv -f "$tmp" "$SECRETS_FILE"; then rm -f "$tmp"; failed=1; fi
                    fi
                fi
                cp -p "$d/cert" "$CERT_DIR/fullchain.cer" || failed=1
                cp -p "$d/key" "$CERT_DIR/private.key" || failed=1
                if [ "$failed" = 0 ]; then
                    rm -f "$CERT_DIR/$kind.cer" "$CERT_DIR/$kind.key" || failed=1
                fi
            fi
            if [ "$failed" != 0 ]; then printf '证书迁移恢复失败，备份保留: %s\n' "$d" >&2; exit 1; fi
            rm -rf "$d"
            exit "$rc"
        }
        trap migration_finish EXIT
        trap 'exit 129' HUP
        trap 'exit 130' INT
        trap 'exit 143' TERM
        cp -p "$CONFIG_FILE" "$d/config" || exit 1
        if [ -e "$SECRETS_FILE" ]; then
            cp -p "$SECRETS_FILE" "$d/secrets" || exit 1
        else
            touch "$d/secrets.absent" || exit 1
        fi
        cp -p "$CERT_DIR/fullchain.cer" "$d/cert" &&
        cp -p "$CERT_DIR/private.key" "$d/key" || exit 1
        changed=1
        cp -p "$d/cert" "$CERT_DIR/$kind.cer" &&
        cp -p "$d/key" "$CERT_DIR/$kind.key" || exit 1
        apply_jq_config '
          (.inbounds[] | select(.tls.certificate_path? == $oldcert) | .tls.certificate_path) = $newcert |
          (.inbounds[] | select(.tls.key_path? == $oldkey) | .tls.key_path) = $newkey' \
          --arg oldcert "$CERT_DIR/fullchain.cer" --arg oldkey "$CERT_DIR/private.key" \
          --arg newcert "$CERT_DIR/$kind.cer" --arg newkey "$CERT_DIR/$kind.key" || exit 1
        check_kernel_config "$CONFIG_FILE" || exit 1
        if [ "$kind" = real ]; then save_secret REAL_DOMAIN "${DOMAIN:-}" || exit 1
        else save_secret SELF_DOMAIN "${DOMAIN:-}" || exit 1; fi
        remove_secret CERT_TYPE && remove_secret DOMAIN || exit 1
        rm -f "$CERT_DIR/fullchain.cer" "$CERT_DIR/private.key" || exit 1
        complete=1
    )
}

kernel_ok() {
    [ -x /usr/local/lib/onebox/sing-box ] || return 1
    local ver
    ver=$( ( /usr/local/lib/onebox/sing-box version ) 2>/dev/null ) || return 1
    echo "$ver" | grep -qE '[0-9]+\.[0-9]+\.[0-9]+' || return 1
    return 0
}

require_kernel_binary() {
    local bin="${1:-/usr/local/lib/onebox/sing-box}"
    if [ ! -f "$bin" ]; then
        printf '[错误] sing-box 内核文件不存在：%s。请重新安装或执行 onebox update。\n' "$bin" >&2
        return 1
    fi
    if [ ! -x "$bin" ]; then
        printf '[错误] sing-box 内核文件不可执行：%s。请检查权限或重新安装。\n' "$bin" >&2
        return 1
    fi
}

check_kernel_config() {
    local config="$1" bin="${2:-/usr/local/lib/onebox/sing-box}"
    require_kernel_binary "$bin" || return 1
    "$bin" check -c "$config"
}

install_kernel_binary() {
    local source="$1" target=/usr/local/lib/onebox/sing-box
    mv -f "$source" "$target" || return 1
    require_kernel_binary "$target" || return 1
    # Validate the installed path before the transaction can report success.
    "$target" version
}

fetch_url() {
    local url="$1" out="$2"
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL --retry 2 --retry-max-time 600 --connect-timeout 15 \
            --max-time 300 -o "$out" "$url" && return 0
    fi
    : > "$out" || return 1
    if command -v wget >/dev/null 2>&1; then
        wget_fetch_once "$url" "$out" 30 300 && return 0
    fi
    return 1
}

clear_hopping_if_present() {
    [ -x "$HOPPING_HELPER" ] || return 0
    [ ! -L "$HOPPING_HELPER" ] && grep -q '^# Managed by OneBox port hopping v1$' "$HOPPING_HELPER" || return 1
    "$HOPPING_HELPER" clear
}

stop_sing_box_if_present() {
    local state rc
    if [ "$SERVICE_MANAGER" = openrc ]; then
        if [ ! -e /etc/init.d/onebox ] && [ ! -L /etc/init.d/onebox ]; then clear_hopping_if_present; return $?; fi
        rc-service onebox status >/dev/null 2>&1
        rc=$?
        if [ "$rc" = 3 ]; then clear_hopping_if_present; return $?; fi
        if [ "$rc" != 0 ]; then
            printf '无法确认 sing-box 状态，退出码：%s\n' "$rc" >&2
            return 1
        fi
        rc-service onebox stop || return 1
        rc-service onebox status >/dev/null 2>&1
        rc=$?
        [ "$rc" = 3 ] || { printf 'sing-box 未确认停止。\n' >&2; return 1; }
    else
        state=$(systemctl show onebox -p LoadState --value) || return 1
        case "$state" in
            not-found) clear_hopping_if_present; return $? ;;
            loaded|masked) ;;
            *) printf '无法确认 sing-box 服务：%s\n' "$state" >&2; return 1 ;;
        esac
        systemctl stop onebox || return 1
        state=$(systemctl show onebox -p ActiveState --value) || return 1
        case "$state" in inactive|failed) ;; *) printf 'sing-box 未停止：%s\n' "$state" >&2; return 1 ;; esac
    fi
    clear_hopping_if_present
}

download_kernel_archive() {
    local ver="$1" d="$2" suffix="" loader digest actual name
    for loader in /lib/ld-musl-*.so.1; do [ ! -e "$loader" ] || suffix=-musl; done
    KERNEL_ASSET_STEM="sing-box-${ver}-linux-${SB_ARCH}${suffix}"
    if ! fetch_url "https://github.com/SagerNet/sing-box/releases/download/v${ver}/${KERNEL_ASSET_STEM}.tar.gz" "$d/archive"; then
        [ -n "$suffix" ] || return 1
        printf '[提示] 此版本/架构未取得 musl 包，尝试通用包。\n' >&2
        KERNEL_ASSET_STEM="sing-box-${ver}-linux-${SB_ARCH}"
        fetch_url "https://github.com/SagerNet/sing-box/releases/download/v${ver}/${KERNEL_ASSET_STEM}.tar.gz" "$d/archive" || return 1
    fi
    name="${KERNEL_ASSET_STEM}.tar.gz"
    if http_get "https://api.github.com/repos/SagerNet/sing-box/releases/tags/v${ver}" > "$d/release.json"; then
        digest=$(jq -r --arg name "$name" '.assets[]? | select(.name == $name) | .digest // empty' "$d/release.json") || return 1
        if [[ "$digest" =~ ^sha256:([0-9a-f]{64})$ ]]; then
            digest="${BASH_REMATCH[1]}"
            actual=$(sha256sum "$d/archive") || return 1
            [ "${actual%% *}" = "$digest" ] || { echo '[错误] 下载包 SHA-256 校验失败。' >&2; return 1; }
        else
            if [ "${KNS_REQUIRE_KERNEL_DIGEST:-0}" = 1 ]; then
                echo '[错误] 此发行包未提供可验证的 GitHub SHA-256 摘要。' >&2
                return 1
            fi
            echo '[提示] 此发行包未提供 GitHub SHA-256 摘要，已通过 HTTPS 下载。' >&2
        fi
    else
        if [ "${KNS_REQUIRE_KERNEL_DIGEST:-0}" = 1 ]; then
            echo '[错误] 无法读取发行摘要，拒绝执行 KNS 内核升级。' >&2
            return 1
        fi
        echo '[提示] 无法读取发行摘要（网络/API 限额）；已通过 HTTPS 下载。' >&2
    fi
}

install_kernel() {
    local ver="$1" mode="${2:-restart}"
    [[ "$ver" =~ ^[0-9]+\.[0-9]+\.[0-9]+([.-][A-Za-z0-9.-]+)?$ ]] || return 1
    (
        umask 077
        local d newbin config_backup='' config_staged='' active=0 touched=0 done_ok=0 new_is_112=0 kernel_tx_owner="$BASHPID" service_before
        mkdir -p /usr/local/lib/onebox || exit 1
        d=$(mktemp -d /usr/local/lib/onebox/.kernel-tx.XXXXXX) || exit 1
        kernel_tx_finish() {
            local rc=$? failed=0
            # An inherited EXIT trap must never roll back another shell's transaction.
            [ "$BASHPID" = "$kernel_tx_owner" ] || return 0
            trap - EXIT
            trap '' HUP INT TERM
            if [ "$touched" = 1 ] && [ "$done_ok" = 0 ]; then
                stop_sing_box_if_present || failed=1
                if [ -n "$config_backup" ] && [ -f "$config_backup" ]; then
                    mv -f "$config_backup" "$CONFIG_FILE" || failed=1
                fi
                if [ -f "$d/old" ]; then
                    mv -f "$d/old" /usr/local/lib/onebox/sing-box || failed=1
                else
                    rm -f /usr/local/lib/onebox/sing-box || failed=1
                fi
                if [ "$failed" = 0 ] && [ "$active" = 1 ]; then
                    if [ "$SERVICE_MANAGER" = openrc ]; then
                        rc-service onebox start || failed=1
                        rc-service onebox status >/dev/null 2>&1 || failed=1
                    else
                        systemctl start onebox || failed=1
                        systemctl is-active --quiet onebox || failed=1
                    fi
                fi
            fi
            if [ "$failed" = 1 ]; then
                printf '内核或服务恢复失败，恢复记录保留: %s；配置备份: %s\n' "$d" "${config_backup:-无}" >&2
                exit 1
            fi
            [ -z "$config_backup" ] || rm -f -- "$config_backup"
            [ -z "$config_staged" ] || rm -f -- "$config_staged"
            rm -rf "$d"
            exit "$rc"
        }
        trap kernel_tx_finish EXIT
        trap 'exit 129' HUP
        trap 'exit 130' INT
        trap 'exit 143' TERM
        service_before=$(managed_service_state onebox 2>/dev/null) || service_before=unknown
        [ "$service_before" = active ] && active=1
        if [ -e /usr/local/lib/onebox/sing-box ]; then cp -p /usr/local/lib/onebox/sing-box "$d/old" || exit 1; fi
        if [ -f "$CONFIG_FILE" ]; then
            config_backup=$(mktemp "$CONFIG_DIR/.kernel-backup.XXXXXX") || exit 1
            cp -p "$CONFIG_FILE" "$config_backup" || exit 1
        fi
        run_step "[1/4] 下载 sing-box v${ver} (${SB_ARCH})" download_kernel_archive "$ver" "$d" || exit 1
        mkdir "$d/extract" || exit 1
        run_step "[2/4] 解压内核" tar -xzf "$d/archive" -C "$d/extract" "$KERNEL_ASSET_STEM/sing-box" || exit 1
        newbin="$d/extract/$KERNEL_ASSET_STEM/sing-box"
        [ -f "$newbin" ] && [ ! -L "$newbin" ] && chown 0:0 "$newbin" && chmod 755 "$newbin" || exit 1
        if ! run_step "[3/4] 验证内核运行" "$newbin" version; then
            if [ "$PACKAGE_MANAGER" = apk ] && [[ "$KERNEL_ASSET_STEM" != *-musl ]]; then
                install_packages gcompat || exit 1
                run_step '验证兼容层及内核' "$newbin" version || exit 1
            else exit 1; fi
        fi
        sb_bin_ge_112 "$newbin" && new_is_112=1
        if [ -f "$CONFIG_FILE" ]; then
            config_staged=$(mktemp "$CONFIG_DIR/.kernel-config.XXXXXX") || exit 1
            cp -p "$CONFIG_FILE" "$config_staged" || exit 1
            upgrade_config_schema "$config_staged" "$new_is_112" || exit 1
            run_step "检查现有配置兼容性" check_kernel_config "$config_staged" "$newbin" || exit 1
        fi
        touched=1
        if [ "$active" = 1 ]; then
            if [ "$SERVICE_MANAGER" = openrc ]; then run_step "停止旧内核" rc-service onebox stop || exit 1; else run_step "停止旧内核" systemctl stop onebox || exit 1; fi
        fi
        run_step "[4/4] 安装内核" install_kernel_binary "$newbin" || exit 1
        if [ -n "$config_staged" ]; then
            mv -f "$config_staged" "$CONFIG_FILE" || exit 1
        fi
        if [ "$mode" = restart ] || { [ "$mode" = preserve ] && [ "$active" = 1 ]; }; then
            run_step "启动并检查服务" restart_service || exit 1
        fi
        local installed_version actual_service expected_service
        installed_version=$(kns_current_kernel_version) || { printf '[错误] 无法读取刚安装的 sing-box 版本。\n' >&2; exit 1; }
        [ "$installed_version" = "$ver" ] || { printf '[错误] 安装后的 sing-box 版本与目标不一致。\n' >&2; exit 1; }
        actual_service=$(managed_service_state onebox 2>/dev/null) || actual_service=unknown
        case "$actual_service" in active|inactive|not-installed) ;; stopped) actual_service=inactive ;; *) actual_service=unknown ;; esac
        if [ "$mode" = restart ]; then expected_service=active
        else
            case "$service_before" in active) expected_service=active ;; inactive|stopped) expected_service=inactive ;; not-installed) expected_service=not-installed ;; *) expected_service=unknown ;; esac
        fi
        [ "$actual_service" = "$expected_service" ] || { printf '[错误] 内核安装后的服务状态未保持预期（期望 %s，当前 %s）。\n' "$expected_service" "$actual_service" >&2; exit 1; }
        done_ok=1
        printf '==> 内核 v%s 安装完毕！\n' "$ver"
    )
}

install_packages() {
    case "$PACKAGE_MANAGER" in
        apk) run_step '安装依赖（apk）' apk add --no-cache "$@" ;;
        apt-get)
            if [ "${APT_INDEX_READY:-0}" != 1 ]; then
                run_step '更新软件包索引' apt-get update || return 1
                APT_INDEX_READY=1
            fi
            run_step '安装依赖（apt）' env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a apt-get install -y --no-install-recommends "$@" ;;
        dnf|yum) run_step "安装依赖（$PACKAGE_MANAGER）" "$PACKAGE_MANAGER" install -y "$@" ;;
        zypper) run_step '安装依赖（zypper）' zypper --non-interactive install "$@" ;;
        pacman) run_step '安装依赖（pacman）' pacman -Syu --noconfirm --needed "$@" ;;
        *) printf '[错误] 不支持的包管理器。\n' >&2; return 3 ;;
    esac
}

ensure_deps() {
    local c pkg
    local -a pkgs=() missing=()
    for c in "$@"; do
        command -v "$c" >/dev/null 2>&1 && continue
        missing+=("$c")
        pkg="$c"
        case "$c" in
            ss) case "$PACKAGE_MANAGER" in dnf|yum|zypper) pkg=iproute2; [ "$PACKAGE_MANAGER" = zypper ] || pkg=iproute ;; *) pkg=iproute2 ;; esac ;;
            ip) case "$PACKAGE_MANAGER" in dnf|yum|zypper) pkg=iproute2; [ "$PACKAGE_MANAGER" = zypper ] || pkg=iproute ;; *) pkg=iproute2 ;; esac ;;
            crontab) case "$PACKAGE_MANAGER" in apk) pkg=dcron ;; apt-get) pkg=cron ;; *) pkg=cronie ;; esac ;;
            flock) [ "$PACKAGE_MANAGER" = apk ] && pkg=flock || pkg=util-linux ;;
            setsid) [ "$PACKAGE_MANAGER" = apk ] && pkg=util-linux-misc || pkg=util-linux ;;
            mkfifo) pkg=coreutils ;;
            sha256sum|base64|timeout|date|mv) pkg=coreutils ;;
            sysctl|ps) case "$PACKAGE_MANAGER" in apk|pacman) pkg=procps-ng ;; apt-get) pkg=procps ;; *) pkg=procps-ng ;; esac ;;
            modprobe) pkg=kmod ;;
            nft) pkg=nftables ;;
            awk) pkg=gawk ;;
            grep) pkg="grep" ;;
            sed) pkg="sed" ;;
            find) pkg=findutils ;;
        esac
        pkgs+=("$pkg")
    done
    # A present curl binary does not imply that the CA trust store is installed.
    if [ ! -s /etc/ssl/certs/ca-certificates.crt ] && [ ! -s /etc/pki/tls/certs/ca-bundle.crt ] &&
       [ ! -s /var/lib/ca-certificates/ca-bundle.pem ]; then pkgs+=(ca-certificates); fi
    [ "${#pkgs[@]}" -gt 0 ] || return 0
    printf '[信息] 自动安装依赖：%s\n' "${pkgs[*]}" >&2
    install_packages "${pkgs[@]}" || { printf '[错误] 依赖安装失败，请检查网络、软件源及包管理器锁；RPM 系统可能需要启用 EPEL。\n' >&2; return 1; }
    for c in "${missing[@]}"; do
        command -v "$c" >/dev/null 2>&1 || { printf '[错误] 安装后仍缺少命令：%s\n' "$c" >&2; return 1; }
    done
    if [ ! -s /etc/ssl/certs/ca-certificates.crt ] && [ ! -s /etc/pki/tls/certs/ca-bundle.crt ] &&
       [ ! -s /var/lib/ca-certificates/ca-bundle.pem ]; then
        printf '[错误] 系统 CA 证书安装未生效。\n' >&2; return 1
    fi
}

ensure_cron() {
    ensure_deps crontab || return 1
    local svc=crond candidate state pkg
    if [ "$SERVICE_MANAGER" = openrc ]; then
        if [ ! -e /etc/init.d/crond ] && [ ! -e /etc/init.d/dcron ]; then
            case "$PACKAGE_MANAGER" in apk) pkg=dcron ;; apt-get) pkg=cron ;; *) pkg=cronie ;; esac
            install_packages "$pkg" || return 1
        fi
        [ -e /etc/init.d/dcron ] && svc=dcron
        rc-update add "$svc" default && rc-service "$svc" start && rc-service "$svc" status
    else
        for candidate in cron crond cronie; do
            state=$(systemctl show "$candidate" -p LoadState --value) || return 1
            if [ "$state" = loaded ] || [ "$state" = masked ]; then svc="$candidate"; break; fi
        done
        if [ "$state" = not-found ]; then
            case "$PACKAGE_MANAGER" in apt-get) pkg=cron; svc=cron ;; zypper) pkg=cronie; svc=cron ;; pacman) pkg=cronie; svc=cronie ;; *) pkg=cronie; svc=crond ;; esac
            install_packages "$pkg" || return 1
        fi
        systemctl enable --now "$svc" && systemctl is-active --quiet "$svc"
    fi
}

init_base() {
    onebox_require_pid_headroom 8 'OneBox 初始化/依赖安装' || return 1
    ensure_deps curl wget jq tar gzip openssl ss sha256sum base64 flock || return 1

    if ! kernel_ok; then
        echo -e "${CYAN}[信息] ==> 正在获取最新版 sing-box 内核信息...${PLAIN}"
        local VERSION
        VERSION="${CLI_VERSION:-latest}"
        [ "$VERSION" != latest ] || VERSION=$(get_latest_version)

        if [ -z "$VERSION" ]; then
            echo -e "${YELLOW}[提示] 获取版本信息失败！${PLAIN}"
            if [ "$NON_INTERACTIVE" = 1 ]; then
                printf '[错误] 无法取得最新版本；请检查网络或指定 --version。\n' >&2
                return 1
            fi
            ask "请手动输入要安装的 sing-box 版本号 (例如 1.10.1): " VERSION
            if [ -z "$VERSION" ]; then
                echo -e "${RED}[错误] 未输入版本号，安装终止。${PLAIN}"
                return 1
            fi
        fi
        install_kernel "$VERSION" norestart || return 1
        KERNEL_REINSTALLED=1
    fi

    mkdir -p "$CONFIG_DIR" "$CERT_DIR" || return 1
    chmod 700 "$CONFIG_DIR" "$CERT_DIR" || return 1

    if [ -f "$CONFIG_FILE" ]; then
        if ! jq -e '.inbounds | type == "array"' "$CONFIG_FILE" >/dev/null 2>&1; then
            echo -e "${RED}[错误] 检测到 $CONFIG_FILE 已损坏（非法 JSON 或缺少 inbounds 数组）！${PLAIN}"
            ask "是否重建为空白配置？原文件会被备份，但现有节点将丢失。(y/n) [默认: n]: " rebuild
            if [[ "${rebuild:-n}" != "y" && "${rebuild:-n}" != "Y" ]]; then
                echo -e "${YELLOW}[提示] 已取消，未做任何修改。请手动修复该文件后再运行本脚本。${PLAIN}"
                return 1
            fi
            local broken_bak
            broken_bak="${CONFIG_FILE}.broken.$(date +%Y%m%d%H%M%S)"
            if mv "$CONFIG_FILE" "$broken_bak" 2>/dev/null; then
                echo -e "${YELLOW}[提示] 原文件已备份为: ${broken_bak}${PLAIN}"
            else
                return 1
            fi
        fi
    fi

    local is_112=0
    sb_ge_112 && is_112=1

    if [ ! -f "$CONFIG_FILE" ]; then
        if [ "$is_112" -eq 1 ]; then
            echo '{"log":{"level":"info","timestamp":true},"inbounds":[],"outbounds":[{"type":"direct","tag":"direct"}],"route":{"rules":[{"ip_is_private":true,"action":"reject"}]}}' > "$CONFIG_FILE"
        else
            echo '{"log":{"level":"info","timestamp":true},"inbounds":[],"outbounds":[{"type":"direct","tag":"direct"},{"type":"block","tag":"block"}],"route":{"rules":[{"ip_is_private":true,"outbound":"block"}]}}' > "$CONFIG_FILE"
        fi
        chmod 600 "$CONFIG_FILE" || return 1
    else
        upgrade_config_schema "$CONFIG_FILE" "$is_112" || return 1
    fi
    check_kernel_config "$CONFIG_FILE" || return 1
    migrate_certs || return 1

    if [ "${KERNEL_REINSTALLED:-0}" -eq 1 ]; then
        local n
        n=$(jq '.inbounds | length' "$CONFIG_FILE" 2>/dev/null)
        if [ -n "$n" ] && [ "$n" -gt 0 ]; then
            echo -e "${CYAN}[信息] ==> 检测到已有节点，正在用新内核重启服务...${PLAIN}"
            if restart_service; then
                echo -e "${GREEN}[完成] ==> 服务已恢复运行。${PLAIN}"
            else
                echo -e "${RED}[错误] ==> 服务启动失败！请用 [6) 运行管理] 查看，或执行:${PLAIN}"
                echo -e "${YELLOW}[提示]     sing-box check -c ${CONFIG_FILE}${PLAIN}"
                return 1
            fi
        fi
    fi
}

wait_onebox_ready() {
    local expected sockets state pid properties key value proto port net _socket_state _recv _send endpoint _peer owner missing
    local deadline=$((SECONDS+10))
    local -A listeners=()
    expected=$(mktemp "$CONFIG_DIR/.ready-ports.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$expected")
    sockets=$(mktemp "$CONFIG_DIR/.ready-sockets.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$sockets")
    if ! jq -r '.inbounds[] | select(.listen_port != null) |
        if .type == "hysteria2" or .type == "tuic" or .network == "udp" then ["udp", .listen_port]
        elif .type == "shadowsocks" and (.network // "") != "tcp" then
            ["tcp", .listen_port], ["udp", .listen_port]
        else ["tcp", .listen_port] end | @tsv' "$CONFIG_FILE" > "$expected"; then
        return 1
    fi
    while :; do
        state=''; pid=''; listeners=(); missing=''
        if [ "$SERVICE_MANAGER" = openrc ]; then
            if rc-service onebox status >/dev/null 2>&1; then
                state=active
                [ ! -r /var/run/onebox.pid ] || read -r pid < /var/run/onebox.pid
            fi
        else
            properties=$(systemctl show onebox -p ActiveState -p MainPID) || return 1
            while IFS='=' read -r key value; do
                case "$key" in ActiveState) state="$value" ;; MainPID) pid="$value" ;; esac
            done <<< "$properties"
        fi
        if [ "$state" = active ] && [[ "$pid" =~ ^[1-9][0-9]*$ ]]; then
            # One snapshot per poll; ownership prevents unrelated services on the
            # same port from satisfying readiness. No grep/awk pipelines per node.
            if ! ss -H -lnptu > "$sockets"; then
                printf '[错误] 无法读取本机监听端口。\n' >&2
                return 1
            fi
            while read -r net _socket_state _recv _send endpoint _peer owner; do
                case "$net" in tcp|udp) ;; *) continue ;; esac
                [[ "$owner" == *"pid=$pid,"* ]] || continue
                port="${endpoint##*:}"
                [[ "$port" =~ ^[0-9]+$ ]] || continue
                listeners["$net:$port"]=1
            done < "$sockets"
            while read -r proto port; do
                [ -n "$proto" ] || continue
                [ "${listeners["$proto:$port"]:-0}" = 1 ] || missing+=" $proto/$port"
            done < "$expected"
            if [ -z "$missing" ]; then
                rm -f -- "$expected" "$sockets"
                return 0
            fi
        fi
        [ "$SECONDS" -lt "$deadline" ] || break
        sleep 1
    done
    printf '[错误] sing-box 在 10 秒内未就绪（状态=%s，未确认监听:%s）。\n' "${state:-未知}" "${missing:- 无有效主进程}" >&2
    rm -f -- "$expected" "$sockets"
    return 1
}

restart_service() {
    local INBOUND_COUNT service_tmp
    if ! INBOUND_COUNT=$(jq -r 'if (.inbounds | type) == "array" then (.inbounds | length) else error("invalid inbounds") end' "$CONFIG_FILE" 2>/dev/null); then
        printf '%s\n' '配置无法读取或已损坏，拒绝操作服务。' >&2
        return 1
    fi
    if [ "$INBOUND_COUNT" -eq 0 ]; then
        stop_sing_box_if_present || return 1
        [ ! -x "$HOPPING_HELPER" ] || "$HOPPING_HELPER" clear || return 1
        printf '[提示] 暂无节点，无需启动服务。\n'
        return 0
    fi

    if ! check_kernel_config "$CONFIG_FILE"; then return 1; fi
    ensure_deps ss || return 1

    if [ "$SERVICE_MANAGER" == openrc ]; then
        if [ ! -e "/etc/init.d/onebox" ] && [ ! -L "/etc/init.d/onebox" ]; then
            service_tmp=$(mktemp "/etc/init.d/onebox.tmp.XXXXXX") || return 1
            SB_OWNED_TEMP_FILES+=("$service_tmp")
            if ! cat > "$service_tmp" << 'EOF'
#!/sbin/openrc-run
name="onebox"
command="/usr/local/lib/onebox/sing-box"
command_args="run -c /etc/onebox/config.json"
command_background=true
pidfile="/var/run/onebox.pid"
rc_ulimit="-n 65535"
depend() { need net; }
EOF
            then rm -f "$service_tmp"; return 1; fi
            if ! chmod 755 "$service_tmp" || ! mv -f "$service_tmp" "/etc/init.d/onebox"; then
                rm -f "$service_tmp"
                return 1
            fi
        fi
        rc-update add onebox default || return 1
        if [ -e "$HOPPING_FILE" ]; then hopping_setup || return 1; fi
        rc-service onebox restart || return 1
    else
        if [ ! -e "/etc/systemd/system/onebox.service" ] && [ ! -L "/etc/systemd/system/onebox.service" ]; then
            service_tmp=$(mktemp "/etc/systemd/system/onebox.service.tmp.XXXXXX") || return 1
            SB_OWNED_TEMP_FILES+=("$service_tmp")
            if ! cat > "$service_tmp" << 'EOF'
[Unit]
Description=sing-box service
Wants=network-online.target
After=network.target network-online.target
[Service]
ExecStart=/usr/local/lib/onebox/sing-box run -c /etc/onebox/config.json
Restart=on-failure
RestartSec=10s
LimitNOFILE=infinity
[Install]
WantedBy=multi-user.target
EOF
            then rm -f "$service_tmp"; return 1; fi
            if ! chmod 644 "$service_tmp" || ! mv -f "$service_tmp" "/etc/systemd/system/onebox.service"; then
                rm -f "$service_tmp"
                return 1
            fi
        fi
        systemctl daemon-reload || return 1
        local enable_output enable_rc
        if enable_output=$(systemctl enable onebox 2>&1); then
            :
        else
            enable_rc=$?
            printf '[错误] 设置 sing-box 开机自启失败（退出码 %s）。\n%s\n' "$enable_rc" "$enable_output" >&2
            return "$enable_rc"
        fi
        systemctl restart onebox || return 1
    fi
    wait_onebox_ready
}

singbox_has_inbounds() {
    [ -f "$CONFIG_FILE" ] || return 1
    jq -e '(.inbounds | type == "array") and (.inbounds | length > 0)' "$CONFIG_FILE" >/dev/null 2>&1
}

start_all_services() {
    local rc=0 found=0 state
    require_config || return 1
    if singbox_has_inbounds; then
        found=1
        if service_is_active; then
            printf '[提示] sing-box 服务已运行。\n'
        else
            restart_service || rc=1
        fi
    fi
    if tsubasa_state_present; then
        found=1
        state=$(managed_service_state "$TSUBASA_SERVICE" 2>/dev/null) || state=unknown
        if [ "$state" = active ]; then
            printf '[提示] Tsubasa 服务已运行。\n'
        else
            tsubasa_restart_service || rc=1
        fi
    fi
    [ "$found" = 1 ] || { printf '[错误] 未添加节点配置。\n' >&2; return 1; }
    return "$rc"
}

stop_all_services() {
    local rc=0
    stop_sing_box_if_present || rc=1
    if tsubasa_state_present || [ -e "$(tsubasa_service_unit_path 2>/dev/null)" ]; then
        tsubasa_stop_runtime || rc=1
    fi
    return "$rc"
}

restart_all_services() {
    local rc=0 found=0
    require_config || return 1
    if singbox_has_inbounds; then
        found=1
        restart_service || rc=1
    else
        stop_sing_box_if_present || rc=1
    fi
    if tsubasa_state_present; then
        found=1
        tsubasa_restart_service || rc=1
    fi
    [ "$found" = 1 ] || { printf '[错误] 未添加节点配置。\n' >&2; return 1; }
    return "$rc"
}

get_domain() {
    local prompt="$1"
    local default="$2"
    local allow_colon="${3:-false}"

    local val
    if [ "$NON_INTERACTIVE" = 1 ]; then
        case "$prompt" in
            *Argo*IP*) val="${CLI_EDGE:-$default}" ;;
            *Argo*域名*) val="$CLI_DOMAIN" ;;
            *解析到本机*) val="$CLI_DOMAIN" ;;
            *) val="${CLI_SNI:-$default}" ;;
        esac
        [ -n "$val" ] || die "缺少域名参数：$prompt" 2
        valid_host "$val" "$allow_colon" || die "域名/IP 格式错误：$val" 2
        printf '%s\n' "$val"
        return 0
    fi
    while true; do
        if [ -n "$default" ]; then
            ask "$prompt [默认: $default]: " val
            val=${val:-$default}
        else
            ask "$prompt: " val
        fi
        if valid_host "$val" "$allow_colon"; then
            break
        else
            if [ "$allow_colon" == "true" ]; then
                echo -e "${RED}[错误] 错误：格式不正确！必须包含字母或数字，且不得包含空格或特殊符号。${PLAIN}" >&2
            else
                echo -e "${RED}[错误] 错误：格式不正确！纯域名不支持冒号，且必须包含字母或数字。${PLAIN}" >&2
            fi
        fi
    done
    printf '%s\n' "$val"
}

reality_sni_catalog() {
    # Candidate metadata adapted from chnnic/Reality-SNI-Check (MIT):
    # https://github.com/chnnic/Reality-SNI-Check
    # Upstream snapshot df1369dc080470d2; locally excluded candidates removed.
    # Columns: category, affiliation region (not IP geolocation), hostname.
    # This is a reviewable seed pool, not a permanent ASN or reachability map.
    # Every machine probes its own DNS path at runtime; exclude Cloudflare-
    # hosted names here and diversify across networks where practical.
    # Additions reviewed 2026-11-14: Netnod (TU-stiftelsen-owned) and NLnet
    # Labs (nonprofit open-source foundation); both use the existing eu group.
    cat <<'EOF'
cdn global files.pythonhosted.org
cdn global www.kernel.org
cdn global www.apache.org
cdn global www.php.net
cdn global www.perl.org
cloud global www.python.org
cloud global www.postgresql.org
cloud global deb.debian.org
cloud global www.openssl.org
cloud global www.isc.org
cloud global www.cesnet.cz
cloud eu www.surf.nl
cloud eu www.nic.cz
cloud eu www.netnod.se
cloud eu www.nlnetlabs.nl
cloud us www.lacnic.net
cloud global www.afrinic.net
edu jp www.sinet.ad.jp
edu jp www.osaka-u.ac.jp
edu jp www.kyushu-u.ac.jp
edu sg www.nus.edu.sg
edu hk www.hku.hk
edu hk www.hkust.edu.hk
edu hk www.polyu.edu.hk
edu us www.cmu.edu
edu au www.waikato.ac.nz
edu tw www.ncku.edu.tw
edu tw www.ncu.edu.tw
edu eu www.ethz.ch
EOF
}

reality_sni_categories() {
    cat <<'EOF'
cdn 开源/公共项目
cloud 开发者/科研基础设施
edu 大学/地区机构
EOF
}

reality_sni_regions() {
    cat <<'EOF'
global 全球通用/CDN
us 美国/北美
eu 欧洲
jp 日本
hk 香港
sg 东南亚/新加坡
tw 台湾
cn 中国大陆
au 澳洲
kr 韩国
EOF
}

valid_reality_sni_region() {
    case "$1" in all|global|us|eu|jp|hk|sg|tw|cn|au|kr) return 0 ;; *) return 1 ;; esac
}

reality_sni_region_from_country() {
    case "${1^^}" in
        HK) printf 'hk\n' ;;
        JP) printf 'jp\n' ;;
        SG|MY|TH|ID|PH|VN|KH|LA|MM|BN|TL) printf 'sg\n' ;;
        TW) printf 'tw\n' ;;
        CN) printf 'cn\n' ;;
        AU|NZ) printf 'au\n' ;;
        KR) printf 'kr\n' ;;
        US|CA|MX) printf 'us\n' ;;
        AD|AL|AT|BA|BE|BG|BY|CH|CY|CZ|DE|DK|EE|ES|FI|FR|GB|GR|HR|HU|IE|IS|IT|LI|LT|LU|LV|MC|MD|ME|MK|MT|NL|NO|PL|PT|RO|RS|SE|SI|SK|SM|UA|VA|XK) printf 'eu\n' ;;
        *) printf 'global\n' ;;
    esac
}

detect_reality_sni_region() {
    local response country_code
    command -v jq >/dev/null 2>&1 || return 1
    response=$(curl -q --noproxy '*' -fsS --connect-timeout 2 --max-time 3 \
        'https://ipwho.is/?fields=success,country_code' 2>/dev/null) || return 1
    country_code=$(printf '%s' "$response" | jq -er 'select(.success == true and (.country_code | type == "string")) | .country_code | ascii_upcase' 2>/dev/null) || return 1
    reality_sni_region_from_country "$country_code"
}

valid_reality_sni_categories() {
    local key input="${1//,/ }"
    local -a keys=()
    input="${input//$'\n'/ }"
    read -r -a keys <<< "$input"
    [ "${#keys[@]}" -gt 0 ] || return 1
    for key in "${keys[@]}"; do
        case "$key" in all|cdn|cloud|edu) ;; *) return 1 ;; esac
    done
}

reality_sni_allowed_host() {
    valid_host "$1" || return 1
    case "${1,,}" in
        apple.com|*.apple.com|icloud.com|*.icloud.com|mzstatic.com|*.mzstatic.com) return 1 ;;
    esac
}

normalize_reality_sni_hosts() {
    local input="${1//,/ }" host
    local -a entries=()
    local -A normalized_sni_seen=()
    input="${input//$'\n'/ }"
    read -r -a entries <<< "$input"
    [ "${#entries[@]}" -gt 0 ] && [ "${#entries[@]}" -le 256 ] || {
        printf '[错误] 自定义列表需要 1–256 个域名。\n' >&2; return 1;
    }
    for host in "${entries[@]}"; do
        host="${host,,}"
        host="${host#https://}"; host="${host#http://}"
        host="${host%%[/?#]*}"; host="${host%:443}"; host="${host%.}"
        reality_sni_allowed_host "$host" || {
            printf '[错误] SNI 格式无效或属于已排除的 Apple 域名：%s\n' "$host" >&2; return 1;
        }
        if [ -z "${normalized_sni_seen[$host]:-}" ]; then printf '%s\n' "$host"; normalized_sni_seen[$host]=1; fi
    done
}

reality_sni_candidates() {
    local area="${1:-all}" categories="${2:-all}" custom="${3:-}" scope="${4:-both}"
    valid_reality_sni_region "$area" && valid_reality_sni_categories "$categories" || return 1
    if [ -n "$custom" ]; then normalize_reality_sni_hosts "$custom"; return $?; fi
    reality_sni_catalog | awk -v area="$area" -v cats="${categories//,/ }" -v scope="$scope" '
      BEGIN {n=split(cats, keys, /[[:space:]]+/); for(i=1;i<=n;i++) selected[keys[i]]=1}
      (area=="all" || (scope!="regional" && $2=="global") || (scope!="global" && $2==area)) &&
      (selected["all"] || selected[$1]) && !seen[$3]++ {print $3}'
}

select_reality_sni_preset() {
    local preset_destination="$1" preset_choice preset_index
    local -a preset_hosts=(www.cesnet.cz www.apache.org www.surf.nl www.php.net www.nic.cz)
    if [ "$NON_INTERACTIVE" = 1 ]; then
        printf '[提示] 使用第一个预设 SNI：%s（未经本机测速，请验证实际连接）。\n' "${preset_hosts[0]}" >&2
        printf -v "$preset_destination" '%s' "${preset_hosts[0]}"
        return 0
    fi
    printf '\n请选择预设 SNI（无需测速；这些预设未经本机检测，请验证实际连接）：\n' >&2
    for preset_index in "${!preset_hosts[@]}"; do
        printf ' %s) %s\n' "$((preset_index+1))" "${preset_hosts[preset_index]}" >&2
    done
    printf ' 0) 取消\n' >&2
    while true; do
        ask '请选择编号 [默认: 1]: ' preset_choice || return 1
        case "${preset_choice:-1}" in
            [1-5])
                printf -v "$preset_destination" '%s' "${preset_hosts[${preset_choice:-1}-1]}"
                return 0 ;;
            0) return 130 ;;
        esac
        printf '[提示] 请输入菜单中的编号。\n' >&2
    done
}

prompt_sni_integer() {
    local prompt="$1" default="$2" maximum="$3" destination="$4" number
    while true; do
        ask "$prompt [默认: $default]: " number
        number="${number:-$default}"
        if [[ "$number" =~ ^[1-9][0-9]?$ ]] && [ "$number" -le "$maximum" ]; then
            printf -v "$destination" '%s' "$number"; return 0
        fi
        printf '[提示] 请输入 1–%s 的整数。\n' "$maximum" >&2
    done
}

configure_reality_sni_scan() {
    # These sni_* variables belong to run_reality_sni_selection (Bash dynamic scope).
    local mode selection key label count item categories candidate_text
    local -a keys=() entries=()
    while true; do
        printf '\nSNI 检测范围：\n 1) 快速检测（开源项目、科研基础设施）\n 2) 全部候选\n 3) 按分类检测（可多选）\n 4) 按地区推荐\n 5) 自定义域名/网址列表\n 6) 检测设置（次数=%s，超时=%ss，并发=%s）\n 7) 自动识别当前出口 IP 地区（默认）\n 0) 取消\n' "$sni_samples" "$sni_timeout" "$sni_jobs" >&2
        ask '请选择 [0-7，默认: 7]: ' mode
        case "${mode:-7}" in
            0) return 130 ;;
            1) sni_region=all; sni_categories=cdn,cloud; sni_hosts=""; return 0 ;;
            2) sni_region=all; sni_categories=all; sni_hosts=""; return 0 ;;
            3)
                keys=()
                while read -r key label; do
                    keys+=("$key")
                    candidate_text=$(reality_sni_candidates all "$key") || return 1
                    count=$(printf '%s\n' "$candidate_text" | awk 'NF {n++} END {print n+0}')
                    printf ' %s) %s [%s]（%s 站）\n' "${#keys[@]}" "$label" "$key" "$count" >&2
                done <<< "$(reality_sni_categories)"
                ask '输入分类编号或键，多个用空格/逗号分隔；a 全选，0 返回: ' selection
                [ "$selection" != 0 ] || continue
                selection="${selection//,/ }"; categories=""; entries=()
                read -r -a entries <<< "$selection"
                for item in "${entries[@]}"; do
                    if [ "$item" = a ] || [ "$item" = all ]; then categories=all; break; fi
                    if [[ "$item" =~ ^[1-9][0-9]?$ ]] && [ "$item" -le "${#keys[@]}" ]; then item="${keys[item-1]}"; fi
                    categories+="${categories:+,}$item"
                done
                if valid_reality_sni_categories "$categories"; then
                    sni_region=all; sni_categories="$categories"; sni_hosts=""; return 0
                fi
                printf '[提示] 分类无效，请重新选择。\n' >&2 ;;
            4)
                keys=()
                printf '地区菜单按站点静态归属标签筛选；自动识别按本机出口 IP 选地区候选，不定位候选站点的 IP。\n' >&2
                while read -r key label; do
                    keys+=("$key")
                    candidate_text=$(reality_sni_candidates "$key") || return 1
                    count=$(printf '%s\n' "$candidate_text" | awk 'NF {n++} END {print n+0}')
                    printf ' %s) %s [%s]（%s 站）\n' "${#keys[@]}" "$label" "$key" "$count" >&2
                done <<< "$(reality_sni_regions)"
                ask '输入地区编号或键（0 返回）: ' selection
                [ "$selection" != 0 ] || continue
                if [[ "$selection" =~ ^[1-9]$ ]]; then selection="${keys[selection-1]}"; fi
                if valid_reality_sni_region "$selection"; then
                    sni_region="$selection"; sni_categories=all; sni_hosts=""; return 0
                fi
                printf '[提示] 地区无效，请重新选择。\n' >&2 ;;
            5)
                ask '输入域名/HTTPS 网址，多个用空格或逗号分隔（0 返回）: ' selection
                [ "$selection" != 0 ] || continue
                if candidate_text=$(normalize_reality_sni_hosts "$selection"); then
                    sni_region=all; sni_categories=all; sni_hosts="$candidate_text"; return 0
                fi ;;
            6)
                prompt_sni_integer '每站测速次数（1–5，取最小值）' "$sni_samples" 5 sni_samples || return 1
                prompt_sni_integer '单次请求超时秒数（1–15）' "$sni_timeout" 15 sni_timeout || return 1
                prompt_sni_integer '并发检测上限（1–16，按 PID/内存额度下调）' "$sni_jobs" 16 sni_jobs || return 1 ;;
            7) sni_region=auto; sni_categories=all; sni_hosts=""; return 0 ;;
            *) printf '[提示] 请输入有效编号。\n' >&2 ;;
        esac
    done
}

# Read task limits with Bash builtins: the measurement must not need a spare PID.
onebox_probe_pids_budget() {
    local proc_root="${1:-/proc}" id controllers path v2_path='' v1_path='' line left
    local mount_root mount_dir directory relative ceiling current free soft key a b rest status uid threads used=0
    sni_pid_headroom=-1
    sni_pid_source='未发现可见的进程限制'
    if [ -r "$proc_root/self/cgroup" ] && [ -r "$proc_root/self/mountinfo" ]; then
        while IFS=: read -r id controllers path; do
            if [ "$id" = 0 ] && [ -z "$controllers" ]; then v2_path="$path"; fi
            case ",$controllers," in *,pids,*) v1_path="$path" ;; esac
        done < "$proc_root/self/cgroup"
        while IFS= read -r line; do
            case "$line" in
                *' - cgroup2 '*) path="$v2_path" ;;
                *' - cgroup '*) case "${line#* - cgroup }" in *,pids|*,pids,*|*' pids '*) path="$v1_path" ;; *) continue ;; esac ;;
                *) continue ;;
            esac
            [ -n "$path" ] || continue
            left="${line%% - *}"
            read -r id a b mount_root mount_dir rest <<< "$left"
            # mountinfo escapes whitespace and backslashes in paths.
            printf -v mount_root '%b' "$mount_root"
            printf -v mount_dir '%b' "$mount_dir"
            case "$path" in
                "$mount_root") relative='' ;;
                "$mount_root"/*) relative="${path#"$mount_root"}" ;;
                *) relative="$path" ;;
            esac
            directory="${mount_dir%/}/${relative#/}"; directory="${directory%/}"
            while :; do
                if [ -r "$directory/pids.max" ] && [ -r "$directory/pids.current" ]; then
                    read -r ceiling < "$directory/pids.max"
                    read -r current < "$directory/pids.current"
                    if [[ "$ceiling" =~ ^[0-9]+$ && "$current" =~ ^[0-9]+$ ]]; then
                        free=$((ceiling-current)); [ "$free" -ge 0 ] || free=0
                        if [ "$sni_pid_headroom" -lt 0 ] || [ "$free" -lt "$sni_pid_headroom" ]; then
                            sni_pid_headroom="$free"; sni_pid_source="$directory ($current/$ceiling)"
                        fi
                    fi
                fi
                [ "$directory" != "$mount_dir" ] && [[ "$directory" == "$mount_dir"/* ]] || break
                directory="${directory%/*}"
            done
        done < "$proc_root/self/mountinfo"
    fi
    # RLIMIT_NPROC counts threads of the real UID; it does not apply to root.
    if [ "$UID" != 0 ] && [ -r "$proc_root/self/limits" ]; then
        soft=''
        while read -r key a b rest; do
            if [ "$key $a" = 'Max processes' ]; then soft="$b"; break; fi
        done < "$proc_root/self/limits"
        if [[ "$soft" =~ ^[0-9]+$ ]]; then
            for status in "$proc_root"/[0-9]*/status; do
                [ -r "$status" ] || continue
                uid=''; threads=1
                while read -r key a rest; do
                    case "$key" in Uid:) uid="$a" ;; Threads:) threads="$a"; break ;; esac
                done < "$status"
                if [ "$uid" = "$UID" ] && [[ "$threads" =~ ^[0-9]+$ ]]; then used=$((used+threads)); fi
            done
            free=$((soft-used)); [ "$free" -ge 0 ] || free=0
            if [ "$sni_pid_headroom" -lt 0 ] || [ "$free" -lt "$sni_pid_headroom" ]; then
                sni_pid_headroom="$free"; sni_pid_source="ulimit -u ($used/$soft，可见 UID 线程)"
            fi
        fi
    fi
}

# Refuse fork-heavy operations before starting package managers or service
# commands when the visible cgroup/UID budget is nearly exhausted. This uses
# shell builtins only. Unknown/unmounted limits remain advisory.
onebox_require_pid_headroom() {
    local minimum="$1" operation="$2"
    onebox_probe_pids_budget
    if [ "$sni_pid_headroom" -ge 0 ] && [ "$sni_pid_headroom" -lt "$minimum" ]; then
        printf '[错误] 进程额度不足，已跳过 %s（可用 %s，至少需要 %s；来源：%s）。请稍后重试或提高容器 pids 限额。\n' \
            "$operation" "$sni_pid_headroom" "$minimum" "$sni_pid_source" >&2
        return 1
    fi
    return 0
}

# RAM headroom only reduces SNI scan concurrency; it never blocks maintenance.
onebox_probe_memory_budget() {
    local proc_root="${1:-/proc}" key value unit id controllers path v2_path='' v1_path=''
    local line fstype source options left a b mount_root mount_dir relative directory limit usage free
    local host_ram=-1 cgroup_ram=-1
    sni_memory_headroom=-1
    sni_memory_source='未发现可见的内存额度'
    if [ -r "$proc_root/meminfo" ]; then
        while read -r key value unit _; do
            [ "$key" = MemAvailable: ] || continue
            if [[ "$value" =~ ^[0-9]{1,12}$ ]] && [ "$unit" = kB ]; then host_ram=$((10#$value*1024)); fi
            break
        done < "$proc_root/meminfo"
    fi
    if [ -r "$proc_root/self/cgroup" ] && [ -r "$proc_root/self/mountinfo" ]; then
        while IFS=: read -r id controllers path; do
            if [ "$id" = 0 ] && [ -z "$controllers" ]; then v2_path="$path"; fi
            case ",$controllers," in *,memory,*) v1_path="$path" ;; esac
        done < "$proc_root/self/cgroup"
        while IFS= read -r line; do
            read -r fstype source options _ <<< "${line#* - }"
            case "$fstype" in
                cgroup2) path="$v2_path" ;;
                cgroup) case ",$options," in *,memory,*) path="$v1_path" ;; *) continue ;; esac ;;
                *) continue ;;
            esac
            [ -n "$path" ] || continue
            left="${line%% - *}"
            read -r id a b mount_root mount_dir _ <<< "$left"
            printf -v mount_root '%b' "$mount_root"
            printf -v mount_dir '%b' "$mount_dir"
            case "$mount_root" in ''|/) mount_root='/' ;; *) mount_root="${mount_root%/}" ;; esac
            case "$mount_dir" in ''|/) mount_dir='/' ;; *) mount_dir="${mount_dir%/}" ;; esac
            if [ "$mount_root" = '/' ]; then
                relative="${path#/}"
            else
                case "$path" in
                    "$mount_root") relative='' ;;
                    "$mount_root"/*) relative="${path#"$mount_root"/}" ;;
                    *) continue ;;
                esac
            fi
            if [ "$mount_dir" = '/' ]; then
                if [ -n "$relative" ]; then directory="/$relative"; else directory='/'; fi
            elif [ -n "$relative" ]; then
                directory="$mount_dir/$relative"
            else
                directory="$mount_dir"
            fi
            while :; do
                if [ "$fstype" = cgroup2 ]; then
                    limit=''; usage=''
                    [ ! -r "$directory/memory.max" ] || read -r limit < "$directory/memory.max"
                    [ ! -r "$directory/memory.current" ] || read -r usage < "$directory/memory.current"
                    if [ -r "$directory/memory.max" ] && [ -r "$directory/memory.current" ]; then
                        if [[ "$limit" =~ ^[0-9]{1,15}$ && "$usage" =~ ^[0-9]{1,15}$ ]]; then
                            free=$((10#$limit-10#$usage)); [ "$free" -ge 0 ] || free=0
                            if [ "$cgroup_ram" -lt 0 ] || [ "$free" -lt "$cgroup_ram" ]; then cgroup_ram="$free"; fi
                        fi
                    fi
                else
                    limit=''; usage=''
                    [ ! -r "$directory/memory.limit_in_bytes" ] || read -r limit < "$directory/memory.limit_in_bytes"
                    [ ! -r "$directory/memory.usage_in_bytes" ] || read -r usage < "$directory/memory.usage_in_bytes"
                    if [ -r "$directory/memory.limit_in_bytes" ] && [ -r "$directory/memory.usage_in_bytes" ]; then
                        if [[ "$limit" =~ ^[0-9]{1,15}$ && "$usage" =~ ^[0-9]{1,15}$ ]]; then
                            free=$((10#$limit-10#$usage)); [ "$free" -ge 0 ] || free=0
                            if [ "$cgroup_ram" -lt 0 ] || [ "$free" -lt "$cgroup_ram" ]; then cgroup_ram="$free"; fi
                        fi
                    fi
                fi
                [ "$directory" != "$mount_dir" ] || break
                if [ "$mount_dir" = '/' ]; then [[ "$directory" == /* ]] || break
                else [[ "$directory" == "$mount_dir"/* ]] || break; fi
                directory="${directory%/*}"
                [ -n "$directory" ] || directory='/'
            done
        done < "$proc_root/self/mountinfo"
    fi
    sni_memory_headroom="$host_ram"
    if [ "$cgroup_ram" -ge 0 ] && { [ "$sni_memory_headroom" -lt 0 ] || [ "$cgroup_ram" -lt "$sni_memory_headroom" ]; }; then
        sni_memory_headroom="$cgroup_ram"
        sni_memory_source='cgroup RAM'
    elif [ "$sni_memory_headroom" -ge 0 ]; then
        sni_memory_source='MemAvailable'
    fi
    return 0
}

onebox_safe_sni_jobs() {
    onebox_probe_pids_budget "${2:-/proc}"
    onebox_probe_memory_budget "${2:-/proc}"
    sni_effective_jobs="$1"
    sni_resource_reason="$sni_pid_source"
    # Each worker: Bash + curl + one resolver thread; normally reserve four tasks.
    if [ "$sni_pid_headroom" -ge 0 ]; then
        local available=$(((sni_pid_headroom-4)/3))
        [ "$available" -ge 0 ] || available=0
        [ "$available" -ge "$sni_effective_jobs" ] || sni_effective_jobs="$available"
        # Tight containers can still scan serially, leaving one task beyond the worker.
        # Candidate preparation can also need four tasks, so never fall back at three.
        if [ "$sni_effective_jobs" -lt 1 ] && [ "$sni_pid_headroom" -ge 4 ]; then
            sni_effective_jobs=1
        fi
    fi
    # Heuristic TLS-worker allowance, not a hard memory cap: reserve 16 MiB
    # for other work and budget 24 MiB for each Bash/curl worker.
    if [ "$sni_memory_headroom" -ge 0 ]; then
        local memory_jobs=$(((sni_memory_headroom-16*1024*1024)/(24*1024*1024)))
        [ "$memory_jobs" -ge 0 ] || memory_jobs=0
        if [ "$memory_jobs" -lt "$sni_effective_jobs" ]; then
            sni_effective_jobs="$memory_jobs"
            sni_resource_reason="$sni_memory_source（剩余约 $((sni_memory_headroom/1024/1024)) MiB）"
        fi
    fi
    [ "$sni_effective_jobs" -gt 0 ]
}

check_reality_sni_curl() {
    local line version major minor tls_major tls_minor tls_patch features='' backend=''
    sni_curl_certinfo=0
    CURL_SSL_BACKEND=openssl curl -q --version > "$sni_work_dir/curl-version" || return 1
    while IFS= read -r line; do
        case "$line" in
            curl\ *) read -r backend version _ <<< "$line"; backend="$line" ;;
            Features:*) features="$line" ;;
        esac
    done < "$sni_work_dir/curl-version"
    IFS=. read -r major minor _ <<< "$version"
    if ! [[ "$major" =~ ^[0-9]+$ && "$minor" =~ ^[0-9]+$ ]] ||
       ! { [ "$major" -gt 7 ] || { [ "$major" = 7 ] && [ "$minor" -ge 73 ]; }; } ||
       [[ "$backend" != *' OpenSSL/'* || " $features " != *' HTTP2 '* ]]; then
        printf '[错误] 自动检测需要 curl ≥ 7.73、OpenSSL TLS 后端和 HTTP2 支持；请通过系统软件源升级 curl，或用 --sni 显式指定域名。\n' >&2
        return 1
    fi
    if [[ "$backend" =~ [[:space:]]OpenSSL/([0-9]+)\.([0-9]+)\.([0-9]+) ]]; then
        tls_major="${BASH_REMATCH[1]}"; tls_minor="${BASH_REMATCH[2]}"; tls_patch="${BASH_REMATCH[3]}"
        if [ "$tls_major" -lt 1 ] || { [ "$tls_major" = 1 ] && { [ "$tls_minor" -lt 1 ] || { [ "$tls_minor" = 1 ] && [ "$tls_patch" -lt 1 ]; }; }; }; then
            printf '[错误] 自动检测需要支持 TLS 1.3 的 OpenSSL ≥ 1.1.1；请升级系统 curl 或显式指定 --sni。\n' >&2
            return 1
        fi
    else
        printf '[错误] 无法确认 curl 的 OpenSSL 版本；请升级系统 curl 或显式指定 --sni。\n' >&2
        return 1
    fi
    if [ "$major" -gt 7 ] || [ "$minor" -ge 88 ]; then sni_curl_certinfo=1; fi
    if [ "$sni_curl_certinfo" = 0 ]; then
        printf '[提示] 当前 curl 不支持证书链计数，将标为链长度未知并列在已知链之后。\n' >&2
    fi
}

probe_reality_sni() {
    local host="$1" samples="${2:-3}" limit="${3:-5}" payload verify http elapsed chain
    local round whole fraction current best_chain=0 ms=2147483647 format
    reality_sni_allowed_host "$host" || return 1
    format='%{ssl_verify_result}\t%{http_version}\t%{time_appconnect}\t0'
    [ "${sni_curl_certinfo:-0}" != 1 ] || format='%{ssl_verify_result}\t%{http_version}\t%{time_appconnect}\t%{num_certs}'
    for ((round=0; round<samples; round++)); do
        # exec replaces the command-substitution shell; no openssl/timeout/pipeline workers.
        if ! payload=$(LC_ALL=C CURL_SSL_BACKEND=openssl exec curl -q --noproxy '*' -sS --connect-timeout "$limit" --max-time "$limit" \
            --http2 --tlsv1.3 --tls-max 1.3 --curves X25519 --head \
            --output /dev/null --write-out "$format" "https://$host/"); then
            [ "$round" -gt 0 ] || return 1
            continue
        fi
        IFS=$'\t' read -r verify http elapsed chain <<< "$payload"
        if [ "$verify" != 0 ] || [ "$http" != 2 ] || ! [[ "$elapsed" =~ ^[0-9]+\.[0-9]+$ && "$chain" =~ ^[0-9]+$ ]] ||
           { [ "${sni_curl_certinfo:-0}" = 1 ] && [ "$chain" = 0 ]; }; then
            [ "$round" -gt 0 ] || return 1
            continue
        fi
        whole="${elapsed%%.*}"; fraction="${elapsed#*.}0000"
        current=$((10#$whole*1000 + 10#${fraction:0:3} + (10#${fraction:3:1} >= 5)))
        [ "$current" -gt 0 ] || current=1
        [ "$current" -ge "$ms" ] || ms="$current"
        [ "$chain" -le "$best_chain" ] || best_chain="$chain"
    done
    [ "$ms" != 2147483647 ] || return 1
    printf '%s\t%s\n' "$ms" "$best_chain"
}

reality_sni_worker_exited() {
    local worker="$1" stat state
    kill -0 "$worker" 2>/dev/null || return 0
    if [ -r "/proc/$worker/stat" ]; then
        IFS= read -r stat < "/proc/$worker/stat" || return 1
        state="${stat##*) }"; state="${state%% *}"
        # During an EXIT trap Bash may defer reaping; wait is safe once the child is a zombie.
        if [ "$state" = Z ] || [ "$state" = X ]; then return 0; fi
    fi
    return 1
}

stop_reality_sni_worker() {
    local worker="$1" tick
    # Kill the session, including curl and its resolver, even if the worker shell is waiting.
    kill -TERM -- "-$worker" "$worker" 2>/dev/null || :
    for ((tick=0; tick<3; tick++)); do
        reality_sni_worker_exited "$worker" && break
        IFS= read -r -t 0.1 -u 9 _ || :
    done
    kill -KILL -- "-$worker" "$worker" 2>/dev/null || :
    for ((tick=0; tick<10; tick++)); do
        if reality_sni_worker_exited "$worker"; then wait "$worker" 2>/dev/null || :; return 0; fi
        IFS= read -r -t 0.1 -u 9 _ || :
    done
    printf '[错误] 检测任务 %s 在强制终止后仍未退出；停止扫描，请检查主机内核/容器状态。\n' "$worker" >&2
    return 1
}

cleanup_reality_sni_workers() {
    local worker
    for worker in "${sni_pids[@]}"; do
        [ -z "$worker" ] || stop_reality_sni_worker "$worker" || :
    done
    if [ "${sni_poll_open:-0}" = 1 ]; then exec 9>&-; sni_poll_open=0; fi
    [ -z "$sni_work_dir" ] || rm -rf -- "$sni_work_dir"
    return 0
}

run_reality_sni_selection() {
    # Own only scan resources; never inherit the caller's configuration rollback trap.
    trap - EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    local answer host score chain ranked index=0 slot batch_start=0 position completed=0 tier region_priority candidate_region result scan_rc probe_rc
    local sni_effective_jobs sni_pid_headroom sni_pid_source sni_memory_headroom sni_memory_source sni_resource_reason sni_curl_certinfo worker launched pending last_jobs=0 sni_launch_abort=0
    local category sni_detected_region
    local -a deadlines=()
    local sni_region="${CLI_SNI_REGION:-all}" sni_categories="${CLI_SNI_CATEGORIES:-all}" sni_hosts="${CLI_SNI_HOSTS:-}"
    local sni_samples="${CLI_SNI_SAMPLES:-3}" sni_timeout="${CLI_SNI_TIMEOUT:-5}" sni_jobs="${CLI_SNI_JOBS:-8}"
    local -a candidates=() matches=() hosts=()
    local -A sni_host_regions=()
    # Persist in this isolated shell until its EXIT trap runs after function return.
    sni_work_dir=""; sni_pids=(); sni_poll_open=0
    trap cleanup_reality_sni_workers EXIT
    if [ "$NON_INTERACTIVE" = 1 ] && [ -n "${CLI_SNI:-}" ]; then
        reality_sni_allowed_host "$CLI_SNI" || return 1
        printf '%s\n' "$CLI_SNI"; return 0
    fi
    if [ "$NON_INTERACTIVE" = 0 ]; then
        configure_reality_sni_scan; scan_rc=$?
        [ "$scan_rc" = 0 ] || return "$scan_rc"
    elif [ "${CLI_SNI_REGION_EXPLICIT:-0}" != 1 ] && [ -z "$sni_hosts" ]; then
        sni_region=auto
    fi
    # Check before dependency/candidate subprocesses, then recalculate for every batch.
    if ! onebox_safe_sni_jobs "$sni_jobs"; then
        printf '[错误] 剩余 PID/内存额度不足，无法安全启动 SNI 检测：%s。请释放资源或显式指定 --sni。\n' "$sni_resource_reason" >&2
        return 1
    fi
    if ! ensure_deps curl setsid mkfifo; then
        printf '[提示] 检测依赖不可用，无法自动优选 SNI。\n' >&2
        return 1
    fi
    if [ "$sni_region" = auto ]; then
        if sni_detected_region=$(detect_reality_sni_region); then
            sni_region="$sni_detected_region"
            printf '[提示] 根据当前出口 IP 地区选择候选组：%s；全球通用站作为备选。\n' "$sni_region" >&2
        else
            sni_region=all
            printf '[提示] 无法识别当前出口 IP 地区，改为扫描全部地区候选。\n' >&2
        fi
    fi
    sni_work_dir=$(mktemp -d "${TMPDIR:-/tmp}/onebox-sni.XXXXXX") || return 1
    if ! check_reality_sni_curl; then
        return 1
    fi
    result=$(reality_sni_candidates "$sni_region" "$sni_categories" "$sni_hosts") || return 1
    [ -n "$result" ] || { printf '[错误] 所选地区与分类没有候选，请调整筛选条件。\n' >&2; return 1; }
    mapfile -t candidates <<< "$result"
    while read -r category candidate_region host; do
        [ -n "$host" ] && sni_host_regions["$host"]="$candidate_region"
    done < <(reality_sni_catalog)
    mkfifo "$sni_work_dir/poll" || return 1
    exec 9<>"$sni_work_dir/poll" || return 1
    sni_poll_open=1
    # A private worker session makes the parent watchdog independent of the TLS client.
    {
        printf '%s\n' '#!/bin/bash' 'set +m' 'marker="$4"; sni_curl_certinfo="$5"' \
            'trap '\''printf "%s\n" "$?" > "$marker"'\'' EXIT'
        declare -f valid_host reality_sni_allowed_host probe_reality_sni
        printf '%s\n' 'probe_reality_sni "$1" "$2" "$3"'
    } > "$sni_work_dir/worker.sh" || return 1
    set +m
    printf '检测 %s 个候选（地区=%s，分类=%s）：TLS 1.3、X25519、证书主机名、h2 和证书链。\n并发上限 %s，每站测速 %s 次取最小值，单次超时 %s 秒。\n' \
        "${#candidates[@]}" "$sni_region" "$sni_categories" "$sni_jobs" "$sni_samples" "$sni_timeout" >&2
    while [ "$batch_start" -lt "${#candidates[@]}" ]; do
        if ! onebox_safe_sni_jobs "$sni_jobs"; then
            printf '[错误] 剩余 PID/内存额度不足，停止扫描：%s。请释放资源或显式指定 --sni。\n' "$sni_resource_reason" >&2
            return 1
        fi
        if [ "$sni_effective_jobs" != "$last_jobs" ]; then
            if [ "$sni_effective_jobs" -lt "$sni_jobs" ]; then
                printf '[提示] 根据剩余 PID/内存额度将并发从 %s 降至 %s：%s；为控制和清理保留余量。\n' "$sni_jobs" "$sni_effective_jobs" "$sni_resource_reason" >&2
            fi
            last_jobs="$sni_effective_jobs"
        fi
        sni_pids=(); deadlines=(); sni_launch_abort=0
        # Defer exit until $! is recorded, so a signal during launch cannot orphan a worker.
        trap 'sni_launch_abort=130' INT
        trap 'sni_launch_abort=143' TERM
        for ((slot=0; slot<sni_effective_jobs && batch_start+slot<${#candidates[@]}; slot++)); do
            position=$((batch_start+slot))
            # With job control disabled, setsid execs Bash and $! is also the process group ID.
            setsid bash "$sni_work_dir/worker.sh" "${candidates[position]}" "$sni_samples" "$sni_timeout" \
                "$sni_work_dir/done-$position" "$sni_curl_certinfo" \
                >"$sni_work_dir/result-$position" 2>"$sni_work_dir/error-$position" < /dev/null 9>&- &
            sni_pids+=("$!")
            deadlines+=("$((SECONDS+sni_samples*sni_timeout+3))")
            [ "$sni_launch_abort" = 0 ] || break
        done
        trap 'exit 130' INT
        trap 'exit 143' TERM
        [ "$sni_launch_abort" = 0 ] || return "$sni_launch_abort"
        launched="${#sni_pids[@]}"; pending="$launched"
        while [ "$pending" -gt 0 ]; do
            for ((slot=0; slot<launched; slot++)); do
                worker="${sni_pids[slot]}"; [ -n "$worker" ] || continue
                position=$((batch_start+slot)); host="${candidates[position]}"; probe_rc=1
                if [ -s "$sni_work_dir/done-$position" ]; then
                    read -r probe_rc < "$sni_work_dir/done-$position" || :
                elif ! kill -0 "$worker" 2>/dev/null; then
                    probe_rc=1
                elif [ "$SECONDS" -lt "${deadlines[slot]}" ]; then
                    continue
                else
                    printf ' [超时] %s：父进程终止整组检测任务。\n' "$host" >&2
                fi
                stop_reality_sni_worker "$worker" || return 1
                sni_pids[slot]=''; pending=$((pending-1)); completed=$((completed+1))
                score=''; chain=''
                IFS=$'\t' read -r score chain < "$sni_work_dir/result-$position" || :
                if [ "$probe_rc" = 0 ] && [[ "$score" =~ ^[0-9]+$ && "$chain" =~ ^[0-9]+$ ]]; then
                    tier=0; [ "$chain" -le 3 ] || tier=1
                    [ "$chain" != 0 ] || tier=2
                    region_priority=0
                    if [ "$sni_region" != all ]; then
                        candidate_region="${sni_host_regions[$host]:-}"
                        if [ "$candidate_region" != "$sni_region" ]; then
                            if [ "$candidate_region" = global ]; then
                                region_priority=1
                            else
                                region_priority=2
                            fi
                        fi
                    fi
                    matches+=("$tier"$'\t'"$region_priority"$'\t'"$score"$'\t'"$chain"$'\t'"$host")
                    result="$chain 层"; [ "$chain" != 0 ] || result=未知
                    printf ' [%s/%s] %s：通过（证书链 %s）\n' "$completed" "${#candidates[@]}" "$host" "$result" >&2
                else
                    printf ' [%s/%s] %s：未通过或超时\n' "$completed" "${#candidates[@]}" "$host" >&2
                    if [ -s "$sni_work_dir/error-$position" ]; then
                        IFS= read -r result < "$sni_work_dir/error-$position" || :
                        printf '   %.240s\n' "$result" >&2
                    fi
                fi
            done
            if [ "$pending" -gt 0 ]; then IFS= read -r -t 0.1 -u 9 _ || :; fi
        done
        batch_start=$((batch_start+launched))
    done
    sni_pids=()
    if [ "${#matches[@]}" = 0 ]; then
        printf '[提示] 没有候选通过全部检测。\n' >&2
        return 1
    fi
    ranked=$(printf '%s\n' "${matches[@]}" | LC_ALL=C sort -k1,1n -k2,2n -k3,3n -k5,5) || return 1
    printf '\n候选 SNI（短证书链优先；同链等级优先地区机构，再按耗时排序；通过 %s/%s）：\n' "${#matches[@]}" "${#candidates[@]}" >&2
    while IFS=$'\t' read -r tier region_priority score chain host; do
        hosts+=("$host"); index=$((index+1))
        result="约 $score ms"; [ "$score" != 2147483647 ] || result='耗时未测得'
        answer='短链'
        case "$tier" in 1) answer='长链备选，需验证兼容性' ;; 2) answer='链长度未知，需验证兼容性'; chain='未知' ;; esac
        candidate_region=''
        if [ "$sni_region" != all ]; then
            case "$region_priority" in
                0) candidate_region='地区匹配' ;;
                1) candidate_region='全球备选' ;;
                *) candidate_region='其他地区' ;;
            esac
        fi
        printf ' %s) %s（%s，链 %s 层，%s%s）\n' "$index" "$host" "$result" "$chain" "$answer" "${candidate_region:+，$candidate_region}" >&2
    done <<< "$ranked"
    if [ "$NON_INTERACTIVE" = 1 ]; then
        printf '[完成] 自动选择排名第一的 SNI：%s。检测仅代表本机当前网络。\n' "${hosts[0]}" >&2
        printf '%s\n' "${hosts[0]}"; return 0
    fi
    printf ' 0) 取消\n检测无法保证所有客户端网络可用。\n' >&2
    while true; do
        ask "请选择 [0-$index，默认: 1]: " answer
        answer="${answer:-1}"
        if [ "$answer" = 0 ]; then return 130; fi
        if [[ "$answer" =~ ^[1-9][0-9]{0,2}$ ]] && [ "$answer" -le "$index" ]; then
            printf '%s\n' "${hosts[answer-1]}"; return 0
        fi
        printf '[提示] 请输入有效编号。\n' >&2
    done
}

choose_reality_sni() (run_reality_sni_selection)

stop_sni_selection() {
    if [ -n "${SB_SNI_PID:-}" ]; then
        kill "$SB_SNI_PID" 2>/dev/null || :
        wait "$SB_SNI_PID" 2>/dev/null || :
        SB_SNI_PID=""
    fi
}

resolve_reality_sni() {
    local destination="$1" selection_file sni_resolution_value rc=0
    local sni_effective_jobs sni_pid_headroom sni_pid_source sni_memory_headroom sni_memory_source sni_resource_reason
    if [ "$NON_INTERACTIVE" = 1 ] && [ -n "${CLI_SNI:-}" ]; then
        reality_sni_allowed_host "$CLI_SNI" || return 1
        printf -v "$destination" '%s' "$CLI_SNI"
        return 0
    fi
    # Preflight before mktemp or forking a selector: tight machines can still
    # choose a preset using only builtins, without entering the scanner at all.
    if ! onebox_safe_sni_jobs "${CLI_SNI_JOBS:-8}"; then
        printf '[提示] 资源不足，跳过 SNI 优选：%s；改用预设。\n' "$sni_resource_reason" >&2
        select_reality_sni_preset "$destination"
        return $?
    fi
    if ! selection_file=$(mktemp "${TMPDIR:-/tmp}/onebox-sni-choice.XXXXXX"); then
        printf '[提示] 无法创建检测临时文件，改用预设 SNI。\n' >&2
        select_reality_sni_preset "$destination"
        return $?
    fi
    SB_OWNED_TEMP_FILES+=("$selection_file")
    # One explicit subshell: $! must identify the shell owning the cleanup trap.
    (run_reality_sni_selection) >"$selection_file" <&0 &
    SB_SNI_PID=$!
    rc=0
    wait "$SB_SNI_PID" || rc=$?
    SB_SNI_PID=""
    IFS= read -r sni_resolution_value < "$selection_file" || :
    rm -f -- "$selection_file"
    case "$rc" in 130|143) return "$rc" ;; esac
    if [ "$rc" = 0 ] && reality_sni_allowed_host "$sni_resolution_value"; then
        printf -v "$destination" '%s' "$sni_resolution_value"
        return 0
    fi
    # wait completed the selector's EXIT cleanup before we display a fallback.
    printf '[提示] SNI 优选未完成，改用预设列表，无需手输域名。\n' >&2
    select_reality_sni_preset "$destination"
}


confirm_http01_ready() {
    local confirmed=""
    echo 'HTTP-01 首次申请和后续自动续期都需要公网 80/TCP 可达，且验证时端口不能被其他程序占用。' >&2
    echo '本脚本不自动修改 80/TCP 防火墙规则。请维护长期放行；无法保证时请选择 DNS 验证。' >&2
    if check_port 80 tcp; then
        echo '本机 80/TCP 已被占用，取消 standalone 申请。' >&2
        return 1
    fi
    ask "已确认长期放行 80/TCP 并为续期保留端口？(y/n) [默认: n]: " confirmed
    case "$confirmed" in
        y|Y) return 0 ;;
        *) echo '已取消 HTTP-01 申请，可重新选择 DNS 验证。' >&2; return 1 ;;
    esac
}

ensure_acme_installed() {
    ensure_deps curl wget socat openssl tar gzip || return 1
    export LE_WORKING_DIR="$ACME_HOME"
    ensure_cron || return 1
    if [ -s "$ACME_HOME/acme.sh" ] && sh -n "$ACME_HOME/acme.sh"; then
        update_acme_cron ensure
        return $?
    fi
    local stage installer failed=0
    mkdir -p /var/lib/onebox || return 1
    chmod 700 /var/lib/onebox || return 1
    stage=$(mktemp -d /var/lib/onebox/.acme-bootstrap.XXXXXX) || return 1
    SB_OWNED_TEMP_DIRS+=("$stage")
    installer="$stage/acme.sh"
    # Use acme.sh's argument parser directly; get.acme.sh treats its first arg as email.
    if ! fetch_url https://raw.githubusercontent.com/acmesh-official/acme.sh/master/acme.sh "$installer"; then
        failed=1
    elif [ ! -s "$installer" ] || ! sh -n "$installer"; then
        failed=1
    elif ! (cd "$stage" && sh "$installer" --install-online --home "$ACME_HOME" --config-home "$ACME_HOME" --cert-home "$ACME_HOME" --no-profile --nocron); then
        failed=1
    elif [ ! -f "$ACME_HOME/acme.sh" ]; then
        failed=1
    fi
    rm -rf -- "$stage"
    if [ "$failed" != 0 ]; then
        echo '[错误] acme.sh 引导安装失败，请检查网络及安装日志。' >&2
        return 1
    fi
    update_acme_cron ensure
}

cert_remaining_days() {
    local cert="$1" raw_end iso_end end_ts
    command -v openssl >/dev/null 2>&1 || return 1
    raw_end=$(openssl x509 -in "$cert" -noout -enddate 2>/dev/null | cut -d= -f2)
    [ -n "$raw_end" ] || return 1
    end_ts=$(date -d "$raw_end" +%s 2>/dev/null) || end_ts=""
    if [ -z "$end_ts" ]; then
        iso_end=$(printf '%s\n' "$raw_end" | awk '
            BEGIN {
                m["Jan"]="01"; m["Feb"]="02"; m["Mar"]="03"; m["Apr"]="04";
                m["May"]="05"; m["Jun"]="06"; m["Jul"]="07"; m["Aug"]="08";
                m["Sep"]="09"; m["Oct"]="10"; m["Nov"]="11"; m["Dec"]="12";
            }
            {
                if ($1 in m) printf "%04d-%s-%02d %s", $4, m[$1], $2, $3
            }')
        [ -n "$iso_end" ] && end_ts=$(date -u -d "$iso_end" +%s 2>/dev/null)
    fi
    [ -n "$end_ts" ] || return 1
    printf '%d\n' $(( (end_ts - $(date +%s)) / 86400 ))
}

cert_matches_host() {
    local result
    # OpenSSL 3.0 can return 0 for a mismatch; inspect the explicit match result.
    result=$(LC_ALL=C openssl x509 -in "$1" -noout -checkhost "$2" 2>&1) || return 1
    [[ "$result" == *'does match certificate'* ]]
}

apply_real_cert() {
    export LE_WORKING_DIR="$ACME_HOME"
    local NEW_DOMAIN
    NEW_DOMAIN=$(get_domain "请输入解析到本机的域名" "") || return 1
    ensure_acme_installed || return 1

    local reuse=0
    local had_prior=0
    if [ -f "$ACME_HOME/acme.sh" ]; then
        local dconf
        dconf=$("$ACME_HOME/acme.sh" --info -d "${NEW_DOMAIN}" 2>/dev/null | sed -n 's/^DOMAIN_CONF=//p')
        local exist_cer=""
        if [ -n "$dconf" ]; then
            local ddir="${dconf%/*}"
            for c in "$ddir/fullchain.cer" "$ddir/${NEW_DOMAIN}.cer"; do
                [ -s "$c" ] && { exist_cer="$c"; break; }
            done
        fi
        [ -n "$exist_cer" ] && had_prior=1
        if [ -n "$exist_cer" ]; then
            local left_days=""
            left_days=$(cert_remaining_days "$exist_cer") || left_days=""
            if { [ -n "$left_days" ] && [ "$left_days" -gt 7 ]; } ||
               { [ -z "$left_days" ] && openssl x509 -in "$exist_cer" -noout -checkend 604800 >/dev/null 2>&1; }; then
                echo -e "\n${GREEN}检测到 ${NEW_DOMAIN} 已有有效证书，剩余 ${left_days:-大于7} 天。${PLAIN}"
                echo -e "${YELLOW}[提示] Let's Encrypt 对同一域名限制 168 小时内最多签发 5 次，建议直接复用。${PLAIN}"
                ask "是否复用现有证书？(y/n) [默认: y]: " ru
                [[ "${ru:-y}" == "y" || "${ru:-y}" == "Y" ]] && reuse=1
            fi
        fi
    fi

    if [ "$reuse" -eq 0 ]; then
        echo -e "\n请选择验证方式:"
        echo -e " 1) 80端口独立申请 - 需确保服务器80端口开放且未被占用"
        echo -e " 2) Cloudflare DNS API - 推荐，适合各类环境"
        local v_mode
        while true; do
            ask "请选择 [1-2]: " v_mode
            if [[ "$v_mode" == "1" || "$v_mode" == "2" ]]; then break; fi
        done

        "$ACME_HOME/acme.sh" --set-default-ca --server letsencrypt >/dev/null 2>&1 || return 1

        if [ "$v_mode" == "1" ]; then
            if ! confirm_http01_ready; then
                return 1
            fi
            local issue_ok=1
            if ! "$ACME_HOME/acme.sh" --issue -d "${NEW_DOMAIN}" --standalone --force; then
                issue_ok=0
            fi
            if [ "$issue_ok" -eq 0 ]; then
                echo -e "${RED}[错误] 申请失败！请检查域名解析和 80 端口是否连通。${PLAIN}"
                return 1
            fi
        else
            if [ -n "${CF_Token:-}" ]; then
                CF_Token="$CF_Token" "$ACME_HOME/acme.sh" --issue --dns dns_cf -d "$NEW_DOMAIN" --force || return 1
            else
            local NEW_CF_Key=""
            while true; do
                ask "请输入 Cloudflare Global API Key: " NEW_CF_Key
                if [[ "$NEW_CF_Key" =~ ^[A-Za-z0-9]+$ ]]; then break; fi
                echo -e "${RED}[错误] 错误：API Key 格式不正确！${PLAIN}" >&2
                [ "$NON_INTERACTIVE" = 0 ] || return 1
            done

            local NEW_CF_Email=""
            while true; do
                ask "请输入 Cloudflare 邮箱: " NEW_CF_Email
                if [[ "$NEW_CF_Email" =~ ^[^@]+@[^@]+\.[^@]+$ ]]; then break; fi
                echo -e "${RED}[错误] 错误：邮箱格式不正确，请重新输入！${PLAIN}" >&2
                [ "$NON_INTERACTIVE" = 0 ] || return 1
            done

            if ! CF_Key="${NEW_CF_Key}" CF_Email="${NEW_CF_Email}" "$ACME_HOME/acme.sh" --issue --dns dns_cf -d "${NEW_DOMAIN}" --force; then
                echo -e "${RED}[错误] 申请失败！请检查 CF API 是否正确，或该域名已达 Let's Encrypt 签发频率上限。${PLAIN}"
                return 1
            fi
            fi
        fi
    fi

    deploy_real_cert "$NEW_DOMAIN" "$had_prior" || return 1
    echo -e "${GREEN}[完成] 域名证书申请并安装完成！${PLAIN}"
    return 0
}

deploy_real_cert() {
    local domain="$1" had_prior="$2"
    [[ "$domain" =~ ^[A-Za-z0-9.-]+$ && "$domain" != .* && "$domain" != *..* ]] || return 1
    (
        umask 077
        local stage changed=0 completed=0 active=0 reload target i conf name owned line
        local -a targets=() retired_domains=() retired_ecc=()
        stage=$(mktemp -d "$CERT_DIR/.real-deploy.XXXXXX") || exit 1
        targets=("$CERT_DIR/real.cer" "$CERT_DIR/real.key" "$SECRETS_FILE"
                 "$ACME_HOME/$domain/$domain.conf"
                 "$ACME_HOME/${domain}_ecc/$domain.conf")
        # Older domains must not renew back into the one shared live certificate.
        # Only retire records explicitly deploying to onebox's shared paths.
        for conf in "$ACME_HOME"/*/*.conf; do
            [ -f "$conf" ] || continue
            name="${conf##*/}"; name="${name%.conf}"
            [ "$name" != "$domain" ] || continue
            valid_host "$name" || continue
            owned=0
            while IFS= read -r line; do
                case "$line" in
                    "Le_RealFullChainPath='$CERT_DIR/real.cer'"|"Le_RealKeyPath='$CERT_DIR/real.key'") owned=1 ;;
                esac
            done < "$conf"
            [ "$owned" = 1 ] || continue
            case "$conf" in
                "$ACME_HOME/$name/$name.conf") retired_ecc+=(0) ;;
                "$ACME_HOME/${name}_ecc/$name.conf") retired_ecc+=(1) ;;
                *) continue ;;
            esac
            retired_domains+=("$name")
            targets+=("$conf" "$conf.removed")
        done
        if [ "$SERVICE_MANAGER" = openrc ]; then
            rc-service onebox status >/dev/null 2>&1 && active=1
            reload="if [ -e /etc/init.d/onebox ] && rc-service onebox status >/dev/null 2>&1; then rc-service onebox restart >/dev/null 2>&1; fi"
        else
            systemctl is-active --quiet onebox 2>/dev/null && active=1
            reload="if systemctl is-active --quiet onebox 2>/dev/null; then systemctl restart onebox >/dev/null 2>&1; fi"
        fi
        real_restore_one() {
            local index="$1" path="$2" tmp
            if [ -f "$stage/$index.absent" ]; then rm -f -- "$path"; return $?; fi
            tmp=$(mktemp "${path}.restore.XXXXXX") || return 1
            if cp -p "$stage/$index" "$tmp" && mv -f "$tmp" "$path"; then return 0; fi
            rm -f "$tmp"; return 1
        }
        real_finish() {
            local rc=$? failed=0 j
            trap - EXIT
            trap '' HUP INT TERM
            if [ "$changed" = 1 ] && [ "$completed" = 0 ]; then
                for j in "${!targets[@]}"; do real_restore_one "$j" "${targets[$j]}" || failed=1; done
                if [ "$failed" = 0 ]; then
                    if [ "$active" = 1 ]; then
                        if [ "$SERVICE_MANAGER" = openrc ]; then rc-service onebox restart || failed=1
                        else systemctl restart onebox || failed=1; fi
                    else
                        stop_sing_box_if_present || failed=1
                    fi
                fi
            fi
            if [ "$failed" != 0 ]; then
                printf '域名证书恢复失败，备份保留: %s\n' "$stage" >&2
                exit 1
            fi
            rm -rf -- "$stage"
            exit "$rc"
        }
        trap real_finish EXIT
        trap 'exit 129' HUP
        trap 'exit 130' INT
        trap 'exit 143' TERM
        for i in "${!targets[@]}"; do
            target="${targets[$i]}"
            [ ! -L "$target" ] || exit 1
            if [ -e "$target" ]; then
                [ -f "$target" ] && cp -p "$target" "$stage/$i" || exit 1
            else touch "$stage/$i.absent" || exit 1; fi
        done
        changed=1
        if ! "$ACME_HOME/acme.sh" --installcert -d "$domain" \
            --fullchainpath "$CERT_DIR/real.cer" --keypath "$CERT_DIR/real.key" \
            --reloadcmd "$reload"; then
            echo -e "${RED}[错误] 证书部署命令失败，未完成安装。${PLAIN}" >&2
            exit 1
        fi
        openssl x509 -in "$CERT_DIR/real.cer" -noout -checkend 0 >/dev/null &&
        cert_matches_host "$CERT_DIR/real.cer" "$domain" &&
        openssl pkey -in "$CERT_DIR/real.key" -check -noout >/dev/null &&
        openssl x509 -in "$CERT_DIR/real.cer" -pubkey -noout > "$stage/cert.pub" &&
        openssl pkey -in "$CERT_DIR/real.key" -pubout > "$stage/key.pub" &&
        cmp -s "$stage/cert.pub" "$stage/key.pub" || exit 1
        chmod 644 "$CERT_DIR/real.cer" && chmod 600 "$CERT_DIR/real.key" || exit 1
        save_secret REAL_DOMAIN "$domain" || exit 1
        if [ "$had_prior" = 1 ]; then save_secret REAL_CERT_OWNED 0 || exit 1
        else save_secret REAL_CERT_OWNED 1 || exit 1; fi
        for i in "${!retired_domains[@]}"; do
            name="${retired_domains[i]}"
            if [ "${retired_ecc[i]}" = 1 ]; then
                "$ACME_HOME/acme.sh" --remove -d "$name" --ecc || exit 1
            else
                "$ACME_HOME/acme.sh" --remove -d "$name" || exit 1
            fi
        done
        completed=1
    )
}

certificate_common_name() {
    local cert="$1" subject
    CERT_COMMON_NAME=''
    command -v openssl >/dev/null 2>&1 || return 1
    subject=$(openssl x509 -in "$cert" -noout -subject -nameopt RFC2253 2>/dev/null) || return 1
    [[ "$subject" == *CN=* ]] || return 1
    subject="${subject#*CN=}"
    subject="${subject%%,*}"
    [ -n "$subject" ] || return 1
    CERT_COMMON_NAME="$subject"
}

generate_self_cert() {
    ensure_deps openssl || return 1
    load_secrets || { echo -e "${RED}[错误] 无法读取 OneBox 本地密钥文件。${PLAIN}" >&2; return 1; }
    local NEW_DOMAIN default_domain="${SELF_DOMAIN:-}"
    if [ -z "$default_domain" ] && [ -s "$CERT_DIR/self.cer" ] &&
       certificate_common_name "$CERT_DIR/self.cer"; then
        default_domain="$CERT_COMMON_NAME"
    fi
    [ -n "$default_domain" ] || default_domain="$DEFAULT_SELF_SNI"
    NEW_DOMAIN=$(get_domain "请输入伪装域名" "$default_domain") || return 1
    echo -e "${CYAN}[信息] 正在生成自签证书...${PLAIN}"
    (
        umask 077
        local stage changed=0 completed=0
        stage=$(mktemp -d "$CERT_DIR/.self-cert.XXXXXX") || exit 1
        cert_restore_one() {
            local name="$1" target="$2" tmp
            if [ -f "$stage/$name.absent" ]; then
                rm -f "$target"
            else
                tmp=$(mktemp "${target}.restore.XXXXXX") || return 1
                if cp -p "$stage/$name" "$tmp" && mv -f "$tmp" "$target"; then return 0; fi
                rm -f "$tmp"; return 1
            fi
        }
        cert_finish() {
            local rc=$? restore_failed=0
            trap - EXIT
            trap '' HUP INT TERM
            if [ "$changed" = 1 ] && [ "$completed" = 0 ]; then
                cert_restore_one old.cer "$CERT_DIR/self.cer" || restore_failed=1
                cert_restore_one old.key "$CERT_DIR/self.key" || restore_failed=1
                cert_restore_one old.secrets "$SECRETS_FILE" || restore_failed=1
            fi
            if [ "$restore_failed" = 1 ]; then
                printf '自签证书恢复失败，备份保留在 %s\n' "$stage" >&2
                exit 1
            fi
            rm -rf "$stage"
            exit "$rc"
        }
        trap cert_finish EXIT
        trap 'exit 129' HUP
        trap 'exit 130' INT
        trap 'exit 143' TERM
        cert_backup_one() {
            local source="$1" name="$2"
            [ ! -L "$source" ] || return 1
            if [ -e "$source" ]; then cp -p "$source" "$stage/$name"; else touch "$stage/$name.absent"; fi
        }
        cert_backup_one "$CERT_DIR/self.cer" old.cer &&
        cert_backup_one "$CERT_DIR/self.key" old.key &&
        cert_backup_one "$SECRETS_FILE" old.secrets || exit 1
        if ! openssl req -x509 -nodes -days 36500 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 \
            -keyout "$stage/new.key" -out "$stage/new.cer" -subj "/CN=${NEW_DOMAIN}" \
            -addext "subjectAltName=DNS:${NEW_DOMAIN}"; then
            echo -e "${RED}[错误] 生成自签证书失败！请查看上方报错信息。${PLAIN}" >&2
            exit 1
        fi
        openssl x509 -in "$stage/new.cer" -noout -checkend 0 >/dev/null &&
        openssl pkey -in "$stage/new.key" -check -noout >/dev/null &&
        openssl x509 -in "$stage/new.cer" -pubkey -noout > "$stage/cert.pub" &&
        openssl pkey -in "$stage/new.key" -pubout > "$stage/key.pub" &&
        cmp -s "$stage/cert.pub" "$stage/key.pub" || exit 1
        chmod 644 "$stage/new.cer" && chmod 600 "$stage/new.key" || exit 1
        changed=1
        mv -f "$stage/new.key" "$CERT_DIR/self.key" &&
        mv -f "$stage/new.cer" "$CERT_DIR/self.cer" &&
        save_secret SELF_DOMAIN "$NEW_DOMAIN" || exit 1
        completed=1
        echo -e "${GREEN}[完成] 自签证书生成完毕！${PLAIN}"
    )
}

cert_manage() {
    while true; do
        ui_clear
        echo -e "选择: 证书管理\n"
        echo -e " 1) 重新申请域名证书"
        echo -e " 2) 重新生成自签证书"
        echo -e " 3) 查看证书与自动续期状态"
        echo -e " 0) 返回\n"

        load_secrets
        local cert_idx
        ask "请选择 [0-3]: " cert_idx
        case "$cert_idx" in
            1) menu_action cert real; pause ;;
            2) menu_action cert self; pause ;;
            3)
                echo -e "\n------------- 域名证书 -------------"
                if [ -s "$CERT_DIR/real.cer" ]; then
                    echo -e "绑定的域名\t: ${GREEN}${REAL_DOMAIN}${PLAIN}"
                    echo -e "证书路径\t: ${GREEN}$CERT_DIR/real.cer${PLAIN}"
                    if crontab -l 2>/dev/null | grep -q "acme.sh"; then
                        echo -e "${YELLOW}[提示] 检测到 acme.sh 定时任务；尚未验证 cron 服务、此域名的续期记录及最近执行结果。${PLAIN}"
                    else
                        echo -e "${RED}[错误] 警告: 未发现自动续期任务！${PLAIN}"
                    fi
                else
                    echo -e "${YELLOW}[提示] 当前未安装域名证书。${PLAIN}"
                fi
                echo -e "\n------------- 自签证书 -------------"
                if [ -s "$CERT_DIR/self.cer" ]; then
                    echo -e "伪装域名\t: ${GREEN}${SELF_DOMAIN}${PLAIN}"
                    echo -e "证书路径\t: ${GREEN}$CERT_DIR/self.cer${PLAIN}"
                else
                    echo -e "${YELLOW}[提示] 当前未生成自签证书。${PLAIN}"
                fi
                echo -e "------------------------------------"
                pause
                ;;
            0) return ;;
            *) echo -e "${RED}[错误] 输入错误，请重新选择!${PLAIN}"; sleep 1 ;;
        esac
    done
}

prompt_cert_type() {
    echo -e "\n请选择该节点使用的证书类型:"
    echo -e " 1) 域名证书"
    echo -e " 2) 自签证书"
    local c_idx
    while true; do
        ask "请选择 [1-2]: " c_idx
        case "$c_idx" in
            1)
                if [ "$NON_INTERACTIVE" = 1 ] && [ -s "$CERT_DIR/real.cer" ] &&
                   ! cert_matches_host "$CERT_DIR/real.cer" "$CLI_DOMAIN"; then
                    printf '[错误] 当前真实证书与 --domain 不匹配；请先用 cert 命令更新共享证书。\n' >&2
                    return 1
                fi
                if [ ! -s "$CERT_DIR/real.cer" ] || [ ! -s "$CERT_DIR/real.key" ]; then
                    echo -e "${YELLOW}[提示] 未检测到有效域名证书，需要先申请...${PLAIN}"
                    if ! apply_real_cert; then return 1; fi
                fi
                SEL_CERT="$CERT_DIR/real.cer"
                SEL_KEY="$CERT_DIR/real.key"
                break ;;
            2)
                if [ "$NON_INTERACTIVE" = 1 ] && [ -n "$CLI_SNI" ] && [ -s "$CERT_DIR/self.cer" ] &&
                   ! cert_matches_host "$CERT_DIR/self.cer" "$CLI_SNI"; then
                    printf '[错误] 当前自签证书与 --sni 不匹配；请先用 cert 命令更新共享证书。\n' >&2
                    return 1
                fi
                if [ ! -s "$CERT_DIR/self.cer" ] || [ ! -s "$CERT_DIR/self.key" ]; then
                    echo -e "${YELLOW}[提示] 未检测到有效自签证书，需要先生成...${PLAIN}"
                    if ! generate_self_cert; then return 1; fi
                fi
                SEL_CERT="$CERT_DIR/self.cer"
                SEL_KEY="$CERT_DIR/self.key"
                break ;;
            *) echo -e "${RED}[错误] 输入错误！${PLAIN}" ;;
        esac
    done
    return 0
}

valid_tsubasa_version() {
    local version="${1#v}"
    [[ "$version" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?([.-][A-Za-z0-9.-]+)?$ ]] &&
        [ "${#version}" -le 40 ]
}

tsubasa_version_supported() {
    local version="${1#v}" major minor
    valid_tsubasa_version "$version" || return 1
    major="${version%%.*}"
    minor="${version#*.}"; minor="${minor%%.*}"; minor="${minor%%-*}"
    [[ "$major" =~ ^[0-9]+$ && "$minor" =~ ^[0-9]+$ ]] || return 1
    [ "$major" -gt 310 ] || { [ "$major" -eq 310 ] && [ "$minor" -ge 34 ]; }
}

valid_tsubasa_ports() {
    local start="$1" end="$2"
    [[ "$start" =~ ^[1-9][0-9]{0,4}$ && "$end" =~ ^[1-9][0-9]{0,4}$ ]] || return 1
    [ "$start" -le 65535 ] && [ "$end" -le 65535 ] && [ "$end" -ge "$start" ] || return 1
    [ $((end - start + 1)) -le 64 ]
}

valid_tun_addr() {
    local value="$1" v4="" v6="" cidr ip prefix
    case "$value" in
        *,*,*) return 1 ;;
        *,*) v4="${value%%,*}" v6="${value#*,}" ;;
        *) v4="$value" ;;
    esac
    cidr="$v4"
    [[ "$cidr" == */* ]] || return 1
    ip="${cidr%/*}" prefix="${cidr##*/}"
    [[ "$prefix" =~ ^[1-9][0-9]?$ ]] && [ "$prefix" -ge 8 ] && [ "$prefix" -le 29 ] || return 1
    valid_outbound_dns "$ip" || return 1
    [ -z "$v6" ] && return 0
    cidr="$v6"
    [[ "$cidr" == */* ]] || return 1
    ip="${cidr%/*}" prefix="${cidr##*/}"
    [[ "$prefix" =~ ^[1-9][0-9]{0,2}$ ]] && [ "$prefix" -le 128 ] || return 1
    valid_outbound_dns "$ip"
}

tsubasa_sni_allowed_host() {
    local host="${1,,}"
    valid_host "$host" || return 1
    case "$host" in
        cloudflare.com|*.cloudflare.com) return 1 ;;
    esac
    return 0
}

tsubasa_bin_version() {
    local output version
    [ -f "$TSUBASA_BIN" ] && [ ! -L "$TSUBASA_BIN" ] && [ -x "$TSUBASA_BIN" ] || return 1
    output=$("$TSUBASA_BIN" -version 2>/dev/null) || return 1
    version=$(printf '%s\n' "$output" | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?([.-][A-Za-z0-9.-]+)?' | head -n 1)
    valid_tsubasa_version "$version" || return 1
    printf '%s\n' "$version"
}

get_latest_tsubasa_version() {
    local body tag
    body=$(http_get "https://api.github.com/repos/AFK-in-RL/tsubasa/releases/latest") || return 1
    tag=$(jq -r '.tag_name // empty' <<< "$body" 2>/dev/null) || return 1
    tag="${tag#v}"
    valid_tsubasa_version "$tag" || return 1
    printf '%s\n' "$tag"
}

tsubasa_install_dependencies() {
    ensure_deps ip sysctl tar gzip || return 1
    if ! command -v iptables >/dev/null 2>&1 && ! command -v nft >/dev/null 2>&1; then
        ensure_deps iptables || return 1
    fi
}

tsubasa_preflight() {
    local tun_addr="$1" probe_error
    case "$SB_ARCH" in
        amd64|arm64) ;;
        *) printf '[错误] Tsubasa 官方发行包仅支持 x86_64/amd64 与 arm64/aarch64；当前架构为 %s。\n' "$ARCH" >&2; return 3 ;;
    esac
    [ -c /dev/net/tun ] && [ -r /dev/net/tun ] && [ -w /dev/net/tun ] || {
        printf '[错误] 缺少可用的 /dev/net/tun；LXC 需要设备映射并授予 CAP_NET_ADMIN/CAP_NET_RAW，普通无特权容器不能部署 Tsubasa。\n' >&2
        return 3
    }
    command -v ip >/dev/null 2>&1 && ip -4 route show default 2>/dev/null | grep -q . || {
        printf '[错误] 未找到 IPv4 默认路由；Tsubasa 网关节点需要一个可用的 WAN 出口。\n' >&2
        return 3
    }
    [ -e /proc/sys/net/ipv4/ip_forward ] && [ -w /proc/sys/net/ipv4/ip_forward ] || {
        printf '[错误] /proc/sys/net/ipv4/ip_forward 不可写；请为容器或主机允许调整转发开关。\n' >&2
        return 3
    }
    if ip link show tsub0 >/dev/null 2>&1; then
        printf '[错误] 已存在 TUN 接口 tsub0；请先确认并移除其他占用该接口的 Tsubasa 实例。\n' >&2
        return 1
    fi
    if ip link show tsubctlprobe >/dev/null 2>&1; then
        printf '[错误] 检测接口 tsubctlprobe 已存在，拒绝继续探测 TUN 权限。\n' >&2
        return 1
    fi
    if ! probe_error=$(ip tuntap add dev tsubctlprobe mode tun 2>&1); then
        printf '[错误] 当前环境拒绝创建 TUN（需要 CAP_NET_ADMIN 与可用 tun 设备）：%s\n' "$probe_error" >&2
        return 3
    fi
    TSUBASA_PROBE_IF=tsubctlprobe
    if ! ip link del tsubctlprobe >/dev/null 2>&1; then
        printf '[错误] TUN 权限探测后无法删除临时接口 tsubctlprobe，请手动检查。\n' >&2
        return 1
    fi
    TSUBASA_PROBE_IF=""
    if [[ "$tun_addr" == *,* ]] && ! command -v ip6tables >/dev/null 2>&1 && ! command -v nft >/dev/null 2>&1; then
        printf '[错误] 双栈 TUN 网关需要 ip6tables 或 nft。\n' >&2
        return 3
    fi
}

tsubasa_install_binary() {
    local wanted="${1:-$TSUBASA_DEFAULT_VERSION}" current="" arch stem d title digest actual newbin out
    [ "$wanted" != latest ] || wanted=$(get_latest_tsubasa_version) || {
        printf '[错误] 无法取得 Tsubasa 最新版本；请用 --tsubasa-version 指定版本。\n' >&2
        return 1
    }
    wanted="${wanted#v}"
    tsubasa_version_supported "$wanted" || {
        printf '[错误] Tsubasa 版本须为 310.34 或更新版本（OneBox 使用正式 -link 输出）：%s\n' "$wanted" >&2
        return 2
    }
    case "$SB_ARCH" in
        amd64|arm64) arch="$SB_ARCH" ;;
        *) printf '[错误] Tsubasa 官方发行包仅支持 amd64/arm64。\n' >&2; return 3 ;;
    esac
    current=$(tsubasa_bin_version 2>/dev/null || :)
    if [ "$current" = "$wanted" ]; then printf '%s\n' "$current"; return 0; fi
    if [ -e "$TSUBASA_BIN" ] && { [ -L "$TSUBASA_BIN" ] || [ ! -f "$TSUBASA_BIN" ]; }; then
        printf '[错误] Tsubasa 二进制路径被非普通文件占用：%s\n' "$TSUBASA_BIN" >&2
        return 1
    fi
    mkdir -p /usr/local/lib/onebox || return 1
    d=$(mktemp -d /usr/local/lib/onebox/.tsubasa-download.XXXXXX) || return 1
    SB_OWNED_TEMP_DIRS+=("$d")
    stem="tsubasa-${wanted}-linux-${arch}"
    run_step "下载 Tsubasa ${wanted} (${arch})" fetch_url \
        "https://github.com/AFK-in-RL/tsubasa/releases/download/v${wanted}/${stem}.tar.gz" \
        "$d/archive.tar.gz" || return 1
    if ! http_get "https://api.github.com/repos/AFK-in-RL/tsubasa/releases/tags/v${wanted}" > "$d/release.json"; then
        printf '[错误] 无法读取 Tsubasa 发行摘要，拒绝安装。\n' >&2
        return 1
    fi
    digest=$(jq -r --arg name "${stem}.tar.gz" '.assets[]? | select(.name == $name) | .digest // empty' "$d/release.json") || return 1
    [[ "$digest" =~ ^sha256:([0-9a-f]{64})$ ]] || {
        printf '[错误] Tsubasa 发行资产没有可验证的 SHA-256 摘要。\n' >&2
        return 1
    }
    digest="${BASH_REMATCH[1]}"
    actual=$(sha256sum "$d/archive.tar.gz") || return 1
    [ "${actual%% *}" = "$digest" ] || { printf '[错误] Tsubasa 下载包 SHA-256 校验失败。\n' >&2; return 1; }
    mkdir "$d/extract" || return 1
    run_step '解压 Tsubasa' tar -xzf "$d/archive.tar.gz" -C "$d/extract" "${stem}/tsubasa-tun" || return 1
    newbin="$d/extract/$stem/tsubasa-tun"
    [ -f "$newbin" ] && [ ! -L "$newbin" ] || { printf '[错误] Tsubasa 发行包未包含预期的 tsubasa-tun。\n' >&2; return 1; }
    chmod 755 "$newbin" && chown 0:0 "$newbin" || return 1
    out=$("$newbin" -version 2>&1) || { printf '[错误] 下载的 tsubasa-tun 无法运行。\n' >&2; return 1; }
    case "$out" in *"$wanted"*) ;; *) printf '[错误] Tsubasa 二进制版本与目标 %s 不一致。\n' "$wanted" >&2; return 1 ;; esac
    run_step "安装 Tsubasa ${wanted}" mv -f "$newbin" "$TSUBASA_BIN" || return 1
    tsubasa_bin_version
}

toml_quote() {
    jq -rn --arg value "$1" '$value | @json'
}

tsubasa_validate_config() {
    local file="$1" address="${2:-127.0.0.1}" output
    [ -f "$TSUBASA_BIN" ] && [ ! -L "$TSUBASA_BIN" ] && [ -x "$TSUBASA_BIN" ] || {
        printf '[错误] 缺少可执行的 Tsubasa 程序：%s\n' "$TSUBASA_BIN" >&2
        return 1
    }
    output=$("$TSUBASA_BIN" -config "$file" -link "$address" 2>&1) || {
        printf '[错误] Tsubasa 配置校验失败：%s\n' "$output" >&2
        return 1
    }
    case "$output" in tsubasa://*) ;; *) printf '[错误] Tsubasa 配置未生成有效分享链接。\n' >&2; return 1 ;; esac
}

tsubasa_render_config() {
    local target="$1" state="$2" password="$3"
    local port end_port transport look sni tun_addr listen look_site
    IFS=$'\t' read -r port end_port transport look sni tun_addr < <(
        jq -r '.node | [.port,.end_port,.transport,.look,(.sni // "-"),.tun_addr] | @tsv' <<< "$state"
    ) || return 1
    [ "$sni" != - ] || sni=""
    listen=":$port"
    [ "$end_port" = "$port" ] || listen=":$port-$end_port"
    {
        printf '# Managed by OneBox tsubasa v1\n'
        printf 'mode = "server"\n'
        printf 'listen = %s\n' "$(toml_quote "$listen")"
        printf 'tun-addr = %s\n' "$(toml_quote "$tun_addr")"
        printf 'gateway = true\n'
        printf 'multi = true\n'
        printf 'streams = true\n'
        printf 'fec = true\n'
        printf 'transport = %s\n' "$(toml_quote "$transport")"
        if [ "$look" = quic ]; then
            look_site="$sni:443"
            printf 'look = "quic"\n'
            printf 'look-site = %s\n' "$(toml_quote "$look_site")"
        else
            printf 'obfs = true\n'
            printf 'obfs-prefix = "none"\n'
        fi
        printf 'password = %s\n' "$(toml_quote "$password")"
    } > "$target" || return 1
    chmod 600 "$target"
}

tsubasa_build_state() {
    jq -cn \
        --arg tag "$1" --argjson port "$2" --argjson end_port "$3" \
        --arg transport "$4" --arg look "$5" --arg sni "$6" \
        --arg tun_addr "$7" --arg version "$8" '
        {schema:1,node:{
          tag:$tag,port:$port,end_port:$end_port,transport:$transport,look:$look,
          sni:(if $look == "quic" then $sni else null end),tun_addr:$tun_addr,version:$version
        }}'
}

tsubasa_validate_state_json() {
    local state="$1" tun_addr version
    jq -ce '
      select(type == "object" and .schema == 1 and (.node | type) == "object") |
      .node as $node |
      select($node.tag | type == "string" and test("^[A-Za-z0-9_-]{1,128}$")) |
      select($node.port | type == "number" and floor == . and . >= 1 and . <= 65535) |
      select($node.end_port | type == "number" and floor == . and . >= $node.port and . <= 65535) |
      select($node.end_port - $node.port + 1 <= 64) |
      select($node.transport == "udp" or $node.transport == "auto") |
      select($node.look == "quic" or $node.look == "off") |
      select($node.look != "quic" or ($node.sni | type == "string" and length > 0 and length <= 253)) |
      select($node.tun_addr | type == "string" and length > 0 and length <= 100) |
      select($node.version | type == "string" and length > 0 and length <= 40) |
      {schema:1,node:{
        tag:$node.tag,port:$node.port,end_port:$node.end_port,
        transport:$node.transport,look:$node.look,
        sni:(if $node.look == "quic" then $node.sni else null end),
        tun_addr:$node.tun_addr,version:$node.version
      }}
    ' <<< "$state" >/dev/null || return 1
    tun_addr=$(jq -r '.node.tun_addr // empty' <<< "$state") || return 1
    version=$(jq -r '.node.version // empty' <<< "$state") || return 1
    valid_tun_addr "$tun_addr" && tsubasa_version_supported "$version"
}

tsubasa_load_state() {
    TSUBASA_STATE='{}'
    [ -e "$TSUBASA_STATE_FILE" ] || [ -L "$TSUBASA_STATE_FILE" ] || return 0
    [ -f "$TSUBASA_STATE_FILE" ] && [ ! -L "$TSUBASA_STATE_FILE" ] || {
        printf '[错误] Tsubasa 状态文件路径异常：%s\n' "$TSUBASA_STATE_FILE" >&2
        return 1
    }
    TSUBASA_STATE=$(jq -ce '
      select(type == "object" and .schema == 1 and (.node | type) == "object") |
      .node as $node |
      ($node.end_port // $node.port) as $end |
      select($node.tag | type == "string" and test("^[A-Za-z0-9_-]{1,128}$")) |
      select($node.port | type == "number" and floor == . and . >= 1 and . <= 65535) |
      select($end | type == "number" and floor == . and . >= $node.port and . <= 65535) |
      select($end - $node.port + 1 <= 64) |
      select($node.transport == "udp" or $node.transport == "auto") |
      select($node.look == "quic" or $node.look == "off") |
      select($node.look != "quic" or ($node.sni | type == "string" and length > 0 and length <= 253)) |
      select($node.tun_addr | type == "string" and length > 0 and length <= 100) |
      select($node.version | type == "string" and length > 0 and length <= 40) |
      {schema:1,node:{
        tag:$node.tag,port:$node.port,end_port:$end,
        transport:$node.transport,look:$node.look,
        sni:(if $node.look == "quic" then $node.sni else null end),
        tun_addr:$node.tun_addr,version:$node.version
      }}
    ' "$TSUBASA_STATE_FILE") || {
        printf '[错误] Tsubasa 状态文件损坏，拒绝修改：%s\n' "$TSUBASA_STATE_FILE" >&2
        return 1
    }
    tsubasa_validate_state_json "$TSUBASA_STATE" || {
        printf '[错误] Tsubasa 状态文件包含无效配置。\n' >&2
        return 1
    }
}

tsubasa_state_present() {
    [ -f "$TSUBASA_STATE_FILE" ] && [ ! -L "$TSUBASA_STATE_FILE" ]
}

tsubasa_state_tag() {
    tsubasa_load_state || return 1
    jq -r '.node.tag // empty' <<< "$TSUBASA_STATE"
}

tsubasa_is_tag() {
    local tag
    tsubasa_state_present || return 1
    tag=$(tsubasa_state_tag) || return 1
    [ -n "$tag" ] && [ "$tag" = "$1" ]
}

tsubasa_write_state() {
    local state="$1" tmp
    tsubasa_validate_state_json "$state" || return 1
    tmp=$(mktemp "${TSUBASA_STATE_FILE}.tmp.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$tmp")
    if printf '%s\n' "$state" > "$tmp" && chmod 600 "$tmp" && mv -f "$tmp" "$TSUBASA_STATE_FILE"; then
        TSUBASA_STATE="$state"
        return 0
    fi
    rm -f "$tmp"
    return 1
}

tsubasa_check_port_range() {
    local start="$1" end="$2" self="${3:-}" p
    valid_tsubasa_ports "$start" "$end" || return 1
    for ((p=start; p<=end; p++)); do
        if check_port "$p" udp "$self"; then
            printf '[错误] UDP 端口 %s 已被占用或保留。\n' "$p" >&2
            return 1
        fi
    done
    return 0
}

tsubasa_check_edited_port_range() {
    local new_start="$1" new_end="$2" old_start="$3" old_end="$4" tag="$5" p
    valid_tsubasa_ports "$new_start" "$new_end" || return 1
    for ((p=new_start; p<=new_end; p++)); do
        if check_port_in_config "$p" udp "$tag"; then
            printf '[错误] UDP 端口 %s 已被其他节点或端口跳跃范围占用。\n' "$p" >&2
            return 1
        fi
        if { [ "$p" -lt "$old_start" ] || [ "$p" -gt "$old_end" ]; } && check_port "$p" udp "$tag"; then
            printf '[错误] UDP 端口 %s 已被其他进程占用。\n' "$p" >&2
            return 1
        fi
    done
    return 0
}

tsubasa_service_unit_path() {
    if [ "$SERVICE_MANAGER" = openrc ]; then printf '/etc/init.d/%s\n' "$TSUBASA_SERVICE"
    else printf '/etc/systemd/system/%s.service\n' "$TSUBASA_SERVICE"; fi
}

tsubasa_write_service() {
    local tag="$1" unit tmp
    unit=$(tsubasa_service_unit_path) || return 1
    mkdir -p "${unit%/*}" || return 1
    if [ -e "$unit" ] || [ -L "$unit" ]; then
        [ ! -L "$unit" ] && [ -f "$unit" ] && grep -q '^# Managed by OneBox tsubasa v1$' "$unit" || {
            printf '[错误] 服务文件路径已被其他程序占用：%s\n' "$unit" >&2
            return 1
        }
    fi
    tmp=$(mktemp "${unit}.tmp.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$tmp")
    if [ "$SERVICE_MANAGER" = openrc ]; then
        cat > "$tmp" <<EOF || { rm -f "$tmp"; return 1; }
#!/sbin/openrc-run
# Managed by OneBox tsubasa v1
name="$TSUBASA_SERVICE"
description="OneBox Tsubasa node $tag"
command="$TSUBASA_BIN"
command_args="-config $TSUBASA_CONFIG_FILE"
command_background=true
pidfile="/var/run/$TSUBASA_SERVICE.pid"
rc_ulimit="-n 1048576"
depend() { need net; }
EOF
        chmod 755 "$tmp"
    else
        cat > "$tmp" <<EOF || { rm -f "$tmp"; return 1; }
# Managed by OneBox tsubasa v1
[Unit]
Description=OneBox Tsubasa node $tag
Documentation=https://github.com/AFK-in-RL/tsubasa
After=network-online.target
Wants=network-online.target

[Service]
Type=exec
ExecStart=$TSUBASA_BIN -config $TSUBASA_CONFIG_FILE
Restart=on-failure
RestartSec=5s
KillSignal=SIGTERM
TimeoutStopSec=20s
LimitNOFILE=1048576
AmbientCapabilities=CAP_NET_ADMIN CAP_NET_RAW CAP_NET_BIND_SERVICE
CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_RAW CAP_NET_BIND_SERVICE
DeviceAllow=/dev/net/tun rw
NoNewPrivileges=yes
ProtectHome=yes
ProtectControlGroups=yes
RestrictNamespaces=yes
LockPersonality=yes

[Install]
WantedBy=multi-user.target
EOF
        chmod 644 "$tmp"
    fi
    mv -f "$tmp" "$unit" || { rm -f "$tmp"; return 1; }
    [ "$SERVICE_MANAGER" = openrc ] || systemctl daemon-reload
}

tsubasa_wait_ready() {
    local state="$1" deadline=$((SECONDS+10)) start end pid="" state_now sockets line p found missing props
    IFS=$'\t' read -r start end < <(jq -r '.node | [.port,.end_port] | @tsv' <<< "$state")
    sockets=$(mktemp "${TMPDIR:-/tmp}/onebox-tsubasa-ready.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$sockets")
    while :; do
        state_now=$(managed_service_state "$TSUBASA_SERVICE" 2>/dev/null) || state_now=unknown
        pid=""
        if [ "$state_now" = active ]; then
            if [ "$SERVICE_MANAGER" = openrc ]; then
                [ ! -r "/var/run/$TSUBASA_SERVICE.pid" ] || IFS= read -r pid < "/var/run/$TSUBASA_SERVICE.pid"
            else
                props=$(systemctl show "$TSUBASA_SERVICE" -p MainPID --value 2>/dev/null) || props=""
                pid="$props"
            fi
        fi
        if [ "$state_now" = active ] && [[ "$pid" =~ ^[1-9][0-9]*$ ]] &&
           ss -H -lunp > "$sockets" 2>/dev/null && ip link show tsub0 >/dev/null 2>&1; then
            missing=""
            for ((p=start; p<=end; p++)); do
                found=0
                while IFS= read -r line; do
                    if [[ "$line" == *":$p "* && "$line" == *"pid=$pid,"* ]]; then found=1; break; fi
                done < "$sockets"
                [ "$found" = 1 ] || missing+=" $p/udp"
            done
            if [ -z "$missing" ]; then
                rm -f "$sockets"
                return 0
            fi
        fi
        [ "$SECONDS" -lt "$deadline" ] || break
        sleep 1
    done
    printf '[错误] Tsubasa 在 10 秒内未就绪（服务=%s，未确认:%s）。\n' "${state_now:-未知}" "${missing:- 进程/TUN}" >&2
    if [ "$SERVICE_MANAGER" = systemd ]; then
        printf '[提示] 查看日志：journalctl -u %s.service --no-pager -n 50\n' "$TSUBASA_SERVICE" >&2
    fi
    rm -f "$sockets"
    return 1
}

tsubasa_restart_service() {
    local tag
    tsubasa_load_state || return 1
    [ -s "$TSUBASA_CONFIG_FILE" ] && [ ! -L "$TSUBASA_CONFIG_FILE" ] || {
        printf '[错误] Tsubasa 配置缺失或路径异常：%s\n' "$TSUBASA_CONFIG_FILE" >&2
        return 1
    }
    tsubasa_validate_config "$TSUBASA_CONFIG_FILE" 127.0.0.1 || return 1
    tag=$(jq -r '.node.tag' <<< "$TSUBASA_STATE") || return 1
    tsubasa_write_service "$tag" || return 1
    if [ "$SERVICE_MANAGER" = openrc ]; then
        rc-update add "$TSUBASA_SERVICE" default >/dev/null 2>&1 || return 1
        rc-service "$TSUBASA_SERVICE" restart || return 1
    else
        systemctl enable "$TSUBASA_SERVICE" >/dev/null 2>&1 || return 1
        systemctl restart "$TSUBASA_SERVICE" || return 1
    fi
    tsubasa_wait_ready "$TSUBASA_STATE"
}

tsubasa_stop_runtime() {
    local rc=0
    if [ "$SERVICE_MANAGER" = openrc ]; then
        [ -e "/etc/init.d/$TSUBASA_SERVICE" ] || return 0
        rc-service "$TSUBASA_SERVICE" status >/dev/null 2>&1 || rc=$?
        case "$rc" in 0) rc-service "$TSUBASA_SERVICE" stop || return 1 ;; 3) ;; *) return 1 ;; esac
    else
        [ "$(systemctl show "$TSUBASA_SERVICE" -p LoadState --value 2>/dev/null)" = loaded ] || return 0
        systemctl stop "$TSUBASA_SERVICE" || return 1
    fi
}

tsubasa_remove_service() {
    local unit state
    unit=$(tsubasa_service_unit_path) || return 1
    tsubasa_stop_runtime || return 1
    if [ "$SERVICE_MANAGER" = openrc ]; then
        if [ -e "/etc/runlevels/default/$TSUBASA_SERVICE" ] || [ -L "/etc/runlevels/default/$TSUBASA_SERVICE" ]; then
            rc-update del "$TSUBASA_SERVICE" default || return 1
        fi
    else
        systemctl disable "$TSUBASA_SERVICE" >/dev/null 2>&1 || {
            state=$(systemctl show "$TSUBASA_SERVICE" -p UnitFileState --value 2>/dev/null) || state=""
            [ "$state" = disabled ] || [ "$state" = "" ] || return 1
        }
    fi
    if [ -e "$unit" ] || [ -L "$unit" ]; then
        [ ! -L "$unit" ] && [ -f "$unit" ] && grep -q '^# Managed by OneBox tsubasa v1$' "$unit" || return 1
        rm -f -- "$unit" || return 1
    fi
    [ "$SERVICE_MANAGER" = openrc ] || systemctl daemon-reload || return 1
    rm -f -- "/var/run/$TSUBASA_SERVICE.pid"
}

build_tsubasa_link() {
    local tag="$1" address="$2" link
    tsubasa_load_state || return 1
    [ "$(jq -r '.node.tag' <<< "$TSUBASA_STATE")" = "$tag" ] || return 1
    [ -n "$address" ] || { printf '[错误] 缺少 Tsubasa 连接地址。\n' >&2; return 1; }
    [ -f "$TSUBASA_CONFIG_FILE" ] && [ ! -L "$TSUBASA_CONFIG_FILE" ] || return 1
    link=$("$TSUBASA_BIN" -config "$TSUBASA_CONFIG_FILE" -link "$address" 2>/dev/null) || return 1
    case "$link" in
        tsubasa://*)
            link="${link%%#*}#$tag"
            printf '%s\n' "$link" ;;
        *) return 1 ;;
    esac
}

print_tsubasa_detail() {
    local tag="$1" address="${CLI_ADDRESS:-}" port end_port transport look sni tun_addr version link
    local -a fields=()
    tsubasa_load_state || return 1
    mapfile -t fields < <(
        jq -r '.node | [.port,.end_port,.transport,.look,(.sni // ""),.tun_addr,.version] | .[]' <<< "$TSUBASA_STATE"
    )
    [ "${#fields[@]}" = 7 ] || return 1
    port="${fields[0]}" end_port="${fields[1]}" transport="${fields[2]}" look="${fields[3]}"
    sni="${fields[4]}" tun_addr="${fields[5]}" version="${fields[6]}"
    if [ -z "$address" ]; then
        IP_LOOKUP_SKIPPED=0
        get_ip || :
        address="$GLOBAL_IP"
    fi
    echo -e "\n-------------- ${YELLOW}$tag${PLAIN} -------------"
    printf '协议 (protocol)\t\t\t= tsubasa\n'
    printf '客户端 (client)\t\t\t= yamabiko %s\n' "$version"
    printf '地址 (address)\t\t\t= %s\n' "${address:-<获取公网IP失败>}"
    if [ "$end_port" = "$port" ]; then
        printf '端口 (port)\t\t\t= %s/UDP\n' "$port"
    else
        printf '端口范围 (ports)\t\t= %s-%s/UDP（自动多端口寻路）\n' "$port" "$end_port"
    fi
    printf '传输 (transport)\t\t= %s\n' "$transport"
    printf '伪装 (look)\t\t\t= %s\n' "$look"
    [ "$look" != quic ] || printf '伪装域名 (sni)\t\t= %s\n' "$sni"
    printf 'TUN 网关地址\t\t\t= %s\n' "$tun_addr"
    printf 'TCP streams / FEC / 网关\t= 已启用\n'
    echo -e "------------- 链接 (URL) -------------"
    if [ -n "$address" ]; then
        if link=$(build_tsubasa_link "$tag" "$address"); then
            printf '%s\n' "$link"
        else
            printf '[错误] 生成 Tsubasa 链接失败，请执行 onebox links --tag %s --address ADDRESS。\n' "$tag" >&2
        fi
    else
        printf '[提示] 未取得公网地址，请用 onebox links --tag %s --address ADDRESS。\n' "$tag"
    fi
}

tsubasa_install_node() {
    local port="$1" tag="$2" end_port="$3" transport="$4" look="$5" sni="$6"
    local tun_addr="$7" wanted_version="$8" password="$9"
    local state candidate installed_version
    tsubasa_load_state || return 1
    tsubasa_state_present && {
        printf '[错误] 当前主机已有一个受管 Tsubasa 节点；请先修改或删除现有节点。\n' >&2
        return 1
    }
    valid_tsubasa_ports "$port" "$end_port" || { printf '[错误] 端口范围最多 64 个端口，且起点不得大于终点。\n' >&2; return 2; }
    valid_tun_addr "$tun_addr" || { printf '[错误] TUN 地址格式无效：%s\n' "$tun_addr" >&2; return 2; }
    case "$transport" in udp|auto) ;; *) printf '[错误] Tsubasa 传输只能是 udp 或 auto。\n' >&2; return 2 ;; esac
    case "$look" in quic|off) ;; *) printf '[错误] Tsubasa 伪装只能是 quic 或 off。\n' >&2; return 2 ;; esac
    [ "$look" != quic ] || tsubasa_sni_allowed_host "$sni" || {
        printf '[错误] Tsubasa QUIC 伪装域名无效或禁止使用 cloudflare.com：%s\n' "$sni" >&2
        return 2
    }
    tsubasa_version_supported "$wanted_version" || { printf '[错误] Tsubasa 版本须为 310.34 或更新版本：%s\n' "$wanted_version" >&2; return 2; }
    [[ "$password" != *$'\n'* && "$password" != *$'\r'* && "$password" != *"'"* && "$password" =~ [^[:space:]] ]] || {
        printf '[错误] Tsubasa 密码不能包含换行或单引号，且不能全为空白。\n' >&2
        return 2
    }
    tsubasa_check_port_range "$port" "$end_port" || return 1
    tsubasa_install_dependencies || return 1
    tsubasa_preflight "$tun_addr" || return $?
    installed_version=$(tsubasa_install_binary "$wanted_version") || return 1
    state=$(tsubasa_build_state "$tag" "$port" "$end_port" "$transport" "$look" "$sni" "$tun_addr" "$installed_version") || return 1
    tsubasa_validate_state_json "$state" || { printf '[错误] Tsubasa 节点参数无效。\n' >&2; return 2; }
    candidate=$(mktemp "$CONFIG_DIR/.tsubasa-config.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$candidate")
    tsubasa_render_config "$candidate" "$state" "$password" || { rm -f "$candidate"; return 1; }
    tsubasa_validate_config "$candidate" 127.0.0.1 || { rm -f "$candidate"; return 1; }
    backup_config || { rm -f "$candidate"; return 1; }
    CONFIG_TX_TSUBASA_CHANGED=1
    save_secret TSUBASA_PASSWORD "$password" || { rm -f "$candidate"; restore_config_and_service || return 1; return 1; }
    if ! tsubasa_write_state "$state" || ! mv -f "$candidate" "$TSUBASA_CONFIG_FILE"; then
        rm -f "$candidate"
        restore_config_and_service || return 1
        return 1
    fi
    if ! tsubasa_restart_service; then
        printf '[错误] Tsubasa 服务启动失败，正在恢复原有状态。\n' >&2
        restore_config_and_service || return 1
        return 1
    fi
    commit_config || return 1
    printf '[完成] Tsubasa 节点 %s 已创建。\n' "$tag"
}

add_tsubasa_config() {
    local DEF_PORT="$TSUBASA_DEFAULT_PORT" PORT="" input_tag DEF_TAG HOST_NAME raw_hostname
    local transport="${CLI_TRANSPORT:-udp}" look="${CLI_LOOK:-quic}" sni="${CLI_SNI:-}"
    local tun_addr="${CLI_TUN_ADDR:-$TSUBASA_DEFAULT_TUN_ADDR}" wanted_version="${CLI_TSUBASA_VERSION:-$TSUBASA_DEFAULT_VERSION}"
    local end_port="" advanced
    tsubasa_load_state || return 1
    tsubasa_state_present && {
        printf '[错误] 当前主机已有一个受管 Tsubasa 节点；请先修改或删除现有节点。\n' >&2
        return 1
    }
    if [ -n "${CLI_PORT:-}" ] && [ "$NON_INTERACTIVE" = 1 ]; then DEF_PORT="$CLI_PORT"; fi
    while true; do
        ask "请输入 Tsubasa UDP 监听端口 [默认: $DEF_PORT]: " PORT
        PORT=${PORT:-$DEF_PORT}
        if ! [[ "$PORT" =~ ^[1-9][0-9]{0,4}$ ]] || [ "$PORT" -gt 65535 ]; then
            echo -e "${RED}[错误] 端口必须为 1-65535 之间的数字${PLAIN}"
            [ "$NON_INTERACTIVE" = 0 ] || return 1
            continue
        fi
        if check_port "$PORT" udp; then
            echo -e "${RED}[错误] UDP 端口 $PORT 已被占用或保留${PLAIN}"
            [ "$NON_INTERACTIVE" = 0 ] || return 1
            continue
        fi
        break
    done

    raw_hostname=$(hostname 2>/dev/null || echo vps)
    HOST_NAME=$(printf '%s' "$raw_hostname" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9' '-' | sed 's/-\+/-/g; s/^-//; s/-$//')
    [ -n "$HOST_NAME" ] || HOST_NAME=vps
    DEF_TAG="tsubasa-$HOST_NAME"
    while true; do
        ask "请输入节点名称 [默认: $DEF_TAG]: " input_tag
        input_tag=${input_tag:-$DEF_TAG}
        input_tag=${input_tag// /-}
        if [[ "$input_tag" =~ ^[A-Za-z0-9_-]{1,128}$ ]]; then break; fi
        echo -e "${RED}[错误] 节点名称仅限字母、数字、短横线和下划线${PLAIN}" >&2
    done
    if jq -e --arg tag "$input_tag" '.inbounds[] | select(.tag == $tag)' "$CONFIG_FILE" >/dev/null 2>&1; then
        printf '[错误] 节点名称已存在：%s\n' "$input_tag" >&2
        return 1
    fi

    if [ "$NON_INTERACTIVE" = 0 ] && [ -z "${CLI_TUN_ADDR:-}${CLI_TRANSPORT:-}${CLI_LOOK:-}${CLI_LISTEN_PORTS:-}${CLI_TSUBASA_VERSION:-}" ]; then
        ask '使用默认优化配置？(y/n) [默认: y]: ' advanced
        if [[ "${advanced:-y}" != y && "${advanced:-y}" != Y ]]; then
            while true; do
                ask "传输方式 udp|auto [默认: udp]: " transport
                transport=${transport:-udp}
                case "$transport" in udp|auto) break ;; *) echo '请输入 udp 或 auto。' ;; esac
            done
            while true; do
                ask "伪装方式 quic|off [默认: quic]: " look
                look=${look:-quic}
                case "$look" in quic|off) break ;; *) echo '请输入 quic 或 off。' ;; esac
            done
            ask "UDP 监听端口范围 START-END（最多 64 个端口，回车仅用主端口）: " end_port
            if [ -n "$end_port" ]; then
                CLI_LISTEN_PORTS="$end_port"
            fi
            while true; do
                ask "TUN 网关地址 [默认: $TSUBASA_DEFAULT_TUN_ADDR]: " tun_addr
                tun_addr=${tun_addr:-$TSUBASA_DEFAULT_TUN_ADDR}
                if valid_tun_addr "$tun_addr"; then break; fi
                echo 'TUN 地址格式无效，例如 10.9.0.1/24 或 10.9.2.1/24,fd09::1/64。'
            done
            while true; do
                ask "Tsubasa 版本 [默认: $TSUBASA_DEFAULT_VERSION]: " wanted_version
                wanted_version=${wanted_version:-$TSUBASA_DEFAULT_VERSION}
                if tsubasa_version_supported "$wanted_version"; then break; fi
                echo '版本需为 310.34 或更新版本。'
            done
        fi
    fi
    if [ -n "${CLI_LISTEN_PORTS:-}" ]; then
        if ! valid_tsubasa_ports "$PORT" "${CLI_LISTEN_PORTS##*-}"; then
            printf '[错误] --listen-ports 必须为 %s-END（END 不超过 %s）或与主端口一致的 PORT-END。\n' "$PORT" "$((PORT+63))" >&2
            return 2
        fi
        case "$CLI_LISTEN_PORTS" in
            "$PORT"-*) end_port="${CLI_LISTEN_PORTS##*-}" ;;
            *) printf '[错误] --listen-ports 的起点必须等于 --port %s。\n' "$PORT" >&2; return 2 ;;
        esac
    fi
    [ -n "$end_port" ] || end_port="$PORT"
    if [ "$look" = quic ]; then
        while [ -z "$sni" ] || ! tsubasa_sni_allowed_host "$sni"; do
            if [ -n "$sni" ]; then
                printf '[错误] Tsubasa QUIC 伪装禁止使用 cloudflare.com 或无效域名：%s\n' "$sni" >&2
                [ "$NON_INTERACTIVE" = 0 ] || return 2
                sni=""
            fi
            resolve_reality_sni sni || return $?
        done
    else
        sni=""
    fi
    local PASS
    PASS=$(get_pass) || return 1
    tsubasa_install_node "$PORT" "$input_tag" "$end_port" "$transport" "$look" "$sni" "$tun_addr" "$wanted_version" "$PASS" || return 1

    ask "是否自动放行 UDP 端口？(y/n) [默认: y]: " auto_fw
    if [[ "${auto_fw:-y}" == y || "${auto_fw:-y}" == Y ]]; then
        local p
        for ((p=PORT; p<=end_port; p++)); do
            open_fw_port "$p" udp || return 1
        done
    fi
    print_tsubasa_detail "$input_tag"
}

get_uuid() {
    local val
    while true; do
        if [ "$NON_INTERACTIVE" = 1 ]; then val="${CLI_UUID:-}"
        else ask "请输入UUID [默认随机]: " val; fi
        [ -n "$val" ] || val=$(/usr/local/lib/onebox/sing-box generate uuid) || return 1
        if [[ "$val" =~ ^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$ ]]; then
            break
        else
            echo -e "${RED}[错误] 错误：输入的格式不规范！必须是标准 UUID 格式。${PLAIN}" >&2
            [ "$NON_INTERACTIVE" = 0 ] || return 1
        fi
    done
    printf 'UUID: %b%s%b\n' "$GREEN" "$val" "$PLAIN" >&2
    printf '%s\n' "$val"
}

get_pass() {
    local val
    while true; do
        if [ "$NON_INTERACTIVE" = 1 ]; then val="${CLI_PASSWORD:-}"
        else ask "请输入密码(支持特殊符号,会自动安全编码) [默认随机]: " val; fi
        [ -n "$val" ] || val=$(/usr/local/lib/onebox/sing-box generate rand --hex 16) || return 1
        if [[ "$val" =~ [^[:space:]] ]]; then
            break
        else
            echo -e "${RED}[错误] 错误：密码不能全为空白字符！${PLAIN}" >&2
            [ "$NON_INTERACTIVE" = 0 ] || return 1
        fi
    done
    printf '密码: %b%s%b\n' "$GREEN" "$val" "$PLAIN" >&2
    printf '%s\n' "$val"
}
get_ss_method() {
    if [ "$NON_INTERACTIVE" = 1 ]; then printf '%s\n' "$CLI_METHOD"; return 0; fi
    local METHODS=("aes-128-gcm" "aes-256-gcm" "chacha20-ietf-poly1305" "2022-blake3-aes-128-gcm" "2022-blake3-aes-256-gcm" "2022-blake3-chacha20-poly1305")
    echo -e "选择加密方式:" >&2
    local i
    for i in "${!METHODS[@]}"; do
        echo -e " $((i + 1))) ${METHODS[$i]}" >&2
    done
    echo -e "${YELLOW}[提示] 提示: 4/5/6 为 SIP022 (2022) 方法，密码将自动生成 base64 密钥${PLAIN}" >&2
    local idx
    while true; do
        ask "请选择 [1-${#METHODS[@]}] [默认: 1]: " idx
        idx=${idx:-1}
        if [[ "$idx" =~ ^[1-9][0-9]*$ ]] && [ "$idx" -ge 1 ] && [ "$idx" -le "${#METHODS[@]}" ]; then
            echo "${METHODS[$((idx - 1))]}"
            return
        fi
        echo -e "${RED}[错误] 输入错误，请重新选择！${PLAIN}" >&2
    done
}

get_ss_password() {
    local method=$1
    case "$method" in
        2022-blake3-aes-128-gcm)  /usr/local/lib/onebox/sing-box generate rand --base64 16 ;;
        2022-blake3-aes-256-gcm|2022-blake3-chacha20-poly1305) /usr/local/lib/onebox/sing-box generate rand --base64 32 ;;
        *)  /usr/local/lib/onebox/sing-box generate rand --hex 16 ;;
    esac
}

get_ss_pass_valid() {
    local method="$1" pass="$2" size
    case "$method" in
        2022-blake3-aes-128-gcm) size=16 ;;
        2022-blake3-aes-256-gcm|2022-blake3-chacha20-poly1305) size=32 ;;
        *) [[ "$pass" =~ [^[:space:]] ]]; return ;;
    esac
    [[ "$pass" =~ ^[A-Za-z0-9+/]+={0,2}$ ]] || return 1
    (set -o pipefail; printf '%s' "$pass" | base64 -d >/dev/null 2>&1) || return 1
    [ "$(printf '%s' "$pass" | base64 -d 2>/dev/null | wc -c)" -eq "$size" ]
}

get_unique_tag() {
    local base_tag=$1
    local counter=2
    local final_tag=$base_tag
    local tsubasa_tag=""
    if tsubasa_state_present; then tsubasa_tag=$(tsubasa_state_tag 2>/dev/null || :) ; fi
    while jq -e --arg tag "$final_tag" '.inbounds[] | select(.tag == $tag)' "$CONFIG_FILE" >/dev/null 2>&1 ||
          { [ -n "$tsubasa_tag" ] && [ "$final_tag" = "$tsubasa_tag" ]; }; do
        final_tag="${base_tag}-${counter}"
        ((counter++))
    done
    echo "$final_tag"
}

node_read() {
    jq -j --arg tag "$1" '
      .inbounds[] | select(.tag==$tag) | [
      .type,
      (.listen_port|tostring),
      (.tls.certificate_path // ""),
      (.users[0].uuid // ""),
      (if .type == "shadowsocks" then .password else .users[0].password end // ""),
      (.tls.server_name // ""),
      (.tls.reality.short_id[0] // ""),
      (if .tls.reality.enabled == true then "1" else "0" end),
      (if .transport.type == "ws" then "1" else "0" end),
      (.method // "")] | .[] | tostring + "\u0000"
    ' "$CONFIG_FILE" 2>/dev/null
}

read_node_fields() {
    local tmp field
    tmp=$(mktemp "${TMPDIR:-/tmp}/onebox-node.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$tmp")
    if ! node_read "$1" > "$tmp"; then rm -f "$tmp"; return 1; fi
    M=()
    while IFS= read -r -d '' field; do M+=("$field"); done < "$tmp"
    rm -f "$tmp"
    [ "${#M[@]}" = 10 ]
}

read_all_tags() {
    local tmp
    tmp=$(mktemp "${TMPDIR:-/tmp}/onebox-tags.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$tmp")
    if ! {
        jq -r '.inbounds[] | select(.tag != null and .tag != "dns-in") | .tag' "$CONFIG_FILE" || exit 1
        if tsubasa_state_present; then
            tsubasa_state_tag || exit 1
            printf '\n'
        fi
    } > "$tmp"; then rm -f "$tmp"; return 1; fi
    mapfile -t TAGS < "$tmp"
    rm -f "$tmp"
}

resolve_conn() {
    local cert_path=$1
    local ip=$2
    CONN_ADDR=${CLI_ADDRESS:-$ip}
    CONN_INSECURE=1
    CONN_SNI=""
    if [[ "$cert_path" == *"/real.cer" ]]; then
        if [ -z "$REAL_DOMAIN" ] && [ -s "$cert_path" ] && command -v openssl >/dev/null 2>&1; then
            REAL_DOMAIN=$(openssl x509 -in "$cert_path" -noout -subject 2>/dev/null | sed -n 's/.*CN *= *\([^,]*\).*/\1/p' | tr -d ' ')
        fi
        CONN_ADDR=${CLI_ADDRESS:-$REAL_DOMAIN}
        CONN_INSECURE=0
        CONN_SNI=$REAL_DOMAIN
    elif [[ "$cert_path" == *"/self.cer" ]]; then
        CONN_SNI=${SELF_DOMAIN:-}
        if [ -z "$CONN_SNI" ] && [ -s "$cert_path" ] &&
           certificate_common_name "$cert_path"; then
            CONN_SNI="$CERT_COMMON_NAME"
        fi
        [ -n "$CONN_SNI" ] || CONN_SNI="$DEFAULT_SELF_SNI"
    fi
}

hopping_node_settings() {
    local fields start end
    HOPPING_PORTS='' HOPPING_INTERVAL=30
    hopping_load || return 1
    fields=$(jq -r --arg tag "$1" '.[$tag] // empty | [.start,.end,.interval] | @tsv' <<< "$HOPPING_STATE") || return 1
    if [ -n "$fields" ]; then
        IFS=$'\t' read -r start end HOPPING_INTERVAL <<< "$fields"
        HOPPING_PORTS="$start-$end"
    fi
}

build_hy2_client_config() {
    local TAG="$1" IP="$2" format="$3" ports='' interval=30 inbound
    local -a M=()
    load_secrets || return 1
    read_node_fields "$TAG" || return 1
    [ "${M[0]}" = hysteria2 ] || { printf '[错误] 配置片段导出目前仅支持 Hysteria2。\n' >&2; return 1; }
    resolve_conn "${M[2]}" "$IP"
    [ -z "${M[5]}" ] || CONN_SNI="${M[5]}"
    [ -n "$CONN_ADDR" ] || return 1
    inbound=$(jq -ce --arg tag "$TAG" '.inbounds[] | select(.tag == $tag)' "$CONFIG_FILE") || return 1
    hopping_node_settings "$TAG" || return 1
    if [ -n "$HOPPING_PORTS" ]; then ports="${M[1]},$HOPPING_PORTS"; interval="$HOPPING_INTERVAL"; fi
    jq -n --arg format "$format" --arg tag "$TAG" --arg host "$CONN_ADDR" --argjson port "${M[1]}" \
        --arg auth "${M[4]}" --arg sni "$CONN_SNI" --argjson insecure "$CONN_INSECURE" --arg ports "$ports" --argjson interval "$interval" --argjson inbound "$inbound" '
      if $format == "mihomo" then
        {proxies:[{name:$tag,type:"hysteria2",server:$host,port:$port,password:$auth,sni:$sni,
          "skip-cert-verify":($insecure == 1),alpn:($inbound.tls.alpn // ["h3"])} +
          (if $inbound.obfs == null then {} else {obfs:$inbound.obfs.type,"obfs-password":$inbound.obfs.password} end) +
          (if $ports == "" then {} else {ports:$ports,"hop-interval":($interval|tostring)} end)]}
      else
        {outbounds:[{type:"hysteria2",tag:$tag,server:$host,password:$auth,
          tls:{enabled:true,server_name:$sni,insecure:($insecure == 1),alpn:($inbound.tls.alpn // ["h3"])}} +
          (if $inbound.obfs == null then {} else {obfs:$inbound.obfs} end) +
          (if $ports == "" then {server_port:$port}
           else {server_ports:($ports | split(",") | map(if contains("-") then gsub("-";":") else .+":"+. end)),hop_interval:(($interval|tostring)+"s")} end)]}
      end'
}

build_share_url() {
    local TAG=$1
    local IP=$2
    if tsubasa_is_tag "$TAG"; then
        build_tsubasa_link "$TAG" "$IP" || {
            printf '[错误] 生成 Tsubasa 链接失败。\n' >&2
            return 1
        }
        return 0
    fi
    load_secrets

    local -a M=()
    read_node_fields "$TAG" || { printf '[错误] 读取节点 %s 失败。\n' "$TAG" >&2; return 1; }
    local TYPE=${M[0]} PORT=${M[1]} CERT_PATH=${M[2]}
    local N_UUID=${M[3]} N_PASS=${M[4]} SNI=${M[5]} SID=${M[6]}
    local IS_REALITY=${M[7]} IS_WS=${M[8]} SS_METHOD=${M[9]}

    resolve_conn "$CERT_PATH" "$IP"
    local SNI_URL="${CONN_SNI:+&sni=${CONN_SNI}}"

    local IP_URI
    IP_URI=$(wrap_ipv6 "$IP")
    local CONN_ADDR_URI
    CONN_ADDR_URI=$(wrap_ipv6 "$CONN_ADDR")

    case "$TYPE" in
        vless)
            if [ "$IS_REALITY" == "1" ]; then
                if [ -z "$IP" ]; then echo -e "${RED}[错误] [获取公网IP异常，无法生成 VLESS-REALITY 链接]${PLAIN}" >&2; return 1; fi
                local var_name="REALITY_PUB_${PORT}"
                local PUB="${!var_name}"
                printf '%s\n' "vless://${N_UUID}@${IP_URI}:${PORT}?encryption=none&flow=xtls-rprx-vision&security=reality&sni=${SNI}&fp=chrome&pbk=${PUB}&sid=${SID}&type=tcp&headerType=none#${TAG}"
            elif [ "$IS_WS" == "1" ]; then
                local var_ip="ARGO_IP_${PORT}"
                local var_dom="ARGO_DOMAIN_${PORT}"
                local A_IP="${!var_ip}"
                local A_DOM="${!var_dom}"
                if [ -z "$A_IP" ]; then echo -e "${RED}[错误] [无法读取 Argo IP，无法生成链接]${PLAIN}" >&2; return 1; fi
                if [ -z "$A_DOM" ]; then echo '[错误] 缺少 Argo 隧道域名，无法生成包含 Host/SNI 的链接。' >&2; return 1; fi
                local A_IP_URI
                A_IP_URI=$(wrap_ipv6 "$A_IP")
                printf '%s\n' "vless://${N_UUID}@${A_IP_URI}:443?encryption=none&security=tls&type=ws&host=${A_DOM}&path=%2Fargo&sni=${A_DOM}#${TAG}"
            fi
            ;;
        hysteria2)
            if [ -z "$CONN_ADDR" ]; then echo -e "${RED}[错误] [获取连接地址失败，无法生成 Hysteria2 链接]${PLAIN}" >&2; return 1; fi
            local AUTH_ENC HY2_PORTS="$PORT" HY2_OPTIONS
            hopping_node_settings "$TAG" || return 1
            [ -z "$HOPPING_PORTS" ] || HY2_PORTS="$PORT,$HOPPING_PORTS"
            AUTH_ENC=$(url_encode "$N_PASS")
            HY2_OPTIONS=$(jq -r --arg tag "$TAG" --arg sni "$CONN_SNI" '
              .inbounds[] | select(.tag == $tag) |
              "&alpn=" + ((.tls.alpn // ["h3"] | join(",")) | @uri) +
              ((.tls.server_name // $sni) as $s | if $s == "" then "" else "&sni=" + ($s|@uri) end) +
              (if .obfs == null then "" else "&obfs=" + (.obfs.type|@uri) + "&obfs-password=" + (.obfs.password|@uri) end)
            ' "$CONFIG_FILE") || return 1
            printf '%s\n' "hysteria2://${AUTH_ENC}@${CONN_ADDR_URI}:${HY2_PORTS}?security=tls&insecure=${CONN_INSECURE}&allowInsecure=${CONN_INSECURE}${HY2_OPTIONS}#${TAG}"
            ;;
        tuic)
            if [ -z "$CONN_ADDR" ]; then echo -e "${RED}[错误] [获取连接地址失败，无法生成 TUIC 链接]${PLAIN}" >&2; return 1; fi
            local T_UUID_ENC
            T_UUID_ENC=$(url_encode "$N_UUID")
            local T_PASS_ENC
            T_PASS_ENC=$(url_encode "$N_PASS")
            printf '%s\n' "tuic://${T_UUID_ENC}:${T_PASS_ENC}@${CONN_ADDR_URI}:${PORT}?congestion_control=bbr&udp_relay_mode=native&alpn=h3&insecure=${CONN_INSECURE}&allowInsecure=${CONN_INSECURE}${SNI_URL}#${TAG}"
            ;;
        anytls)
            if [ -z "$CONN_ADDR" ]; then echo -e "${RED}[错误] [获取连接地址失败，无法生成 AnyTLS 链接]${PLAIN}" >&2; return 1; fi
            local AUTH_ENC
            AUTH_ENC=$(url_encode "$N_PASS")
            printf '%s\n' "anytls://${AUTH_ENC}@${CONN_ADDR_URI}:${PORT}?insecure=${CONN_INSECURE}&allowInsecure=${CONN_INSECURE}${SNI_URL}#${TAG}"
            ;;
        shadowsocks)
            if [ -z "$CONN_ADDR" ]; then echo -e "${RED}[错误] [获取连接地址失败，无法生成 Shadowsocks 链接]${PLAIN}" >&2; return 1; fi
            local SS_CRED
            if [[ "$SS_METHOD" == 2022-* ]]; then
                SS_CRED="$(url_encode "$SS_METHOD"):$(url_encode "$N_PASS")"
            else
                SS_CRED=$(printf '%s' "${SS_METHOD}:${N_PASS}" | base64 | tr -d '\n' | tr '+/' '-_' | tr -d '=')
            fi
            printf '%s\n' "ss://${SS_CRED}@${CONN_ADDR_URI}:${PORT}#${TAG}"
            ;;
    esac
}

print_config_detail() {
    local TAG=$1
    local IP=""
    if tsubasa_is_tag "$TAG"; then
        print_tsubasa_detail "$TAG"
        return $?
    fi
    IP_LOOKUP_SKIPPED=0
    load_secrets

    local -a M=()
    read_node_fields "$TAG" || { printf '[错误] 读取节点 %s 失败。\n' "$TAG" >&2; return 1; }
    local TYPE=${M[0]} PORT=${M[1]} CERT_PATH=${M[2]}
    local N_UUID=${M[3]} N_PASS=${M[4]} SNI=${M[5]} SID=${M[6]}
    local IS_REALITY=${M[7]} IS_WS=${M[8]} SS_METHOD=${M[9]}

    if [ "$IS_WS" != 1 ] && [[ "$CERT_PATH" != */real.cer ]]; then get_ip || :; IP=$GLOBAL_IP; fi

    resolve_conn "$CERT_PATH" "$IP"
    local INSECURE_TEXT="true"
    [ "$CONN_INSECURE" -eq 0 ] && INSECURE_TEXT="false"
    local SNI_VAL=$CONN_SNI

    echo -e "\n-------------- ${YELLOW}$TAG${PLAIN} -------------"
    echo -e "协议 (protocol)\t\t\t= $TYPE"

    case "$TYPE" in
        vless)
            if [ "$IS_REALITY" == "1" ]; then
                local var_name="REALITY_PUB_${PORT}"
                local PUB="${!var_name}"
                local IP_DISP="$IP"
                [[ "$IP_DISP" == *:* ]] && IP_DISP="[$IP_DISP]"
                echo -e "地址 (address)\t\t\t= ${IP_DISP:-[获取公网IP失败]}"
                echo -e "端口 (port)\t\t\t= $PORT"
                echo -e "用户ID (id)\t\t\t= $N_UUID"
                echo -e "流控 (flow)\t\t\t= xtls-rprx-vision"
                echo -e "传输层安全 (TLS)\t\t= reality"
                echo -e "伪装域名 (sni)\t\t\t= $SNI"
                echo -e "公钥 (pbk)\t\t\t= $PUB"
                echo -e "ShortId (sid)\t\t\t= $SID"
            elif [ "$IS_WS" == "1" ]; then
                local var_ip="ARGO_IP_${PORT}"
                local var_dom="ARGO_DOMAIN_${PORT}"
                local A_IP="${!var_ip}"
                local A_DOM="${!var_dom}"
                local A_IP_DISP="$A_IP"
                [[ "$A_IP_DISP" == *:* ]] && A_IP_DISP="[$A_IP_DISP]"
                echo -e "地址 (address)\t\t\t= $A_IP_DISP"
                echo -e "端口 (port)\t\t\t= 443"
                echo -e "用户ID (id)\t\t\t= $N_UUID"
                echo -e "传输协议 (network)\t\t= ws"
                echo -e "传输层安全 (TLS)\t\t= tls"
                echo -e "伪装域名 (sni)\t\t\t= $A_DOM"
                echo -e "请求主机 (host)\t\t\t= $A_DOM"
                echo -e "路径 (path)\t\t\t= /argo"
            fi
            ;;
        hysteria2)
            local CONN_ADDR_DISP="$CONN_ADDR"
            [[ "$CONN_ADDR_DISP" == *:* ]] && CONN_ADDR_DISP="[$CONN_ADDR_DISP]"
            echo -e "地址 (address)\t\t\t= ${CONN_ADDR_DISP:-[获取目标地址失败]}"
            echo -e "端口 (port)\t\t\t= $PORT"
            hopping_node_settings "$TAG" || return 1
            if [ -n "$HOPPING_PORTS" ]; then
                printf 'UDP 跳跃范围\t\t\t= %s（客户端间隔 %s 秒）\n' "$HOPPING_PORTS" "$HOPPING_INTERVAL"
                printf '客户端配置片段：onebox links --tag %s --format mihomo（或 sing-box）\n' "$TAG"
            fi
            printf '密码 (password)\t\t\t= %s\n' "$N_PASS"
            echo -e "传输层安全 (TLS)\t\t= tls"
            echo -e "应用层协议协商 (Alpn)\t\t= h3"
            echo -e "跳过证书验证 (allowInsecure)\t= $INSECURE_TEXT"
            [ -n "$SNI_VAL" ] && echo -e "伪装域名 (sni)\t\t\t= $SNI_VAL"
            ;;
        tuic)
            local CONN_ADDR_DISP="$CONN_ADDR"
            [[ "$CONN_ADDR_DISP" == *:* ]] && CONN_ADDR_DISP="[$CONN_ADDR_DISP]"
            echo -e "地址 (address)\t\t\t= ${CONN_ADDR_DISP:-[获取目标地址失败]}"
            echo -e "端口 (port)\t\t\t= $PORT"
            echo -e "用户ID (id)\t\t\t= $N_UUID"
            printf '密码 (password)\t\t\t= %s\n' "$N_PASS"
            echo -e "传输层安全 (TLS)\t\t= tls"
            echo -e "应用层协议协商 (Alpn)\t\t= h3"
            echo -e "跳过证书验证 (allowInsecure)\t= $INSECURE_TEXT"
            echo -e "拥塞控制算法 (congestion_control)= bbr"
            [ -n "$SNI_VAL" ] && echo -e "伪装域名 (sni)\t\t\t= $SNI_VAL"
            ;;
        anytls)
            local CONN_ADDR_DISP="$CONN_ADDR"
            [[ "$CONN_ADDR_DISP" == *:* ]] && CONN_ADDR_DISP="[$CONN_ADDR_DISP]"
            echo -e "地址 (address)\t\t\t= ${CONN_ADDR_DISP:-[获取目标地址失败]}"
            echo -e "端口 (port)\t\t\t= $PORT"
            printf '密码 (password)\t\t\t= %s\n' "$N_PASS"
            echo -e "传输层安全 (TLS)\t\t= tls"
            echo -e "跳过证书验证 (allowInsecure)\t= $INSECURE_TEXT"
            [ -n "$SNI_VAL" ] && echo -e "伪装域名 (sni)\t\t\t= $SNI_VAL"
            ;;
        shadowsocks)
            local CONN_ADDR_DISP="$CONN_ADDR"
            [[ "$CONN_ADDR_DISP" == *:* ]] && CONN_ADDR_DISP="[$CONN_ADDR_DISP]"
            echo -e "地址 (address)\t\t\t= ${CONN_ADDR_DISP:-[获取目标地址失败]}"
            echo -e "端口 (port)\t\t\t= $PORT"
            printf '密码 (password)\t\t\t= %s\n' "$N_PASS"
            echo -e "加密方式 (method)\t\t= ${SS_METHOD:-未知}"
            echo -e "传输模式 (mode)\t\t= tcp+udp"
            ;;
    esac

    echo -e "------------- 链接 (URL) -------------"
    if [ "$IP_LOOKUP_SKIPPED" = 1 ]; then
        printf '[提示] 进程额度不足，已跳过分享链接生成；稍后重试，或用 onebox links --address 指定地址。\n'
    else
        build_share_url "$TAG" "$IP"
    fi

    if [ "$INSECURE_TEXT" == "true" ] && [ "$IS_REALITY" != "1" ] && [ "$IS_WS" != "1" ] && [ "$TYPE" != "shadowsocks" ]; then
        echo -e "\n${YELLOW}警告! 此节点使用自签名证书，请确保客户端已开启「跳过证书验证」！${PLAIN}\n"
    fi
}

select_inbound() {
    if [ "$NON_INTERACTIVE" = 1 ]; then
        TAG="$CLI_TAG"
        jq -e --arg tag "$TAG" '.inbounds[] | select(.tag == $tag)' "$CONFIG_FILE" >/dev/null ||
            tsubasa_is_tag "$TAG" || return 1
        return 0
    fi
    local old_IFS=$IFS
    IFS=$'\n'
    read_all_tags || return 1
    IFS=$old_IFS

    if [ ${#TAGS[@]} -eq 0 ]; then
        echo -e "${RED}[错误] 未添加节点配置！${PLAIN}"
        pause
        return 1
    fi
    for i in "${!TAGS[@]}"; do
        echo -e " $((i + 1))) ${CYAN}${TAGS[$i]}${PLAIN}"
    done
    echo -e " 0) 返回\n"

    while true; do
        ask "请选择 [0-${#TAGS[@]}]: " idx
        if [[ -z "$idx" ]] || [[ "$idx" == "0" ]]; then return 1; fi
        if ! [[ "$idx" =~ ^[1-9][0-9]*$ ]] || [ "$idx" -gt "${#TAGS[@]}" ]; then
            echo -e "${RED}[错误] 输入错误，请重新选择！${PLAIN}"
            continue
        fi
        ((idx--))
        TAG=${TAGS[$idx]}
        return 0
    done
}

warn_port_shared() {
    local port=$1 proto=$2 self_tag=$3
    [ -z "$proto" ] && return 1
    local other
    other=$(jq -r --argjson p "$port" --arg self "${self_tag:-}" '
      .inbounds[]
      | select(.listen_port == $p)
      | select(.tag != $self)
      | "\(.tag)|\(.type)|\(if .transport.type == "ws" then "ws" else "" end)"
    ' "$CONFIG_FILE" 2>/dev/null)
    [ -z "$other" ] && return 1

    local found=1
    while IFS='|' read -r o_tag o_type _o_ws; do
        [ -z "$o_tag" ] && continue
        local o_proto=""
        case "$o_type" in
            hysteria2|tuic) o_proto="udp" ;;
            anytls|vless)   o_proto="tcp" ;;
            shadowsocks)    o_proto="both" ;;
        esac
        if [ -n "$o_proto" ] && [ "$o_proto" != "both" ] && [ "$proto" != "both" ] && [ "$o_proto" != "$proto" ]; then
            echo -e "\n${YELLOW}提示: 端口 ${port} 已被节点 ${o_tag} 使用 (${o_proto^^})，本节点用的是 ${proto^^}。${PLAIN}"
            echo -e "${YELLOW}[提示] 内核允许 TCP/UDP 同号共存，但请确认防火墙与云服务商/NAT 端口映射${PLAIN}"
            echo -e "${YELLOW}[提示] 对 ${proto^^} 和 ${o_proto^^} 两种协议都放行了 ${port}，否则其中一个节点会连不上。${PLAIN}"
            found=0
        fi
    done <<< "$other"
    return $found
}

menu_add_node() {
    local proto_idx
    while true; do
        ui_clear
        echo -e "请选择协议:\n"
        echo -e " 1) VLESS-REALITY"
        echo -e " 2) Hysteria2"
        echo -e " 3) TUIC"
        echo -e " 4) AnyTLS"
        echo -e " 5) VLESS-Argo"
        echo -e " 6) Shadowsocks"
        echo -e " 7) Tsubasa (Yamabiko)"
        echo -e " 0) 返回\n"
        ask "请选择 [0-7]: " proto_idx
        case "$proto_idx" in
            0) return 0 ;;
            [1-7]) menu_action add "$proto_idx"; pause ;;
            *) echo -e "${RED}[错误] 输入错误，请重新选择！${PLAIN}"; sleep 1 ;;
        esac
    done
}

add_config() {
        local proto_idx="${1:-$CLI_PROTOCOL_INDEX}"
        if [ "$proto_idx" = 7 ]; then
            add_tsubasa_config
            return $?
        fi
        load_secrets
        local DEF_PORT
        if [ -n "${CLI_PORT:-}" ] && [ "$NON_INTERACTIVE" = 1 ]; then DEF_PORT="$CLI_PORT"
        else DEF_PORT=$(rand_port) || return 1; fi
        local PORT

        local f_proto=""
        local check_proto="tcp"
        if [[ "$proto_idx" == "1" || "$proto_idx" == "4" ]]; then f_proto="tcp"; check_proto="tcp"
        elif [[ "$proto_idx" == "2" || "$proto_idx" == "3" ]]; then f_proto="udp"; check_proto="udp"
        elif [ "$proto_idx" == "5" ]; then f_proto=""; check_proto="tcp"
        elif [ "$proto_idx" == "6" ]; then f_proto="both"; check_proto="both"
        fi

        while true; do
            ask "请输入监听端口 [默认: $DEF_PORT]: " PORT
            PORT=${PORT:-$DEF_PORT}
            if ! [[ "$PORT" =~ ^[1-9][0-9]{0,4}$ ]] || [ "$PORT" -lt 1 ] || [ "$PORT" -gt 65535 ]; then
                echo -e "${RED}[错误] 端口必须为 1-65535 之间的数字${PLAIN}"; if [ "$NON_INTERACTIVE" = 1 ]; then return 1; fi; continue
            fi
            if check_port "$PORT" "$check_proto"; then
                echo -e "${RED}[错误] 错误! 端口 ${PORT} 已被占用！${PLAIN}"; if [ "$NON_INTERACTIVE" = 1 ]; then return 1; fi; continue
            fi
            break
        done
        echo -e "使用: ${GREEN}${PORT}${PLAIN}"
        warn_port_shared "$PORT" "$check_proto"

        local raw_hostname
        raw_hostname=$(hostname 2>/dev/null || echo "vps")
        local HOST_NAME
        HOST_NAME=$(echo "$raw_hostname" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9' '-' | sed 's/-\+/-/g; s/^-//; s/-$//')
        [ -z "$HOST_NAME" ] && HOST_NAME="vps"

        local DEF_TAG=""
        case "$proto_idx" in
            1) DEF_TAG="vless-reality" ;;
            2) DEF_TAG="hysteria2" ;;
            3) DEF_TAG="tuic" ;;
            4) DEF_TAG="anytls" ;;
            5) DEF_TAG="vless-argo" ;;
            6) DEF_TAG="shadowsocks" ;;
        esac
        DEF_TAG="${DEF_TAG}-${HOST_NAME}"

        local input_tag
        while true; do
            ask "请输入节点名称 [默认: $DEF_TAG]: " input_tag
            input_tag=${input_tag:-$DEF_TAG}
            input_tag=${input_tag// /-}
            if [[ "$input_tag" =~ ^[a-zA-Z0-9_-]+$ ]]; then
                break
            else
                echo -e "${RED}[错误] 错误：节点名称仅限字母、数字、短横线和下划线！${PLAIN}" >&2
            fi
        done
        local TAG
        if [ "$NON_INTERACTIVE" = 1 ] && { jq -e --arg tag "$input_tag" '.inbounds[] | select(.tag == $tag)' "$CONFIG_FILE" >/dev/null ||
             tsubasa_is_tag "$input_tag"; }; then
            printf '[错误] 节点名称已存在：%s\n' "$input_tag" >&2; return 1
        fi
        TAG=$(get_unique_tag "$input_tag")
        if [ "$proto_idx" = 5 ]; then
            if [ -e "/etc/init.d/cloudflared-$TAG" ] || [ -L "/etc/init.d/cloudflared-$TAG" ] ||
               [ -e "/etc/systemd/system/cloudflared-$TAG.service" ] || [ -L "/etc/systemd/system/cloudflared-$TAG.service" ]; then
                echo '同名隧道服务已存在，请选择其他节点名称。' >&2
                return 1
            fi
        fi

        case "$proto_idx" in
            2|3|4) prompt_cert_type || return 1 ;;
        esac
        local hop_range="${CLI_HOP_PORTS:-}" hop_interval="${CLI_HOP_INTERVAL:-30}"
        if [ "$proto_idx" = 2 ] && [ "$NON_INTERACTIVE" = 0 ]; then
            ask 'UDP 跳跃范围（例如 20000-50000，回车不启用）: ' hop_range
            if [ -n "$hop_range" ]; then hopping_check_available "$TAG" "$hop_range" || return 1; fi
        fi
        backup_config || return 1
        local IS_ARGO=0
        local jq_ok=1

        case "$proto_idx" in
            1)
                local UUID
                UUID=$(get_uuid) || return 1
                local SNI
                resolve_reality_sni SNI || { restore_config_and_service || return 1; return 1; }
                local KEYS
                KEYS=$(/usr/local/lib/onebox/sing-box generate reality-keypair) || return 1
                local PK
                PK=$(echo "$KEYS" | grep PrivateKey | awk '{print $2}')
                local PUB
                PUB=$(echo "$KEYS" | grep PublicKey | awk '{print $2}')
                local SID
                SID=$(/usr/local/lib/onebox/sing-box generate rand --hex 4) || return 1
                [ -n "$PK" ] && [ -n "$PUB" ] && [ -n "$SID" ] || return 1
                save_secret "REALITY_PUB_${PORT}" "$PUB" || { restore_config_and_service || return 1; return 1; }

                apply_jq_config '.inbounds += [{"type":"vless","tag":$tag,"listen":"::","listen_port":$p,"users":[{"uuid":$uuid,"flow":"xtls-rprx-vision"}],"tls":{"enabled":true,"server_name":$sni,"reality":{"enabled":true,"handshake":{"server":$sni,"server_port":443},"private_key":$pk,"short_id":[$sid]}}}]' \
                --argjson p "$PORT" --arg uuid "$UUID" --arg sni "$SNI" --arg pk "$PK" --arg sid "$SID" --arg tag "$TAG" || jq_ok=0
                ;;
            2)
                local PASS
                PASS=$(get_pass) || return 1
                apply_jq_config '.inbounds += [{"type":"hysteria2","tag":$tag,"listen":"::","listen_port":$p,"users":[{"password":$pass}],"tls":{"enabled":true,"alpn":["h3"],"certificate_path":$cert,"key_path":$key}}]' \
                --argjson p "$PORT" --arg pass "$PASS" --arg tag "$TAG" --arg cert "$SEL_CERT" --arg key "$SEL_KEY" || jq_ok=0
                ;;
            3)
                local UUID
                UUID=$(get_uuid) || return 1
                local PASS
                PASS=$(get_pass) || return 1
                apply_jq_config '.inbounds += [{"type":"tuic","tag":$tag,"listen":"::","listen_port":$p,"users":[{"uuid":$uuid,"password":$pass}],"congestion_control":"bbr","tls":{"enabled":true,"alpn":["h3"],"certificate_path":$cert,"key_path":$key}}]' \
                --argjson p "$PORT" --arg uuid "$UUID" --arg pass "$PASS" --arg tag "$TAG" --arg cert "$SEL_CERT" --arg key "$SEL_KEY" || jq_ok=0
                ;;
            4)
                local PASS
                PASS=$(get_pass) || return 1
                apply_jq_config '.inbounds += [{"type":"anytls","tag":$tag,"listen":"::","listen_port":$p,"users":[{"password":$pass}],"tls":{"enabled":true,"alpn":["h2","http/1.1"],"certificate_path":$cert,"key_path":$key}}]' \
                --argjson p "$PORT" --arg pass "$PASS" --arg tag "$TAG" --arg cert "$SEL_CERT" --arg key "$SEL_KEY" || jq_ok=0
                ;;
            5)
                IS_ARGO=1
                local UUID
                UUID=$(get_uuid) || return 1
                local ARGO_DOMAIN
                ARGO_DOMAIN=$(get_domain "请输入 Argo 隧道公共域名（需在 Cloudflare 配置）" "") || return 1
                local ARGO_IP
                ARGO_IP=$(get_domain "请输入 Argo 连接域名/IP（可选优选地址）" "$ARGO_DOMAIN" "true") || return 1

                local ARGO_TOKEN=""
                printf '%s\n' '需要安装连接器命令中的完整 Tunnel Token；隧道 ID 和 VLESS 用户 UUID 不能代替 Token。' >&2
                while true; do
                    ask "请输入完整 Cloudflare Tunnel Token（非隧道 ID）: " ARGO_TOKEN
                    if valid_tunnel_token "$ARGO_TOKEN"; then break; fi
                    echo '[错误] 不是有效的 Tunnel Token；请复制安装连接器命令中的 Token 本身，不要填 UUID、API Token 或整条命令。' >&2
                    if [ "$NON_INTERACTIVE" = 1 ]; then restore_config_and_service; return 1; fi
                done
                printf '[必须配置] Cloudflare 公共域名 %s → HTTP → http://127.0.0.1:%s；WebSocket 路径 /argo。脚本不创建云端映射。\n' "$ARGO_DOMAIN" "$PORT" >&2

                save_secret "ARGO_IP_${PORT}" "$ARGO_IP" || { restore_config_and_service || return 1; return 1; }
                save_secret "ARGO_DOMAIN_${PORT}" "$ARGO_DOMAIN" || { restore_config_and_service || return 1; return 1; }

                if ! apply_jq_config '.inbounds += [{"type":"vless","tag":$tag,"listen":"127.0.0.1","listen_port":$p,"users":[{"uuid":$uuid}],"transport":{"type":"ws","path":"/argo"}}]' \
                --argjson p "$PORT" --arg uuid "$UUID" --arg tag "$TAG"; then
                    jq_ok=0
                else
                    local CF_FAILED=0 CF_BIN CF_NEW=0
                    if [ -x /usr/local/lib/onebox/cloudflared ] && [ ! -L /usr/local/lib/onebox/cloudflared ]; then
                        CF_BIN=/usr/local/lib/onebox/cloudflared
                    else
                        CF_BIN=$(type -P cloudflared) || CF_BIN=""
                    fi
                    if [ -z "$CF_BIN" ] && { [ -e /usr/local/lib/onebox/cloudflared ] || [ -L /usr/local/lib/onebox/cloudflared ]; }; then
                        echo '[错误] cloudflared 目标路径异常，拒绝覆盖。' >&2
                        restore_config_and_service || return 1
                        return 1
                    fi
                    if [ -z "$CF_BIN" ]; then
                        CF_BIN=/usr/local/lib/onebox/cloudflared
                        echo -e "${CYAN}[信息] 正在下载 cloudflared 组件...${PLAIN}"
                        local TMP_CF
                        local cf_arch="$CF_ARCH"
                        [ -n "$cf_arch" ] || { echo "[错误] 此架构无 cloudflared 发布物。" >&2; restore_config_and_service; return 1; }
                        TMP_CF=$(mktemp) || { restore_config_and_service; return 1; }
                        SB_OWNED_TEMP_FILES+=("$TMP_CF")
                        if run_step "下载 cloudflared" fetch_url "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-${cf_arch}" "$TMP_CF"; then
                            if ! chmod 755 "$TMP_CF" ||
                               ! chown 0:0 "$TMP_CF" ||
                               ! mv -n "$TMP_CF" /usr/local/lib/onebox/cloudflared; then
                                rm -f "$TMP_CF"
                                CF_FAILED=1
                            elif [ -e "$TMP_CF" ]; then
                                rm -f "$TMP_CF"
                                CF_FAILED=1
                            else
                                CF_NEW=1
                            fi
                        else
                            echo -e "${RED}[错误] 下载 cloudflared 失败！${PLAIN}"
                            rm -f "$TMP_CF"
                            CF_FAILED=1
                        fi
                    fi

                    if [[ ! "$CF_BIN" =~ ^/[A-Za-z0-9_./-]+$ ]] ||
                       [ ! -f "$CF_BIN" ] || [ ! -x "$CF_BIN" ]; then
                        echo 'cloudflared 路径无效，拒绝创建服务。' >&2
                        CF_FAILED=1
                    elif [ "$CF_FAILED" = 0 ] && ! "$CF_BIN" --version >/dev/null 2>&1; then
                        echo 'cloudflared 无法运行，拒绝创建服务。' >&2
                        CF_FAILED=1
                    fi
                    if [ "$CF_FAILED" = 0 ] && ! "$CF_BIN" tunnel run --help 2>&1 | grep -q -- '--token-file'; then
                        echo '[错误] cloudflared 不支持 --token-file；请升级到 2025.4.0 或更新版本后重试。' >&2
                        CF_FAILED=1
                    fi
                    if [ "$CF_FAILED" = 0 ] && [ "$CF_NEW" = 1 ]; then
                        if ! record_cloudflared_owner "$CF_BIN"; then
                            echo '[提示] 安装归属登记失败，组件将按非受管文件保留。' >&2
                            CF_FAILED=1
                        fi
                    fi
                    if [ "$CF_FAILED" = 0 ]; then
                        create_argo_service "$TAG" "$CF_BIN" "$ARGO_TOKEN" || CF_FAILED=1
                    fi
                    if [ "$CF_FAILED" -ne 0 ]; then
                        if [ "${CONFIG_TX_ARGO_PENDING:-}" = "$TAG" ] && ! cleanup_created_argo_service "$TAG"; then
                            echo '隧道清理失败，停止操作；请检查服务与事务备份。' >&2
                            return 1
                        fi
                        restore_config_and_service || return 1
                        echo '隧道创建失败，节点配置已恢复。' >&2
                        return 1
                    fi
                fi
                ;;
            6)
                local SS_METHOD
                SS_METHOD=$(get_ss_method) || return 1
                local SS_DEFAULT_PASS
                SS_DEFAULT_PASS=$(get_ss_password "$SS_METHOD") || return 1
                local PASS
                while true; do
                    ask "请输入SS密码 [默认按方法自动生成]: " PASS
                    PASS=${PASS:-$SS_DEFAULT_PASS}
                    if get_ss_pass_valid "$SS_METHOD" "$PASS"; then break; fi
                    echo -e "${RED}[错误] 错误：$SS_METHOD 要求 base64 密钥且长度精确(16/32字节)，请重新输入！${PLAIN}" >&2
                done
                apply_jq_config '.inbounds += [{"type":"shadowsocks","tag":$tag,"listen":"::","listen_port":$p,"method":$m,"password":$pass}]' \
                --argjson p "$PORT" --arg m "$SS_METHOD" --arg pass "$PASS" --arg tag "$TAG" || jq_ok=0
                ;;
        esac

        if [ "$jq_ok" -eq 0 ]; then
            restore_config_and_service || return 1
            return 1
        fi

        if [ "$proto_idx" = 2 ] && [ -n "$hop_range" ] && [ "$hop_range" != off ]; then
            if ! hopping_set "$TAG" "$hop_range" "$hop_interval"; then
                restore_config_and_service || return 1
                return 1
            fi
        fi

        if ! restart_service; then
            echo '节点启动失败，正在清理本次隧道并恢复配置。' >&2
            if [ "$IS_ARGO" -eq 1 ]; then
                cleanup_created_argo_service "$TAG" || {
                    echo '隧道清理失败，保留事务信息；请先处理残留服务。' >&2
                    return 1
                }
            fi
            restore_config_and_service || return 1
            return 1
        fi

        commit_config || return 1

        if [ -n "$f_proto" ]; then
            echo ""
            ask "是否自动放行端口？(y/n) [默认: y]: " auto_fw
            if [[ "${auto_fw:-y}" == "y" || "${auto_fw:-y}" == "Y" ]]; then
                open_fw_port "$PORT" "$f_proto" || return 1
            fi
        fi

        print_config_detail "$TAG"
        if [ "$IS_ARGO" = 1 ]; then
            printf '[提示] 连接器已连上 Cloudflare；请确认 %s 的云端映射为 http://127.0.0.1:%s。\n' "$ARGO_DOMAIN" "$PORT"
        fi
        return 0
}

menu_node_snapshot() {
    if tsubasa_is_tag "$1"; then
        tsubasa_load_state || return 1
        jq -ceS '.node + {type:"tsubasa"}' <<< "$TSUBASA_STATE"
        return
    fi
    jq -ceS --arg tag "$1" '[.inbounds[] | select(.tag == $tag)] | select(length == 1) | .[0]' "$CONFIG_FILE"
}

menu_check_node_snapshot() {
    local node
    if node=$(menu_node_snapshot "$1") && [ "$node" = "$2" ]; then return 0; fi
    printf '[错误] 节点 %s 已被其他操作修改或移除，请重新选择。\n' "$1" >&2
    return 1
}

menu_edit_node() {
    local TAG node info TYPE IS_REALITY IS_ARGO action mod_idx
    while true; do
        ui_clear
        echo -e "选择: 更改节点\n"
        require_config readonly || { pause; return 1; }
        select_inbound || return 0

        while true; do
            node=$(menu_node_snapshot "$TAG") || break
            info=$(jq -r '[.type, (.tls.reality.enabled == true), (.transport.type == "ws")] | @tsv' <<< "$node") || break
            IFS=$'\t' read -r TYPE IS_REALITY IS_ARGO <<< "$info"
            if [ "$TYPE" = tsubasa ]; then
                ui_clear
                echo -e "\n当前选中: ${YELLOW}$TAG${PLAIN} (Tsubasa / Yamabiko)"
                echo -e " 1) 更改连接密码"
                echo -e " 2) 更改监听端口"
                echo -e " 3) 更改节点名称"
                echo -e " 4) 更改伪装模式 (QUIC / 关闭)"
                echo -e " 5) 更改 QUIC 伪装域名"
                echo -e " 6) 更改传输方式 (udp / auto)"
                echo -e " 7) 更改 UDP 监听端口范围"
                echo -e " 8) 更改 TUN 网关地址"
                echo -e " 0) 返回\n"
                action=''
                while [ -z "$action" ]; do
                    ask '请选择: ' mod_idx
                    case "$mod_idx" in
                        1) action=pass ;;
                        2) action=port ;;
                        3) action=tag ;;
                        4) action=look ;;
                        5) action=sni ;;
                        6) action=transport ;;
                        7) action=listen_ports ;;
                        8) action=tun_addr ;;
                        0) break ;;
                        *) echo -e "${RED}[错误] 输入错误，请重新选择！${PLAIN}" ;;
                    esac
                done
                [ -n "$action" ] || break
                menu_action edit "$TAG" "$node" "$action"
                pause
                break
            fi
            ui_clear
            echo -e "\n当前选中: ${YELLOW}$TAG${PLAIN}"
            if [ "$TYPE" == "vless" ]; then
                echo -e " 1) 更改 UUID"
                echo -e " 2) 更改端口"
                echo -e " 3) 更改节点名称"
                if [ "$IS_REALITY" = true ]; then echo -e " 4) 更改伪装域名"
                elif [ "$IS_ARGO" = true ]; then echo -e " 4) 更改优选域名/IP"; fi
            elif [[ "$TYPE" == "hysteria2" || "$TYPE" == "anytls" || "$TYPE" == "tuic" || "$TYPE" == "shadowsocks" ]]; then
                echo -e " 1) 更改主密钥/密码"
                echo -e " 2) 更改端口"
                echo -e " 3) 更改节点名称"
                if [ "$TYPE" != "shadowsocks" ]; then echo -e " 4) 更改证书类型 (域名/自签)"; fi
                if [ "$TYPE" = hysteria2 ]; then echo ' 5) 设置 / 关闭端口跳跃'; fi
            else
                echo -e "${RED}[错误] 不支持修改的协议类型${PLAIN}"
                pause
                break
            fi

            echo -e " 0) 返回\n"
            action=''
            while [ -z "$action" ]; do
                ask '请选择: ' mod_idx
                case "$mod_idx" in
                    1) if [ "$TYPE" = vless ]; then action=uuid; else action=pass; fi ;;
                    2) action=port ;;
                    3) action=tag ;;
                    4)
                        case "$TYPE:$IS_REALITY:$IS_ARGO" in
                            vless:true:*) action=sni ;;
                            vless:false:true) action=argo_ip ;;
                            hysteria2:*|anytls:*|tuic:*) action=cert ;;
                        esac ;;
                    5) [ "$TYPE" != hysteria2 ] || action=hopping ;;
                    0) break ;;
                esac
                [ -n "$action" ] || echo -e "${RED}[错误] 输入错误，请重新选择！${PLAIN}"
            done
            [ -n "$action" ] || break
            if menu_action edit "$TAG" "$node" "$action" && [ "$action" = tag ]; then
                pause
                break
            fi
            pause
        done
    done
}

tsubasa_apply_state() {
    local state="$1" new_password="${2:-}" current_password candidate
    tsubasa_validate_state_json "$state" || return 1
    load_secrets || return 1
    current_password="${TSUBASA_PASSWORD:-}"
    [ -n "$current_password" ] || { printf '[错误] 缺少现有 Tsubasa 密码，无法安全更新。\n' >&2; return 1; }
    [ -n "$new_password" ] || new_password="$current_password"
    [[ "$new_password" != *$'\n'* && "$new_password" != *$'\r'* && "$new_password" != *"'"* && "$new_password" =~ [^[:space:]] ]] || {
        printf '[错误] Tsubasa 密码不能包含换行或单引号，且不能全为空白。\n' >&2
        return 2
    }
    candidate=$(mktemp "$CONFIG_DIR/.tsubasa-config.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$candidate")
    tsubasa_render_config "$candidate" "$state" "$new_password" || { rm -f "$candidate"; return 1; }
    tsubasa_validate_config "$candidate" 127.0.0.1 || { rm -f "$candidate"; return 1; }
    backup_config || { rm -f "$candidate"; return 1; }
    CONFIG_TX_TSUBASA_CHANGED=1
    if [ "$new_password" != "$current_password" ] && ! save_secret TSUBASA_PASSWORD "$new_password"; then
        rm -f "$candidate"
        restore_config_and_service || return 1
        return 1
    fi
    if ! tsubasa_write_state "$state" || ! mv -f "$candidate" "$TSUBASA_CONFIG_FILE"; then
        rm -f "$candidate"
        restore_config_and_service || return 1
        return 1
    fi
    if ! tsubasa_restart_service; then
        printf '[错误] Tsubasa 更新后启动失败，正在恢复原配置。\n' >&2
        restore_config_and_service || return 1
        return 1
    fi
    commit_config || return 1
    TSUBASA_PASSWORD="$new_password"
}

modify_tsubasa_config() {
    local tag="$1" node="$2" action="$3"
    local current_state port end_port transport look sni tun_addr version new_tag
    local new_port new_end new_transport new_look new_sni new_tun new_password=""
    local answer span p auto_fw current_snapshot
    tsubasa_load_state || return 1
    load_secrets || return 1
    [ -n "${TSUBASA_PASSWORD:-}" ] || { printf '[错误] 缺少现有 Tsubasa 密码。\n' >&2; return 1; }
    current_snapshot=$(jq -cS '.node + {type:"tsubasa"}' <<< "$TSUBASA_STATE") || return 1
    node=$(jq -cS '.' <<< "$node") || return 1
    [ "$current_snapshot" = "$node" ] || { printf '[错误] Tsubasa 节点已被其他操作修改。\n' >&2; return 1; }
    current_state="$TSUBASA_STATE"
    port=$(jq -r '.node.port' <<< "$current_state")
    end_port=$(jq -r '.node.end_port' <<< "$current_state")
    transport=$(jq -r '.node.transport' <<< "$current_state")
    look=$(jq -r '.node.look' <<< "$current_state")
    sni=$(jq -r '.node.sni // ""' <<< "$current_state")
    tun_addr=$(jq -r '.node.tun_addr' <<< "$current_state")
    version=$(jq -r '.node.version' <<< "$current_state")
    new_tag="$tag" new_port="$port" new_end="$end_port" new_transport="$transport"
    new_look="$look" new_sni="$sni" new_tun="$tun_addr"

    case "$action" in
        pass)
            new_password=$(get_pass) || return 1
            ;;
        port)
            while true; do
                ask "请输入新的 UDP 监听端口 [默认随机]: " new_port
                new_port=${new_port:-$(rand_port)}
                [[ "$new_port" =~ ^[1-9][0-9]{0,4}$ ]] && [ "$new_port" -le 65535 ] || {
                    echo '[错误] 端口必须为 1-65535。'
                    continue
                }
                span=$((end_port - port))
                new_end=$((new_port + span))
                valid_tsubasa_ports "$new_port" "$new_end" || { echo '[错误] 端口范围无效。'; continue; }
                if ! tsubasa_check_edited_port_range "$new_port" "$new_end" "$port" "$end_port" "$tag"; then continue; fi
                break
            done
            ;;
        tag)
            while true; do
                ask "请输入新的节点名称: " new_tag
                if [[ "$new_tag" =~ ^[A-Za-z0-9_-]{1,128}$ ]] &&
                   ! jq -e --arg tag "$new_tag" '.inbounds[] | select(.tag == $tag)' "$CONFIG_FILE" >/dev/null 2>&1; then
                    break
                fi
                echo '[错误] 名称为空、格式错误或已存在。'
            done
            ;;
        look)
            while true; do
                ask "伪装方式 quic|off [当前: $look]: " answer
                answer=${answer:-$look}
                case "$answer" in quic|off) new_look="$answer"; break ;; *) echo '请输入 quic 或 off。' ;; esac
            done
            [ "$new_look" = quic ] || new_sni=""
            ;;
        sni)
            [ "$look" = quic ] || { printf '[错误] 当前伪装模式为 %s，不适用 QUIC 伪装域名。\n' "$look" >&2; return 1; }
            new_sni=""
            ;;
        transport)
            while true; do
                ask "传输方式 udp|auto [当前: $transport]: " answer
                answer=${answer:-$transport}
                case "$answer" in udp|auto) new_transport="$answer"; break ;; *) echo '请输入 udp 或 auto。' ;; esac
            done
            ;;
        listen_ports)
            ask "UDP 多端口范围 START-END，或 off 仅保留主端口 [当前: $port-$end_port]: " answer
            [ -n "$answer" ] || return 0
            if [ "$answer" = off ]; then
                new_end="$port"
            else
                [[ "$answer" == "$port"-* ]] && valid_tsubasa_ports "$port" "${answer##*-}" || {
                    printf '[错误] 范围必须以当前主端口 %s 开头，且最多 64 个端口。\n' "$port" >&2
                    return 1
                }
                new_end="${answer##*-}"
                tsubasa_check_edited_port_range "$port" "$new_end" "$port" "$end_port" "$tag" || return 1
            fi
            ;;
        tun_addr)
            while true; do
                ask "TUN 网关地址 [当前: $tun_addr]: " answer
                answer=${answer:-$tun_addr}
                if valid_tun_addr "$answer"; then new_tun="$answer"; break; fi
                echo 'TUN 地址格式无效。'
            done
            ;;
        *) return 2 ;;
    esac

    if [ "$new_look" = quic ]; then
        if [ -n "$new_sni" ] && ! tsubasa_sni_allowed_host "$new_sni"; then
            printf '[错误] 当前 QUIC 伪装域名不符合新策略，请重新优选：%s\n' "$new_sni" >&2
            new_sni=""
        fi
        while [ -z "$new_sni" ] || ! tsubasa_sni_allowed_host "$new_sni"; do
            resolve_reality_sni new_sni || return $?
        done
    else
        new_sni=""
    fi

    local new_state
    new_state=$(tsubasa_build_state "$new_tag" "$new_port" "$new_end" "$new_transport" "$new_look" "$new_sni" "$new_tun" "$version") || return 1
    tsubasa_apply_state "$new_state" "$new_password" || return 1

    if [ "$new_port" != "$port" ] || [ "$new_end" != "$end_port" ]; then
        for ((p=port; p<=end_port; p++)); do
            if close_fw_port "$p" udp; then
                remove_fw_record "$p" udp || return 1
            else
                printf '[提示] 旧端口 %s/udp 规则未完全清理，记录已保留。\n' "$p" >&2
            fi
        done
        ask "是否自动放行新的 UDP 端口？(y/n) [默认: y]: " auto_fw
        if [[ "${auto_fw:-y}" = y || "${auto_fw:-y}" = Y ]]; then
            for ((p=new_port; p<=new_end; p++)); do
                open_fw_port "$p" udp || return 1
            done
        fi
    fi
    printf '[完成] Tsubasa 节点 %s 已更新。\n' "$new_tag"
}

modify_config() {
            local TAG="$1" node="$2" action="$3" TYPE OLD_PORT
            TYPE=$(jq -er '.type' <<< "$node") || return 1
            if [ "$TYPE" = tsubasa ]; then
                modify_tsubasa_config "$TAG" "$node" "$action"
                return $?
            fi
            OLD_PORT=$(jq -er '.listen_port' <<< "$node") || return 1
            load_secrets || return 1
            if [ "$action" = hopping ]; then
                local hop_range
                ask 'UDP 跳跃范围（例如 20000-50000，off 关闭，回车取消）: ' hop_range
                [ -n "$hop_range" ] || return 0
                hopping_configure "$TAG" "$hop_range" 30
                return $?
            fi
            if [ "$action" == "argo_ip" ]; then
                local NEW_ARGO_IP argo_domain_key="ARGO_DOMAIN_${OLD_PORT}"
                NEW_ARGO_IP=$(get_domain "请输入新的 Argo 优选域名/IP" "${!argo_domain_key}" "true") || exit 1
                save_secret "ARGO_IP_${OLD_PORT}" "$NEW_ARGO_IP" || return 1
                echo -e "${GREEN}[完成] 优选域名/IP 已成功更改为: $NEW_ARGO_IP${PLAIN}"
                return 0
            fi

            if [ "$action" = cert ]; then
                prompt_cert_type || return 1
            fi
            backup_config || return 1

            if [ "$action" == "uuid" ] || [ "$action" == "pass" ]; then
                local NEW_AUTH
                if [ "$action" == "uuid" ]; then NEW_AUTH=$(get_uuid) || exit 1
                elif [ "$TYPE" == "shadowsocks" ]; then
                    local SS_METHOD_CUR
                    SS_METHOD_CUR=$(jq -r --arg tag "$TAG" '.inbounds[] | select(.tag==$tag) | .method // ""' "$CONFIG_FILE")
                    local SS_DEFAULT_PASS
                    SS_DEFAULT_PASS=$(get_ss_password "$SS_METHOD_CUR")
                    while true; do
                        ask "请输入新SS密码 [默认按方法自动生成]: " NEW_AUTH
                        NEW_AUTH=${NEW_AUTH:-$SS_DEFAULT_PASS}
                        if get_ss_pass_valid "$SS_METHOD_CUR" "$NEW_AUTH"; then break; fi
                        echo -e "${RED}[错误] 错误：$SS_METHOD_CUR 要求 base64 密钥且长度精确(16/32字节)，请重新输入！${PLAIN}" >&2
                    done
                else
                    NEW_AUTH=$(get_pass) || exit 1
                fi

                if [ "$action" == "uuid" ]; then
                    if ! apply_jq_config '(.inbounds[] | select(.tag==$tag) | .users[0].uuid) = $auth' --arg tag "$TAG" --arg auth "$NEW_AUTH"; then
                        restore_config_and_service
                        return 1
                    fi
                else
                    local PASS_FILTER='(.inbounds[] | select(.tag==$tag) | .users[0].password) = $auth'
                    if [ "$TYPE" == "shadowsocks" ]; then PASS_FILTER='(.inbounds[] | select(.tag==$tag) | .password) = $auth'; fi
                    if ! apply_jq_config "$PASS_FILTER" --arg tag "$TAG" --arg auth "$NEW_AUTH"; then
                        restore_config_and_service
                        return 1
                    fi
                fi

                if ! restart_service; then
                    restore_config_and_service || return 1
                    echo -e "${RED}[错误] 操作失败，已还原配置！${PLAIN}"
                    return 1
                else
                    echo -e "${GREEN}[完成] 节点秘钥已更新！${PLAIN}"; commit_config || return 1
                fi

            elif [ "$action" == "cert" ]; then
                if [ -s "$SEL_CERT" ] && [ -s "$SEL_KEY" ]; then
                    if ! apply_jq_config '(.inbounds[] | select(.tag==$tag) | .tls.certificate_path) = $cert | (.inbounds[] | select(.tag==$tag) | .tls.key_path) = $key' \
                    --arg tag "$TAG" --arg cert "$SEL_CERT" --arg key "$SEL_KEY"; then
                        restore_config_and_service
                        return 1
                    fi

                    if ! restart_service; then
                        restore_config_and_service || return 1
                        echo -e "${RED}[错误] 操作失败，已还原配置！${PLAIN}"
                        return 1
                    else
                        echo -e "${GREEN}[完成] 节点 $TAG 的证书已更新！${PLAIN}"; commit_config || return 1
                    fi
                else
                    restore_config_and_service
                    return 1
                fi

            elif [ "$action" == "port" ]; then
                local f_proto=""
                local check_proto="tcp"
                local IS_ARGO=0
                if [[ "$TYPE" == "vless" && "$(jq -r --arg tag "$TAG" '.inbounds[] | select(.tag==$tag) | .transport.type // empty' "$CONFIG_FILE")" != "ws" ]]; then f_proto="tcp"; check_proto="tcp"
                elif [[ "$TYPE" == "vless" ]]; then f_proto=""; check_proto="tcp"; IS_ARGO=1
                elif [[ "$TYPE" == "hysteria2" || "$TYPE" == "tuic" ]]; then f_proto="udp"; check_proto="udp"
                elif [ "$TYPE" == "anytls" ]; then f_proto="tcp"; check_proto="tcp"
                elif [ "$TYPE" == "shadowsocks" ]; then f_proto="both"; check_proto="both"
                fi

                if [ "$IS_ARGO" -eq 1 ]; then
                    echo -e "\n${YELLOW}注意: 这是 Argo 节点，入口由 Cloudflare Tunnel 提供。${PLAIN}"
                    echo -e "${YELLOW}[提示] 改完本地端口后，必须去 Cloudflare Zero Trust 后台把该 Tunnel 的${PLAIN}"
                    echo -e "${YELLOW}[提示] Public Hostname (Ingress) 目标同步改成 http://127.0.0.1:<新端口>，${PLAIN}"
                    echo -e "${YELLOW}[提示] 否则节点会立即失效(隧道返回 502)。${PLAIN}"
                    ask "确认继续修改端口？(y/n) [默认: n]: " argo_go
                    if [[ "${argo_go:-n}" != "y" && "${argo_go:-n}" != "Y" ]]; then
                        commit_config || return 1
                        echo -e "${CYAN}[信息] 已取消。${PLAIN}"
                        return 0
                    fi
                fi

                local NEW_PORT
                while true; do
                    ask "请输入新端口 [默认随机]: " NEW_PORT
                    NEW_PORT=${NEW_PORT:-$(rand_port)}
                    if ! [[ "$NEW_PORT" =~ ^[1-9][0-9]{0,4}$ ]] || [ "$NEW_PORT" -lt 1 ] || [ "$NEW_PORT" -gt 65535 ]; then echo -e "${RED}[错误] 错误输入!${PLAIN}"; continue; fi
                    if [ "$NEW_PORT" != "$OLD_PORT" ] && check_port "$NEW_PORT" "$check_proto" "$TAG"; then echo -e "${RED}[错误] 端口占用!${PLAIN}"; continue; fi
                    break
                done
                warn_port_shared "$NEW_PORT" "$check_proto" "$TAG"

                if ! apply_jq_config '(.inbounds[] | select(.tag==$tag) | .listen_port) = $p' --arg tag "$TAG" --argjson p "$NEW_PORT"; then
                    restore_config_and_service
                    return 1
                fi

                load_secrets
                local IS_REALITY_NODE
                IS_REALITY_NODE=$(jq -r --arg tag "$TAG" '[.inbounds[] | select(.tag==$tag) | .tls.reality.enabled] | .[0] // false' "$CONFIG_FILE" 2>/dev/null)
                [ "$IS_REALITY_NODE" == "true" ] && IS_REALITY_NODE=1 || IS_REALITY_NODE=0
                if [ "$(jq -r --arg tag "$TAG" '[.inbounds[] | select(.tag==$tag) | .transport.type] | .[0] // ""' "$CONFIG_FILE" 2>/dev/null)" == "ws" ]; then
                    IS_ARGO=1
                fi
                if [ "$IS_REALITY_NODE" -eq 1 ]; then
                    local var_pub="REALITY_PUB_${OLD_PORT}"
                    local PUB="${!var_pub}"
                    if [ -n "$PUB" ]; then
                        save_secret "REALITY_PUB_${NEW_PORT}" "$PUB" || { restore_config_and_service || return 1; return 1; }
                    fi
                fi
                if [ "$IS_ARGO" -eq 1 ]; then
                    local var_ip="ARGO_IP_${OLD_PORT}"
                    local var_dom="ARGO_DOMAIN_${OLD_PORT}"
                    local A_IP="${!var_ip}"
                    local A_DOM="${!var_dom}"
                    if [ -n "$A_IP" ]; then
                        save_secret "ARGO_IP_${NEW_PORT}" "$A_IP" || { restore_config_and_service || return 1; return 1; }
                    fi
                    if [ -n "$A_DOM" ]; then
                        save_secret "ARGO_DOMAIN_${NEW_PORT}" "$A_DOM" || { restore_config_and_service || return 1; return 1; }
                    fi
                fi

                local SEC_TYPE=""
                [ "$IS_REALITY_NODE" -eq 1 ] && SEC_TYPE="vless"
                if [ "$OLD_PORT" != "$NEW_PORT" ]; then
                    cleanup_node_secrets "$OLD_PORT" "$SEC_TYPE" "$IS_ARGO" || { restore_config_and_service || return 1; return 1; }
                fi
                if ! restart_service; then
                    restore_config_and_service || return 1
                    echo -e "${RED}[错误] 操作失败，已还原配置！${PLAIN}"
                    return 1
                else
                    commit_config || return 1

                    echo -e "${GREEN}[完成] 端口已更改为: $NEW_PORT${PLAIN}"

                    if [ -n "$f_proto" ] && [ "$OLD_PORT" != "$NEW_PORT" ]; then
                        if close_fw_port "$OLD_PORT" "$f_proto"; then
                            remove_fw_record "${OLD_PORT}" "$f_proto" || return 1
                        else
                            echo '旧端口规则清理未完成，记录已保留。' >&2
                        fi
                        ask "是否自动放行新端口？(y/n) [默认: y]: " auto_fw
                        if [[ "${auto_fw:-y}" == "y" || "${auto_fw:-y}" == "Y" ]]; then open_fw_port "$NEW_PORT" "$f_proto"; fi
                    fi

                    if [ "$IS_ARGO" -eq 1 ]; then
                        echo -e "\n${YELLOW}【重要警告】: 您修改了 Argo 节点的本地端口！\n请务必前往 Cloudflare Zero Trust 后台，将对应 Tunnel 的 Public Hostname (Ingress) 映射目标同步更改为 http://127.0.0.1:${NEW_PORT}，否则节点将无法连接！${PLAIN}\n"
                    fi
                fi

            elif [ "$action" == "tag" ]; then
                local NEW_TAG=""
                while true; do
                    ask "请输入新的节点名称: " NEW_TAG
                    NEW_TAG=${NEW_TAG// /-}
                    if [ -z "$NEW_TAG" ]; then echo -e "${RED}[错误] 不能为空!${PLAIN}"; continue; fi
                    if ! [[ "$NEW_TAG" =~ ^[a-zA-Z0-9_-]+$ ]]; then echo -e "${RED}[错误] 错误：节点名称仅限字母、数字、短横线和下划线！${PLAIN}"; continue; fi
                    if jq -e --arg tag "$NEW_TAG" '.inbounds[] | select(.tag == $tag)' "$CONFIG_FILE" >/dev/null 2>&1; then echo -e "${RED}[错误] 名称已存在！${PLAIN}"; continue; fi
                    break
                done

                local IS_ARGO
                IS_ARGO=$(jq -r --arg tag "$TAG" '[.inbounds[] | select(.tag==$tag) | .transport.type] | .[0] // ""' "$CONFIG_FILE" 2>/dev/null)
                [ "$IS_ARGO" == "ws" ] && IS_ARGO=1 || IS_ARGO=0

                if ! apply_jq_config '(.inbounds[] | select(.tag==$tag) | .tag) = $newtag' --arg tag "$TAG" --arg newtag "$NEW_TAG"; then
                    restore_config_and_service
                    return 1
                fi
                if [ -e "$HOPPING_FILE" ]; then
                    hopping_load || return 1
                    HOPPING_STATE=$(jq -c --arg old "$TAG" --arg new "$NEW_TAG" 'if has($old) then .[$new]=.[$old] | del(.[$old]) else . end' <<< "$HOPPING_STATE") || return 1
                    hopping_write || return 1
                fi

                if ! restart_service; then
                    restore_config_and_service || return 1
                    echo -e "${RED}[错误] 操作失败，已还原配置！${PLAIN}"
                    return 1
                else
                    if [ "$IS_ARGO" -eq 1 ]; then
                        if ! rename_argo_service "$TAG" "$NEW_TAG"; then
                            restore_config_and_service || return 1
                            printf '%s\n' 'Argo 服务重命名失败，节点名称已恢复。' >&2
                            return 1
                        fi
                    fi
                    echo -e "${GREEN}[完成] 节点名称已成功更改为: $NEW_TAG${PLAIN}"
                    commit_config || return 1
                fi

            elif [ "$action" == "sni" ]; then
                local NEW_SNI
                resolve_reality_sni NEW_SNI || { restore_config_and_service || return 1; return 1; }

                if ! apply_jq_config '(.inbounds[] | select(.tag==$tag) | .tls.server_name) = $sni | (.inbounds[] | select(.tag==$tag) | .tls.reality.handshake.server) = $sni' \
                --arg tag "$TAG" --arg sni "$NEW_SNI"; then
                    restore_config_and_service
                    return 1
                fi

                if ! restart_service; then
                    restore_config_and_service || return 1
                    echo -e "${RED}[错误] 操作失败，已还原配置！${PLAIN}"
                    return 1
                else
                    echo -e "${GREEN}[完成] 伪装域名已成功更改为: $NEW_SNI${PLAIN}"
                    commit_config || return 1
                fi
            fi
}

menu_delete_node() {
    local TAG node confirmed
    while true; do
        ui_clear
        echo -e "选择: 删除节点\n"
        require_config readonly || { pause; return 1; }
        select_inbound || return 0
        node=$(menu_node_snapshot "$TAG") || { printf '[错误] 无法确认节点 %s，请重新选择。\n' "$TAG" >&2; pause; continue; }
        ask "确认删除节点 $TAG？(y/n) [默认: n]: " confirmed
        case "$confirmed" in y|Y) menu_action delete "$TAG" "$node"; pause ;; esac
    done
}

del_tsubasa_config() {
    local tag="$1" port end_port p
    tsubasa_load_state || return 1
    [ "$(jq -r '.node.tag' <<< "$TSUBASA_STATE")" = "$tag" ] || return 1
    port=$(jq -r '.node.port' <<< "$TSUBASA_STATE")
    end_port=$(jq -r '.node.end_port' <<< "$TSUBASA_STATE")
    backup_config || return 1
    CONFIG_TX_TSUBASA_CHANGED=1
    if ! tsubasa_remove_service; then
        printf '[错误] Tsubasa 服务清理失败，正在恢复。\n' >&2
        restore_config_and_service || return 1
        return 1
    fi
    if ! rm -f -- "$TSUBASA_STATE_FILE" "$TSUBASA_CONFIG_FILE" || ! remove_secret TSUBASA_PASSWORD; then
        restore_config_and_service || return 1
        return 1
    fi
    commit_config || return 1
    for ((p=port; p<=end_port; p++)); do
        if close_fw_port "$p" udp; then
            remove_fw_record "$p" udp || return 1
        else
            printf '[提示] 端口 %s/udp 防火墙规则未完全清理，记录已保留。\n' "$p" >&2
            if [ "$NON_INTERACTIVE" = 1 ]; then return 1; fi
        fi
    done
    printf '[完成] Tsubasa 节点 %s 已删除。\n' "$tag"
}

del_config() {
        local TAG="${1:-$CLI_TAG}"
        if tsubasa_is_tag "$TAG"; then
            del_tsubasa_config "$TAG"
            return $?
        fi
        local TYPE
        TYPE=$(jq -er --arg tag "$TAG" '.inbounds[] | select(.tag==$tag) | .type' "$CONFIG_FILE") || return 1
        local PORT
        PORT=$(jq -r --arg tag "$TAG" '.inbounds[] | select(.tag==$tag) | .listen_port' "$CONFIG_FILE")
        local IS_ARGO
        IS_ARGO=$(jq -r --arg tag "$TAG" '[.inbounds[] | select(.tag==$tag) | .transport.type] | .[0] // ""' "$CONFIG_FILE" 2>/dev/null)
        [ "$IS_ARGO" == "ws" ] && IS_ARGO=1 || IS_ARGO=0

        backup_config || return 1

        if [ "$IS_ARGO" = 1 ] && ! backup_argo_service_for_delete "$TAG"; then
            printf '[错误] 无法完整备份隧道服务及 Token，已取消删除。\n' >&2
            restore_config_and_service || return 1
            return 1
        fi

        if ! apply_jq_config 'del(.inbounds[] | select(.tag == $tag))' --arg tag "$TAG"; then
            restore_config_and_service
            return 1
        fi
        if [ -e "$HOPPING_FILE" ]; then
            hopping_load || return 1
            HOPPING_STATE=$(jq -c --arg tag "$TAG" 'del(.[$tag])' <<< "$HOPPING_STATE") || return 1
            hopping_write || return 1
        fi

        if ! cleanup_node_secrets "$PORT" "$TYPE" "$IS_ARGO"; then
            restore_config_and_service || return 1
            return 1
        fi
        if ! restart_service; then
            restore_config_and_service || return 1
            echo -e "${RED}[错误] 删除失败：配置已还原，内核未能正常重启！${PLAIN}"
            return 1
        fi

        if [ "$IS_ARGO" = 1 ]; then
            if ! cleanup_created_argo_service_impl "$TAG" || ! unregister_argo_service "cloudflared-$TAG"; then
                printf '[错误] 隧道删除未完成，正在恢复节点、服务与 Token。\n' >&2
                if ! restore_config_and_service; then
                    CONFIG_TX_BLOCKED=1
                    printf '[错误] 隧道恢复失败，完整备份保留在 %s。\n' "$CONFIG_TX_DIR" >&2
                fi
                return 1
            fi
        fi
        commit_config || return 1

        local f_proto=""
        if [[ "$TYPE" == "vless" && "$IS_ARGO" -eq 0 ]]; then f_proto="tcp"
        elif [[ "$TYPE" == "hysteria2" || "$TYPE" == "tuic" ]]; then f_proto="udp"
        elif [ "$TYPE" == "anytls" ]; then f_proto="tcp"
        elif [ "$TYPE" == "shadowsocks" ]; then f_proto="both"
        fi

        if [ -n "$f_proto" ]; then
            if close_fw_port "$PORT" "$f_proto"; then
                remove_fw_record "${PORT}" "$f_proto" || return 1
            else
                echo '节点已删除，但防火墙规则及记录保留，请手动核查。' >&2
                [ "$NON_INTERACTIVE" = 0 ] || return 1
            fi
        fi

        local INBOUND_COUNT
        INBOUND_COUNT=$(jq '.inbounds | length' "$CONFIG_FILE")
        if [ "$INBOUND_COUNT" -eq 0 ]; then
            echo -e "${GREEN}[完成] 配置 $TAG 已删除！检测到已无节点，内核已自动停止。${PLAIN}"
        else
            echo -e "${GREEN}[完成] 配置 $TAG 已删除！${PLAIN}"
        fi
        return 0
}

view_single_config() {
    while true; do
        ui_clear
        echo -e "选择: 单协议链接\n"
        require_config readonly || { pause; return 1; }
        select_inbound || return
        print_config_detail "$TAG"
        pause
    done
}

nodes_need_public_ip() {
    local tag="${1:-}"
    if tsubasa_state_present && { [ -z "$tag" ] || tsubasa_is_tag "$tag"; }; then return 0; fi
    jq -e --arg tag "$tag" 'any(.inbounds[];
      .tag != null and .tag != "dns-in" and
      ($tag == "" or .tag == $tag) and .transport.type != "ws" and
      ((.tls.certificate_path // "") | endswith("/real.cer") | not))' "$CONFIG_FILE" >/dev/null
}

show_all_links() {
    ui_clear
    echo -e "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"
    echo -e "🚀【 聚合节点 】节点信息如下：\n"
    require_config readonly || { pause; return 1; }

    local old_IFS=$IFS
    IFS=$'\n'
    read_all_tags || return 1
    IFS=$old_IFS

    if [ ${#TAGS[@]} -eq 0 ]; then
        echo -e "${RED}[错误] 未添加节点配置！${PLAIN}"
    else
        IP=""
        IP_LOOKUP_SKIPPED=0
        if nodes_need_public_ip; then get_ip || :; IP=$GLOBAL_IP; fi
        if [ "$IP_LOOKUP_SKIPPED" = 1 ]; then
            printf '[提示] 进程额度不足，已跳过分享链接生成；稍后重试，或用 onebox links --address 指定地址。\n'
        else
            for TAG in "${TAGS[@]}"; do
                build_share_url "$TAG" "$IP"
                printf '\n'
            done
        fi
    fi
    echo -e "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"
    pause
}

view_config() {
    while true; do
        ui_clear
        echo -e "选择: 查看节点\n"
        echo -e " 1) 单协议链接"
        echo -e " 2) 聚合链接"
        echo -e " 0) 返回\n"
        while true; do
            local v_idx
            ask "请选择 [0-2]: " v_idx
            case "$v_idx" in 1) view_single_config; break ;; 2) show_all_links; break ;; 0) return ;; *) echo -e "${RED}[错误] 输入错误!${PLAIN}" ;; esac
        done
    done
}

run_manage() {
    local run_idx=""
    while true; do
        ui_clear
        echo -e "选择: 运行管理\n"
        echo -e " 1) 启动"
        echo -e " 2) 停止"
        echo -e " 3) 重启"
        echo -e " 4) 只读体检"
        echo -e " 5) 查看最近服务日志"
        echo -e " 0) 返回\n"
        while true; do
            ask "请选择 [0-5]: " run_idx
            case "$run_idx" in
                1) menu_action service start; pause; break ;;
                2) menu_action service stop; pause; break ;;
                3) menu_action service restart; pause; break ;;
                4) cli_doctor; pause; break ;;
                5) CLI_LOG_SOURCE=service CLI_LINES=80 CLI_TAG="" cli_logs; pause; break ;;
                0) return ;;
                *) echo -e "${RED}[错误] 输入错误!${PLAIN}" ;;
            esac
        done
    done
}

menu_service_control() {
    case "$1" in
        stop)
            stop_all_services || return 1
            echo -e "${GREEN}[完成] 已停止${PLAIN}"
            return 0 ;;
        start)
            start_all_services || return 1
            echo -e "${GREEN}[完成] 已启动${PLAIN}"
            return 0 ;;
        restart) ;;
        *) return 2 ;;
    esac
    if restart_all_services; then
        echo -e "${GREEN}[完成] 已启动${PLAIN}"
    else
        echo -e "${RED}[错误] 节点服务启动失败，请检查配置。${PLAIN}" >&2
        return 1
    fi
}

update_manage() {
    while true; do
        ui_clear
        echo -e "选择: 更新\n"
        echo -e " 1) 更新 sing-box 内核"
        echo -e " 2) 更新脚本"
        echo -e " 3) 强制覆盖重装内核"
        echo -e " 0) 返回\n"
        local up_idx
        ask "请选择 [0-3]: " up_idx
        case "$up_idx" in
            1) menu_action update-kernel latest; pause ;;
            2) if menu_action update-script; then exit 0; fi; pause ;;
            3) menu_action update-kernel force; pause ;;
            0) return ;;
            *) echo -e "${RED}[错误] 输入错误!${PLAIN}"; sleep 1 ;;
        esac
    done
}

menu_update_kernel() {
    local mode="$1" current version confirmation
    if [ -f "$CONFIG_FILE" ]; then require_config readonly || return 1; fi
    ensure_deps jq curl wget tar gzip sha256sum ss || return 1
    echo -e "${CYAN}[信息] 正在检查更新，请稍候...${PLAIN}"
    version=$(get_latest_version)
    if [ "$mode" = force ]; then
        if [ -z "$version" ]; then
            ask '获取最新版本失败，请手动输入要安装的版本号 (如 1.10.1): ' version
            [ -n "$version" ] || { printf '[提示] 未输入版本号，已取消。\n'; return 0; }
        fi
    elif [ -z "$version" ]; then
        printf '[错误] 获取最新版本失败，请检查网络后重试。\n' >&2
        return 1
    fi
    [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+([.-][A-Za-z0-9.-]+)?$ ]] || {
        printf '[错误] 版本号格式错误，已取消。\n' >&2
        return 1
    }
    if [ "$mode" = force ]; then
        printf '将强制覆盖安装 v%s。\n' "$version"
        ask '确认继续？(y/n) [默认: y]: ' confirmation
        case "${confirmation:-y}" in y|Y) ;; *) printf '[提示] 已取消。\n'; return 0 ;; esac
    else
        current=$(kns_current_kernel_version) || current=''
        if [ "$current" = "$version" ]; then
            printf '[完成] 当前内核已是最新版本 v%s。\n' "$version"
            return 0
        fi
        printf '即将更新内核至 v%s。\n' "$version"
    fi
    install_kernel "$version" restart
}

BBR_STATE_DIR="/var/lib/onebox/bbr"
BBR_SYSCTL_FILE="/etc/sysctl.d/90-onebox-bbr.conf"
CLOUDFLARED_OWNER_FILE="/var/lib/onebox/cloudflared-owner"
bbr_state_valid() {
    local cc qdisc
    [ -f "$BBR_STATE_DIR/original" ] && [ ! -L "$BBR_STATE_DIR/original" ] || return 1
    [ -f "$BBR_STATE_DIR/managed.conf" ] || return 1
    { IFS= read -r cc && IFS= read -r qdisc; } < "$BBR_STATE_DIR/original" || return 1
    [[ "$cc" =~ ^[a-zA-Z0-9_-]+$ && "$qdisc" =~ ^[a-zA-Z0-9_-]+$ ]]
}

bbr_rollback_runtime() {
    local cc="$1" qdisc="$2" actual_cc actual_qdisc failed=0
    sysctl -q -w "net.ipv4.tcp_congestion_control=$cc" || failed=1
    sysctl -q -w "net.core.default_qdisc=$qdisc" || failed=1
    actual_cc=$(sysctl -n net.ipv4.tcp_congestion_control) || failed=1
    actual_qdisc=$(sysctl -n net.core.default_qdisc) || failed=1
    if [ "$actual_cc" != "$cc" ] || [ "$actual_qdisc" != "$qdisc" ]; then failed=1; fi
    if [ "$failed" = 0 ]; then
        printf '[提示] 恢复失败，已撤回本次运行参数修改。\n' >&2
    else
        printf '[错误] 撤回未完成；当前算法=%s，队列=%s；备份=%s\n' "$actual_cc" "$actual_qdisc" "$BBR_STATE_DIR" >&2
    fi
    return "$failed"
}

bbr_check_conflicts() {
    local f dir rc
    local pattern='^[[:space:]]*-?[[:space:]]*net[./](core[./]default_qdisc|ipv4[./]tcp_congestion_control)[[:space:]]*='
    local -a files=(/etc/sysctl.conf)
    local -a found=()
    for dir in /etc/sysctl.d /run/sysctl.d /usr/local/lib/sysctl.d /usr/lib/sysctl.d /lib/sysctl.d; do
        for f in "$dir"/*.conf; do
            [ -e "$f" ] || [ -L "$f" ] || continue
            [ "$f" = "$BBR_SYSCTL_FILE" ] && continue
            files+=("$f")
        done
    done
    for f in "${files[@]}"; do
        [ -e "$f" ] || [ -L "$f" ] || continue
        grep -nE "$pattern" "$f" >/dev/null 2>&1
        rc=$?
        if [ "$rc" = 0 ]; then
            printf '[提示] 检测到外部网络配置：%s\n' "$f" >&2
            found+=("$f")
        elif [ "$rc" != 1 ]; then
            printf '[错误] 无法检查网络配置：%s\n' "$f" >&2
            return 1
        fi
    done
    if [ "${#found[@]}" -gt 0 ]; then
        printf '[错误] 请先手动处理上述 sysctl 冲突，再启用 BBR；外部配置未修改。\n' >&2
        return 1
    fi
    return 0
}

restore_managed_bbr() {
    local cc qdisc old_cc old_qdisc failed=0
    bbr_state_valid || return 1
    [ ! -L "$BBR_SYSCTL_FILE" ] || return 1
    if [ -e "$BBR_SYSCTL_FILE" ] &&
       ! cmp -s "$BBR_STATE_DIR/managed.conf" "$BBR_SYSCTL_FILE"; then return 1; fi
    { IFS= read -r cc && IFS= read -r qdisc; } < "$BBR_STATE_DIR/original" || return 1
    old_cc=$(sysctl -n net.ipv4.tcp_congestion_control) || return 1
    old_qdisc=$(sysctl -n net.core.default_qdisc) || return 1
    sysctl -q -w "net.core.default_qdisc=$qdisc" || failed=1
    if [ "$failed" = 0 ]; then
        sysctl -q -w "net.ipv4.tcp_congestion_control=$cc" || failed=1
    fi
    [ "$(sysctl -n net.core.default_qdisc)" = "$qdisc" ] || failed=1
    [ "$(sysctl -n net.ipv4.tcp_congestion_control)" = "$cc" ] || failed=1
    if [ "$failed" != 0 ]; then
        bbr_rollback_runtime "$old_cc" "$old_qdisc" || :
        return 1
    fi
    if ! rm -f -- "$BBR_SYSCTL_FILE"; then
        bbr_rollback_runtime "$old_cc" "$old_qdisc" || :
        return 1
    fi
    rm -rf -- "$BBR_STATE_DIR" || return 1
    return 0
}
offer_bbr_restore() {
    local reply cc qdisc
    if [ ! -d "$BBR_STATE_DIR" ]; then
        if [ -e /etc/sysctl.d/99-bbr.conf ] || [ -f "$CONFIG_DIR/.sysctl_backup" ]; then
            printf '[提示] 无 BBR+FQ 修改记录，保持当前设置。\n'
        fi
        return 0
    fi
    if ! bbr_state_valid; then
        printf '[错误] BBR 恢复记录不完整，保留设置和记录：%s\n' "$BBR_STATE_DIR" >&2
        [ "${CLI_RESTORE_BBR:-1}" = 0 ] && return 0
        return 1
    fi
    { IFS= read -r cc && IFS= read -r qdisc; } < "$BBR_STATE_DIR/original" || return 1
    printf '[信息] 修改前：拥塞控制=%s，队列=%s。\n' "$cc" "$qdisc"
    ask "是否恢复修改前的网络算法和队列？[y/N]: " reply
    case "$reply" in
        y|Y)
            if restore_managed_bbr; then
                printf '[完成] 已恢复原网络算法和队列。\n'
            else
                printf '[错误] 恢复未完成或配置已被修改；卸载暂停，恢复记录保留：%s\n' "$BBR_STATE_DIR" >&2
                return 1
            fi ;;
        *) printf '[提示] 保留 BBR+FQ，备份：%s\n' "$BBR_STATE_DIR" ;;
    esac
}

enable_bbr() {
    local cc qdisc stage
    cc=$(sysctl -n net.ipv4.tcp_congestion_control) || return 1
    qdisc=$(sysctl -n net.core.default_qdisc) || return 1
    printf '[信息] 当前算法：%s；默认队列：%s。\n' "$cc" "$qdisc"
    bbr_check_conflicts || return 1
    if [ -e "$BBR_STATE_DIR" ] || [ -L "$BBR_STATE_DIR" ]; then
        if ! bbr_state_valid || [ -L "$BBR_SYSCTL_FILE" ]; then
            printf '[提示] BBR+FQ 恢复记录无效，请先检查；未覆盖。\n'
            return 1
        fi
        if [ -e "$BBR_SYSCTL_FILE" ] &&
           ! cmp -s "$BBR_STATE_DIR/managed.conf" "$BBR_SYSCTL_FILE"; then
            printf '[提示] BBR+FQ 配置已被外部修改，请先检查；未覆盖。\n'
            return 1
        fi
        if [ ! -e "$BBR_SYSCTL_FILE" ]; then
            local rebuild
            ask "BBR+FQ 配置缺失，是否按有效记录重建？[y/N]: " rebuild
            case "$rebuild" in y|Y) ;; *) return 0 ;; esac
            if ! (set -C; cat "$BBR_STATE_DIR/managed.conf" > "$BBR_SYSCTL_FILE") || ! chmod 644 "$BBR_SYSCTL_FILE"; then
                printf '[错误] 无法重建 BBR+FQ 持久化配置。\n' >&2
                return 1
            fi
        fi
        if [ "$cc" = bbr ] && [ "$qdisc" = fq ]; then
            printf '[完成] BBR+FQ 已生效，本脚本的持久化配置存在。\n'
            return 0
        fi
        if run_step "重新应用 BBR+FQ" sysctl -p "$BBR_SYSCTL_FILE" &&
           [ "$(sysctl -n net.ipv4.tcp_congestion_control)" = bbr ] &&
           [ "$(sysctl -n net.core.default_qdisc)" = fq ]; then
            printf '[完成] BBR+FQ 已重新应用，原始备份保持不变。\n'
            return 0
        fi
        printf '[错误] BBR+FQ 未完全生效，配置及恢复记录已保留。\n' >&2
        return 1
    fi
    if [ -e "$BBR_SYSCTL_FILE" ] || [ -L "$BBR_SYSCTL_FILE" ]; then
        printf '[提示] 存在非本脚本登记的 BBR 配置，未覆盖。\n'
        return 1
    fi
    [[ "$cc" =~ ^[a-zA-Z0-9_-]+$ && "$qdisc" =~ ^[a-zA-Z0-9_-]+$ ]] || return 1
    mkdir -p /var/lib/onebox /etc/sysctl.d || return 1
    chmod 755 /etc/sysctl.d 2>/dev/null || :
    stage=$(mktemp -d /var/lib/onebox/.bbr.XXXXXX) || return 1
    if ! printf '%s\n' "$cc" "$qdisc" > "$stage/original" ||
       ! printf '%s\n' 'net.core.default_qdisc=fq' 'net.ipv4.tcp_congestion_control=bbr' > "$stage/managed.conf"; then
        rm -rf -- "$stage"
        return 1
    fi
    if ! mv -n "$stage" "$BBR_STATE_DIR" || [ -d "$stage" ]; then
        rm -rf -- "$stage"
        return 1
    fi
    if ! (set -C; cat "$BBR_STATE_DIR/managed.conf" > "$BBR_SYSCTL_FILE") || ! chmod 644 "$BBR_SYSCTL_FILE"; then
        printf '[错误] BBR 配置创建失败；保留恢复记录，请检查。\n' >&2
        return 1
    fi
    modprobe tcp_bbr 2>/dev/null || :
    if run_step "应用 BBR+FQ" sysctl -p "$BBR_SYSCTL_FILE" &&
       [ "$(sysctl -n net.ipv4.tcp_congestion_control)" = bbr ] &&
       [ "$(sysctl -n net.core.default_qdisc)" = fq ]; then
        printf '[完成] BBR+FQ 已开启，原配置已备份。\n'
    else
        if restore_managed_bbr; then
            printf '[错误] 开启失败，已恢复修改前参数。\n' >&2
        else
            printf '[错误] 开启或恢复失败，保留记录：%s\n' "$BBR_STATE_DIR" >&2
        fi
        return 1
    fi
}

config_outbound() {
    local out_idx=""
    while true; do
        ui_clear
        require_config readonly || { pause; return 1; }
        load_secrets || return 1
        local current_strategy current_dns
        current_strategy=$(jq -r '.outbounds[] | select(.tag=="direct") | ((if (.domain_resolver | type) == "object" then .domain_resolver.strategy else null end) // .domain_strategy // "auto")' "$CONFIG_FILE" 2>/dev/null)
        current_dns="现有配置/系统 DNS"
        if [ -n "${OUTBOUND_STATE:-}" ]; then
            current_strategy=$(jq -r '.preset' <<< "$OUTBOUND_STATE")
            current_dns=$(jq -r '.dns' <<< "$OUTBOUND_STATE")
        fi
        echo -e "选择: 配置出站 IPv4/IPv6 策略"
        echo -e "当前出站策略: ${GREEN}${current_strategy}${PLAIN}；DNS: ${current_dns}\n"
        echo -e " 1) 默认配置 (auto，恢复预设前的解析设置)"
        echo -e " 2) 优先 IPv4，再尝试 IPv6 (prefer_ipv4)"
        echo -e " 3) 优先 IPv6，再尝试 IPv4 (prefer_ipv6)"
        echo -e " 4) 默认 IPv4，YouTube IPv6 (ipv4_youtube_ipv6)"
        echo -e " 5) 默认 IPv6，YouTube IPv4 (ipv6_youtube_ipv4)"
        echo -e " 6) 仅 IPv4 (ipv4_only)"
        echo -e " 7) 仅 IPv6 (ipv6_only)"
        echo -e "\n 策略作用于域名目标；客户端直接传 IP 时不能转换地址族。"
        echo -e " 0) 返回\n"
        ask "请选择 [0-7]: " out_idx

        local strategy=""
        case "$out_idx" in
            1) strategy="auto" ;;
            2) strategy="prefer_ipv4" ;;
            3) strategy="prefer_ipv6" ;;
            4) strategy="ipv4_youtube_ipv6" ;;
            5) strategy="ipv6_youtube_ipv4" ;;
            6) strategy="ipv4_only" ;;
            7) strategy="ipv6_only" ;;
            0) return ;;
            *) echo -e "${RED}[错误] 输入错误!${PLAIN}"; sleep 1; continue ;;
        esac

        local dns_server=""
        if [ "$strategy" != auto ]; then
            ask "DNS 上游 IP（UDP/53；local 为系统 DNS；回车保留，首次默认 local）: " dns_server
            if ! valid_outbound_dns "$dns_server"; then
                printf '[错误] DNS 必须为 local 或 IPv4/IPv6 地址。\n' >&2
                pause; continue
            fi
        fi
        if menu_action outbound "$strategy" "$dns_server"; then
            echo -e "${GREEN}[完成] 出站策略已更新！${PLAIN}"
        fi
        pause
    done
}

other_manage() {
    local om_idx=""
    while true; do
        ui_clear
        echo -e "选择: 其他\n"
        echo -e " 1) 开启 BBR+FQ"
        echo -e " 2) 配置出站 IPv4/IPv6"
        echo -e " 0) 返回\n"
        ask "请选择 [0-2]: " om_idx
        case "$om_idx" in
            1) menu_action bbr; pause ;;
            2) config_outbound ;;
            0) return ;;
            *) echo -e "${RED}[错误] 输入错误!${PLAIN}"; sleep 1 ;;
        esac
    done
}

stop_managed_service() {
    local svc="$1" state
    [[ "$svc" == onebox || "$svc" == "$TSUBASA_SERVICE" || "$svc" =~ ^cloudflared-[A-Za-z0-9_-]+$ ]] || return 1
    if [ "$SERVICE_MANAGER" = openrc ]; then
        if [ ! -e "/etc/init.d/$svc" ]; then
            [ ! -e "/etc/runlevels/default/$svc" ] && [ ! -L "/etc/runlevels/default/$svc" ]
            return $?
        fi
        local rc
        rc-service "$svc" status >/dev/null 2>&1; rc=$?
        case "$rc" in
            0) rc-service "$svc" stop || return 1 ;;
            3) ;;
            *) printf '[错误] 无法确认 %s 状态（%s），未删除服务。\n' "$svc" "$rc" >&2; return 1 ;;
        esac
        rc-service "$svc" status >/dev/null 2>&1; rc=$?
        [ "$rc" = 3 ] || { printf '[错误] 未确认 %s 已停止。\n' "$svc" >&2; return 1; }
        if [ -e "/etc/runlevels/default/$svc" ] || [ -L "/etc/runlevels/default/$svc" ]; then
            rc-update del "$svc" default || return 1
        fi
    else
        state=$(systemctl show "$svc" -p LoadState --value) || return 1
        case "$state" in
            not-found) return 0 ;;
            loaded|masked) ;;
            *) printf '无法确认服务 %s 状态：%s\n' "$svc" "$state" >&2; return 1 ;;
        esac
        systemctl stop "$svc" || return 1
        state=$(systemctl show "$svc" -p ActiveState --value) || return 1
        case "$state" in inactive|failed) ;; *) return 1 ;; esac
        systemctl disable "$svc" >/dev/null 2>&1 || return 1
    fi
    return 0
}

record_cloudflared_owner() {
    local bin="$1" sum tmp
    [ "$bin" = /usr/local/lib/onebox/cloudflared ] && [ -f "$bin" ] && [ ! -L "$bin" ] || return 1
    sum=$(sha256sum "$bin") || return 1
    sum=${sum%% *}
    mkdir -p "$(dirname "$CLOUDFLARED_OWNER_FILE")" || return 1
    tmp=$(mktemp "$CLOUDFLARED_OWNER_FILE.XXXXXX") || return 1
    if printf '%s\n' 'onebox-manager-v1' "$bin" "$sum" > "$tmp" &&
       chmod 600 "$tmp" && mv -f "$tmp" "$CLOUDFLARED_OWNER_FILE"; then return 0; fi
    rm -f "$tmp"
    return 1
}
cloudflared_owner_valid() {
    local record="$CLOUDFLARED_OWNER_FILE" sum legacy=0
    local -a fields=()
    if [ ! -e "$record" ] && [ ! -L "$record" ]; then
        record="$CONFIG_DIR/.cloudflared-owner"
        legacy=1
    fi
    [ -f "$record" ] && [ ! -L "$record" ] || return 1
    mapfile -t fields < "$record" || return 1
    [ "${#fields[@]}" = 3 ] || return 1
    [ "${fields[0]}" = onebox-manager-v1 ] || return 1
    [ "${fields[1]}" = /usr/local/lib/onebox/cloudflared ] || return 1
    [[ "${fields[2]}" =~ ^[a-f0-9]{64}$ ]] || return 1
    [ -f "${fields[1]}" ] && [ ! -L "${fields[1]}" ] || return 1
    sum=$(sha256sum "${fields[1]}") || return 1
    [ "${sum%% *}" = "${fields[2]}" ] || return 1
    if [ "$legacy" = 1 ]; then
        record_cloudflared_owner "${fields[1]}" || {
            echo '[错误] cloudflared 归属迁移失败。' >&2
            return 2
        }
        rm -f -- "$record" || return 2
    fi
    return 0
}
cloudflared_unshared() {
    local dir
    if grep -q '^cloudflared$' /proc/[0-9]*/comm 2>/dev/null; then
        return 1
    fi
    for dir in /etc/systemd/system /run/systemd/system /usr/lib/systemd/system /lib/systemd/system /etc/init.d /etc/cron.d; do
        [ -d "$dir" ] || continue
        if find "$dir" -type f -exec grep -Il -- cloudflared {} + 2>/dev/null | grep -q .; then
            return 1
        fi
    done
    for dir in /etc/cloudflared /usr/local/etc/cloudflared "$HOME/.cloudflared"; do
        [ ! -e "$dir" ] || return 1
    done
    return 0
}
offer_cloudflared_removal() {
    local candidate=""
    if [ -x /usr/local/lib/onebox/cloudflared ]; then candidate=/usr/local/lib/onebox/cloudflared
    else candidate=$(type -P cloudflared) || candidate=""; fi
    if [ -z "$candidate" ] &&
       [ ! -e /usr/local/lib/onebox/cloudflared ] &&
       [ ! -L /usr/local/lib/onebox/cloudflared ]; then
        return 0
    fi
    local owner_rc=0
    cloudflared_owner_valid || owner_rc=$?
    if [ "$owner_rc" = 2 ]; then return 1; fi
    if [ "$owner_rc" != 0 ]; then
        printf '[提示] cloudflared 非本脚本可确认的组件，已保留。\n'
        return 0
    fi
    if ! cloudflared_unshared; then
        printf '[提示] cloudflared 疑似被其他隧道使用，已保留。\n'
        return 0
    fi
    if ! rm -f -- /usr/local/lib/onebox/cloudflared; then
        printf '[错误] 本脚本安装的 cloudflared 删除失败，归属记录已保留。\n' >&2
        return 1
    fi
    rm -f -- "$CLOUDFLARED_OWNER_FILE" || return 1
    printf '[完成] 已卸载本脚本安装的 cloudflared。\n'
}
ui_line() { printf '%b%s%b\n' "$CYAN" '------------------------------' "$PLAIN"; }
ui_title() {
    printf '\n'
    ui_line
    printf '  %s\n' "$1"
    ui_line
}
ui_item() { printf '  %b[%s]%b %s\n' "$CYAN" "$1" "$PLAIN" "$2"; }
ui_clear() {
    if [ -t 1 ] && [ "${TERM:-dumb}" != dumb ]; then
        printf '\033[H\033[2J'
    else
        printf '\n'
    fi
}

is_onebox_acme_cron() {
    local line="$1" cmd token i
    local -a args=()
    # Parse only known argument spellings; never eval a crontab or shell config.
    if [[ "$line" =~ ^[[:space:]]*\# ]]; then return 1; fi
    if [[ "$line" =~ ^[[:space:]]*@[^[:space:]]+[[:space:]]+(.+)$ ]]; then
        cmd="${BASH_REMATCH[1]}"
    elif [[ "$line" =~ ^[[:space:]]*([^[:space:]]+[[:space:]]+){5}(.+)$ ]]; then
        cmd="${BASH_REMATCH[2]}"
    else return 1; fi
    read -r -a args <<< "$cmd"
    case "${args[0]:-}" in
        flock|*/flock)
            [ "${args[1]:-}" = -n ] && [ "${args[2]:-}" = -o ] &&
            [ "${args[3]:-}" = /run/lock/onebox.lock ] || return 1
            args=("${args[@]:4}") ;;
    esac
    case "${args[0]:-}" in
        "$ACME_HOME/acme.sh"|\""$ACME_HOME/acme.sh"\"|\""$ACME_HOME"\"/acme.sh|\'"$ACME_HOME/acme.sh"\'|\'"$ACME_HOME"\'/acme.sh) ;;
        *) return 1 ;;
    esac
    [ "${args[1]:-}" = --cron ] || return 2
    for ((i=2; i<${#args[@]}; i++)); do
        token="${args[i]}"
        case "$token" in
            --home|--config-home|--cert-home)
                i=$((i+1))
                case "${args[i]:-}" in "$ACME_HOME"|\""$ACME_HOME"\"|\'"$ACME_HOME"\') ;; *) return 2 ;; esac ;;
            '>') i=$((i+1)); [ "${args[i]:-}" = /dev/null ] || return 2 ;;
            '>/dev/null'|'2>/dev/null'|'2>&1') ;;
            '#') [ "$((i+2))" = "${#args[@]}" ] && [ "${args[i+1]}" = onebox-acme-renewal ] || return 2; break ;;
            *) return 2 ;;
        esac
    done
    return 0
}

update_acme_cron() {
    local mode="$1" cron_text tmp errors rc line flock_bin matched=0
    tmp=$(mktemp "${TMPDIR:-/tmp}/onebox-cron.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$tmp")
    errors=$(mktemp "${TMPDIR:-/tmp}/onebox-cron-errors.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$errors")
    cron_text=$(LC_ALL=C crontab -l 2> "$errors"); rc=$?
    if [ "$rc" != 0 ]; then
        line=$(<"$errors")
        if [ "$rc" != 1 ] || [ -n "$cron_text" ]; then return 1; fi
        case "$line" in
            *'no crontab for '*|*"can't open "*'No such file or directory'*|*'cannot open '*'No such file or directory'*) ;;
            *) printf '[错误] 无法读取 crontab，已保留原任务和 ACME 数据。\n%s\n' "$line" >&2; return 1 ;;
        esac
    fi
    if [ -n "$cron_text" ]; then
        while IFS= read -r line; do
            if is_onebox_acme_cron "$line"; then
                matched=$((matched+1))
            else
                rc=$?
                if [ "$rc" = 2 ]; then
                    printf '[错误] onebox ACME 任务已被自定义，无法安全重写；请检查 crontab。\n' >&2
                    return 1
                fi
                printf '%s\n' "$line" >> "$tmp" || return 1
            fi
        done <<< "$cron_text"
    fi
    if [ "$mode" = ensure ]; then
        flock_bin=$(command -v flock) || return 1
        printf '13 0,6,12,18 * * * %s -n -o /run/lock/onebox.lock "%s/acme.sh" --cron --home "%s" --config-home "%s" > /dev/null # onebox-acme-renewal\n' \
            "$flock_bin" "$ACME_HOME" "$ACME_HOME" "$ACME_HOME" >> "$tmp" || return 1
    elif [ "$matched" = 0 ]; then
        rm -f -- "$tmp" "$errors"
        return 0
    fi
    crontab "$tmp" || return 1
    rm -f -- "$tmp" "$errors"
}

cleanup_acme_cron() {
    update_acme_cron remove
}

confirm_uninstall() {
    local un
    ask "确认卸载脚本、sing-box、Tsubasa 和所有节点配置吗？(y/n): " un
    [[ "$un" == "y" || "$un" == "Y" ]] || return 2
}

uninstall_all() {
        [ "${1:-}" = confirmed ] || confirm_uninstall || return $?
        ensure_deps jq sha256sum || return 1
        load_secrets || return 1
        local svc tsubasa_unit
        local -a services=(onebox) registered=()
        tsubasa_unit=$(tsubasa_service_unit_path 2>/dev/null || :)
        if tsubasa_state_present || { [ -n "$tsubasa_unit" ] && { [ -e "$tsubasa_unit" ] || [ -L "$tsubasa_unit" ]; }; }; then
            services+=("$TSUBASA_SERVICE")
        fi
        IFS=',' read -r -a registered <<< "${ARGO_SERVICES:-}"
        for svc in "${registered[@]}"; do
            [ -n "$svc" ] || continue
            [[ "$svc" =~ ^cloudflared-[A-Za-z0-9_-]+$ ]] || {
                echo '服务登记记录无效，取消卸载。' >&2
                return 1
            }
            services+=("$svc")
        done
        for svc in "${services[@]}"; do
            if ! run_step "停止并禁用 ${svc}" stop_managed_service "$svc"; then
                echo '卸载暂停：未删除程序和配置。部分服务可能已停止，请检查后重试。' >&2
                return 1
            fi
        done
        remove_all_fw_rules || {
            echo '卸载暂停：防火墙清理失败，未删除程序和配置；服务已停止。' >&2
            return 1
        }
        if [ -x "$HOPPING_HELPER" ]; then "$HOPPING_HELPER" clear || return 1; fi
        local hopping_unit=/etc/systemd/system/onebox.service.d/30-onebox-hopping.conf
        if [ -e "$hopping_unit" ] || [ -L "$hopping_unit" ]; then
            [ ! -L "$hopping_unit" ] && grep -q '^# Managed by OneBox port hopping v1$' "$hopping_unit" || return 1
            rm -f "$hopping_unit" || return 1
            rmdir "${hopping_unit%/*}" 2>/dev/null || :
        fi
        for svc in "${services[@]}"; do
            if [ "$SERVICE_MANAGER" = openrc ]; then
                rm -f -- "/etc/init.d/$svc" || return 1
            else
                rm -f -- "/etc/systemd/system/$svc.service" || return 1
            fi
        done
        if [ "$SERVICE_MANAGER" != openrc ]; then systemctl daemon-reload || return 1; fi
        if [ "$SERVICE_MANAGER" = openrc ]; then
            rm -f /var/run/onebox.pid || return 1
            rm -f -- "/var/run/$TSUBASA_SERVICE.pid" || return 1
            for svc in "${registered[@]}"; do
                [ -z "$svc" ] || rm -f -- "/var/run/$svc.pid" || return 1
            done
        fi

        if [ -d "$ACME_HOME" ] || command -v crontab >/dev/null 2>&1; then
            ensure_deps crontab || return 1
            cleanup_acme_cron || return 1
            rm -rf -- "$ACME_HOME" || return 1
        fi

        offer_cloudflared_removal || return 1
        offer_bbr_restore || return 1
        # Preserve an externally modified/shared component, even inside the fixed directory.
        if [ -e /usr/local/lib/onebox/cloudflared ]; then
            echo '[错误] cloudflared 无法确认可安全删除，卸载暂停并保留程序目录。' >&2
            return 1
        fi
        rm -rf /usr/local/lib/onebox /usr/local/bin/onebox /etc/onebox /var/log/onebox || return 1
        if [ ! -d "$BBR_STATE_DIR" ]; then rm -rf /var/lib/onebox || return 1
        else printf '[提示] 按要求保留 BBR 及其恢复记录：%s\n' "$BBR_STATE_DIR"; fi
        # Keep the lock inode shared by concurrent callers through uninstall.

        echo -e "${GREEN}[完成] 已卸载 sing-box、Tsubasa、管理脚本和节点配置。${PLAIN}"
}

menu() {
    local choice="" un_rc

    while true; do
        ui_clear
        SB_STATUS=$(managed_service_state onebox)
        [ "$SB_STATUS" == "active" ] && ST_COLOR=$GREEN || ST_COLOR=$RED

        VER=$( ( /usr/local/lib/onebox/sing-box version ) 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n 1)
        if [ -n "$VER" ]; then
            VER_SHOW="$VER"
        else
            VER_SHOW="未安装"
        fi

        echo -e "------------- onebox 管理脚本 -------------"
        printf '%s\n' '仅供学习与技术研究，请遵守适用法律法规，在获得授权的环境中使用。'
        printf 'OneBox %s | Linux %s | 包管理: %s | 服务管理: %s\n' "$ONEBOX_SCRIPT_VERSION" "$ARCH" "$PACKAGE_MANAGER" "$SERVICE_MANAGER"
        echo -e "sing-box ${VER_SHOW}: ${ST_COLOR}${SB_STATUS}${PLAIN}\n"
        if tsubasa_state_present; then
            TS_STATUS=$(managed_service_state "$TSUBASA_SERVICE")
            [ "$TS_STATUS" = active ] && TS_COLOR=$GREEN || TS_COLOR=$RED
            TS_VER=$(tsubasa_bin_version 2>/dev/null || printf '未安装')
            printf 'Tsubasa %s: %b%s%b\n' "$TS_VER" "$TS_COLOR" "$TS_STATUS" "$PLAIN"
        fi
        echo ""
        echo -e " 1) 添加节点"
        echo -e " 2) 更改节点"
        echo -e " 3) 删除节点"
        echo -e " 4) 查看节点"
        echo -e " 5) 证书管理"
        echo -e " 6) 运行管理"
        echo -e " 7) 更新"
        echo -e " 8) 其他"
        echo -e " 9) 卸载"
        echo -e " 0) 退出\n"
        ask "请选择 [0-9]: " choice

        case "$choice" in
            1) menu_add_node ;;
            2) menu_edit_node ;;
            3) menu_delete_node ;;
            4) view_config ;;
            5) cert_manage ;;
            6) run_manage ;;
            7) update_manage ;;
            8) other_manage ;;
            9)
                confirm_uninstall || continue
                un_rc=0
                menu_action uninstall || un_rc=$?
                case "$un_rc" in
                    0) exit 0 ;;
                    75) pause ;;
                    *) exit "$un_rc" ;;
                esac ;;
            0) exit 0 ;;
            *) echo "  [提示] 选项无效，请重新输入。"; sleep 1 ;;
        esac
    done
}

commit_config() {
    if [ "${CONFIG_TX_BLOCKED:-0}" = 1 ]; then
        echo '事务被阻塞，拒绝删除备份。' >&2
        return 1
    fi
    rm -f "${CONFIG_FILE}.bak" || return 1
    if [ -n "${CONFIG_TX_DIR:-}" ]; then
        rm -rf "$CONFIG_TX_DIR" || return 1
        CONFIG_TX_DIR=""
    fi
    CONFIG_TX_ARGO_PENDING=""
    CONFIG_TX_TSUBASA_CHANGED=0
}

rename_argo_registration() {
    local old="$1" new="$2" svc updated="" seen=0
    local -a registered=()
    [[ "$old" =~ ^cloudflared-[A-Za-z0-9_-]+$ ]] || return 1
    [[ "$new" =~ ^cloudflared-[A-Za-z0-9_-]+$ ]] || return 1
    load_secrets || return 1
    IFS=',' read -r -a registered <<< "${ARGO_SERVICES:-}"
    for svc in "${registered[@]}"; do
        [ -n "$svc" ] || continue
        [[ "$svc" =~ ^cloudflared-[A-Za-z0-9_-]+$ ]] || {
            echo '隧道服务登记记录无效，拒绝覆盖。' >&2
            return 1
        }
        [ "$svc" != "$old" ] || svc="$new"
        if [ "$svc" = "$new" ]; then
            [ "$seen" = 0 ] || continue
            seen=1
        fi
        updated="${updated:+${updated},}${svc}"
    done
    [ "$seen" = 1 ] || updated="${updated:+${updated},}${new}"
    save_secret ARGO_SERVICES "$updated" || return 1
    ARGO_SERVICES="$updated"
}

rename_argo_service() {
    local old="$1" new="$2" src dst d enabled=0 active=0
    [[ "$old" =~ ^[A-Za-z0-9_-]+$ && "$new" =~ ^[A-Za-z0-9_-]+$ ]] || return 1
    if [ "$SERVICE_MANAGER" = openrc ]; then
        src="/etc/init.d/cloudflared-$old"; dst="/etc/init.d/cloudflared-$new"
        [ -e "/etc/runlevels/default/cloudflared-$old" ] && enabled=1
        rc-service "cloudflared-$old" status >/dev/null 2>&1 && active=1
    else
        src="/etc/systemd/system/cloudflared-$old.service"; dst="/etc/systemd/system/cloudflared-$new.service"
        systemctl is-enabled --quiet "cloudflared-$old" && enabled=1
        systemctl is-active --quiet "cloudflared-$old" && active=1
    fi
    if [ ! -f "$src" ] || [ -e "$dst" ] || [ -L "$dst" ]; then
        printf '%s\n' '原 Argo 服务文件缺失或目标服务文件已存在，取消重命名。' >&2
        return 1
    fi
    d=$(mktemp -d "$CONFIG_DIR/.argo-rename.XXXXXX") || return 1
    cp -p "$src" "$d/original" || { rm -rf "$d"; return 1; }
    if [ "$SERVICE_MANAGER" = openrc ]; then
        if rc-service "cloudflared-$old" stop &&
           rc-update del "cloudflared-$old" default &&
           mv "$src" "$dst" &&
           sed -i "s/cloudflared-$old/cloudflared-$new/g" "$dst" &&
           { [ "$enabled" = 0 ] || rc-update add "cloudflared-$new" default; } &&
           { [ "$active" = 0 ] || { rc-service "cloudflared-$new" start && rc-service "cloudflared-$new" status >/dev/null 2>&1; }; } &&
           rename_argo_registration "cloudflared-$old" "cloudflared-$new"; then
            rm -rf "$d"
            return 0
        fi
        rc-service "cloudflared-$new" stop >/dev/null 2>&1
        rc-update del "cloudflared-$new" default >/dev/null 2>&1
    else
        if systemctl stop "cloudflared-$old" &&
           systemctl disable "cloudflared-$old" &&
           mv "$src" "$dst" &&
           sed -i "s/tunnel for $old/tunnel for $new/g" "$dst" &&
           systemctl daemon-reload &&
           { [ "$enabled" = 0 ] || systemctl enable "cloudflared-$new"; } &&
           { [ "$active" = 0 ] || { systemctl start "cloudflared-$new" && systemctl is-active --quiet "cloudflared-$new"; }; } &&
           rename_argo_registration "cloudflared-$old" "cloudflared-$new"; then
            rm -rf "$d"
            return 0
        fi
        systemctl stop "cloudflared-$new" >/dev/null 2>&1
        systemctl disable "cloudflared-$new" >/dev/null 2>&1
    fi
    if ! cp -p "$d/original" "$src" || ! rm -f "$dst"; then
        printf 'Argo 文件恢复失败，备份保留在 %s\n' "$d" >&2
        return 1
    fi
    local failed=0
    if [ "$SERVICE_MANAGER" = openrc ]; then
        if [ "$enabled" = 1 ]; then rc-update add "cloudflared-$old" default || failed=1; fi
        if [ "$active" = 1 ]; then rc-service "cloudflared-$old" start || failed=1; fi
    else
        systemctl daemon-reload || failed=1
        if [ "$enabled" = 1 ]; then systemctl enable "cloudflared-$old" || failed=1; fi
        if [ "$active" = 1 ]; then systemctl start "cloudflared-$old" || failed=1; fi
    fi
    if [ "$failed" = 0 ]; then rm -rf "$d"; else printf 'Argo 服务恢复失败，备份: %s\n' "$d" >&2; fi
    return 1
}

remove_fw_record() {
    local p="$1" proto="$2" tmp
    check_port_in_config "$p" "$proto" && return 0
    [ -f "$FW_PORTS_FILE" ] || return 0
    tmp=$(mktemp "${FW_PORTS_FILE}.tmp.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$tmp")
    if awk -F/ -v p="$p" -v proto="$proto" \
        '!($1 == p && ($2 == proto || (proto == "both" && ($2 == "tcp" || $2 == "udp"))))' \
        "$FW_PORTS_FILE" > "$tmp" && mv -f "$tmp" "$FW_PORTS_FILE"; then return 0; fi
    rm -f "$tmp"; return 1
}

service_is_active() {
    if [ "$SERVICE_MANAGER" = openrc ]; then
        rc-service onebox status >/dev/null 2>&1
    else
        systemctl is-active --quiet onebox
    fi
}

snapshot_service_state() {
    local d="$1" active=0 enabled=0
    service_is_active && active=1
    if [ "$SERVICE_MANAGER" = openrc ]; then
        [ -e /etc/runlevels/default/onebox ] && enabled=1
    else
        systemctl is-enabled --quiet onebox 2>/dev/null && enabled=1
    fi
    printf '%s\n' "$active" > "$d/service.active" &&
    printf '%s\n' "$enabled" > "$d/service.enabled"
}

restore_service_state() {
    local d="$1" active enabled failed=0
    IFS= read -r active < "$d/service.active" || return 1
    IFS= read -r enabled < "$d/service.enabled" || return 1
    case "$active:$enabled" in 0:0|0:1|1:0|1:1) ;; *) return 1 ;; esac
    if [ "$active" = 1 ]; then
        restart_service || failed=1
    elif service_is_active; then
        if [ "$SERVICE_MANAGER" = openrc ]; then
            rc-service onebox stop || failed=1
        else
            systemctl stop onebox || failed=1
        fi
        if service_is_active; then failed=1; fi
    fi
    if [ "$SERVICE_MANAGER" = openrc ]; then
        if [ "$enabled" = 1 ]; then
            if [ -e /etc/init.d/onebox ]; then rc-update add onebox default || failed=1; else failed=1; fi
        elif [ -e /etc/runlevels/default/onebox ]; then
            rc-update del onebox default || failed=1
        fi
    elif [ "$enabled" = 1 ]; then
        if [ -e /etc/systemd/system/onebox.service ]; then systemctl enable onebox >/dev/null 2>&1 || failed=1; else failed=1; fi
    elif systemctl is-enabled --quiet onebox 2>/dev/null; then
        systemctl disable onebox >/dev/null 2>&1 || failed=1
    fi
    return "$failed"
}

cleanup_created_argo_service() {
    if cleanup_created_argo_service_impl "$1"; then
        if [ "${CONFIG_TX_ARGO_PENDING:-}" = "$1" ]; then
            CONFIG_TX_ARGO_PENDING=""
        fi
        return 0
    fi
    CONFIG_TX_BLOCKED=1
    printf '隧道清理失败，事务已阻塞；备份保留在 %s。请人工恢复后重新运行。\n' "${CONFIG_TX_DIR:-unknown}" >&2
    return 1
}

managed_tunnel_token_file() {
    local svc="$1" file path
    if [ "$SERVICE_MANAGER" = openrc ]; then file="/etc/init.d/$svc"
    else file="/etc/systemd/system/$svc.service"; fi
    [ -f "$file" ] || return 0
    path=$(sed -n 's/.*--token-file \([^ " ]*\).*/\1/p' "$file" | head -n 1)
    case "$path" in
        /etc/onebox/.tunnel-token.*)
            [[ "${path##*/}" =~ ^\.tunnel-token\.[A-Za-z0-9]+$ ]] || return 1
            printf '%s\n' "$path" ;;
    esac
}

backup_argo_service_for_delete() {
    local tag="$1" d="${CONFIG_TX_DIR:-}/argo-delete" svc unit token state rc active=0 enabled=0
    [ -n "${CONFIG_TX_DIR:-}" ] && [[ "$tag" =~ ^[A-Za-z0-9_-]+$ ]] || return 1
    svc="cloudflared-$tag"
    if [ "$SERVICE_MANAGER" = openrc ]; then unit="/etc/init.d/$svc"
    else unit="/etc/systemd/system/$svc.service"; fi
    mkdir "$d" || return 1
    if [ -f "$unit" ]; then cp -p "$unit" "$d/unit" || return 1
    else : > "$d/unit.absent" || return 1; fi
    token=$(managed_tunnel_token_file "$svc") || return 1
    printf '%s\n' "$token" > "$d/token-path" || return 1
    if [ -n "$token" ] && [ -e "$token" ]; then
        [ -f "$token" ] && cp -p "$token" "$d/token" || return 1
    fi
    if [ "$SERVICE_MANAGER" = openrc ]; then
        if [ -f "$unit" ]; then
            rc=0
            rc-service "$svc" status >/dev/null 2>&1 || rc=$?
            case "$rc" in 0) active=1 ;; 3) ;; *) return 1 ;; esac
        fi
        if [ -e "/etc/runlevels/default/$svc" ] || [ -L "/etc/runlevels/default/$svc" ]; then enabled=1; fi
    else
        state=$(systemctl show "$svc" -p LoadState --value) || return 1
        case "$state" in
            not-found) ;;
            loaded)
                state=$(systemctl show "$svc" -p ActiveState --value) || return 1
                case "$state" in active|activating|reloading) active=1 ;; inactive|failed) ;; *) return 1 ;; esac
                state=$(systemctl show "$svc" -p UnitFileState --value) || return 1
                case "$state" in enabled) enabled=1 ;; disabled) ;; *) return 1 ;; esac ;;
            *) return 1 ;;
        esac
    fi
    # Publish the marker only after all files and state are safely backed up.
    printf '%s\n' "$active" > "$d/active" &&
    printf '%s\n' "$enabled" > "$d/enabled" &&
    printf '%s\n' "$tag" > "$d/tag.tmp" && mv -f "$d/tag.tmp" "$d/tag"
}

restore_argo_file() {
    local source="$1" target="$2" tmp
    tmp=$(mktemp "${target}.restore.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$tmp")
    if cp -p "$source" "$tmp" && mv -f "$tmp" "$target"; then return 0; fi
    rm -f "$tmp"
    return 1
}

restore_deleted_argo_service_files() {
    local d="$1/argo-delete" tag svc unit token
    [ -f "$d/tag" ] || return 0
    IFS= read -r tag < "$d/tag" && [[ "$tag" =~ ^[A-Za-z0-9_-]+$ ]] || return 1
    IFS= read -r token < "$d/token-path" || return 1
    if [ -n "$token" ]; then
        [[ "$token" =~ ^/etc/onebox/\.tunnel-token\.[A-Za-z0-9]+$ ]] || return 1
    fi
    svc="cloudflared-$tag"
    if [ "$SERVICE_MANAGER" = openrc ]; then unit="/etc/init.d/$svc"
    else unit="/etc/systemd/system/$svc.service"; fi
    [ -f "$d/unit" ] || [ -f "$d/unit.absent" ] || return 1
    stop_managed_service "$svc" || return 1
    if [ -n "$token" ]; then
        if [ -f "$d/token" ]; then restore_argo_file "$d/token" "$token" || return 1
        else rm -f -- "$token" || return 1; fi
    fi
    if [ -f "$d/unit" ]; then restore_argo_file "$d/unit" "$unit" || return 1
    else rm -f -- "$unit" || return 1; fi
    if [ "$SERVICE_MANAGER" != openrc ]; then systemctl daemon-reload || return 1; fi
    return 0
}

restore_deleted_argo_service_state() {
    local d="$1/argo-delete" tag svc active enabled rc state
    [ -f "$d/tag" ] || return 0
    IFS= read -r tag < "$d/tag" && [[ "$tag" =~ ^[A-Za-z0-9_-]+$ ]] || return 1
    IFS= read -r active < "$d/active" && IFS= read -r enabled < "$d/enabled" || return 1
    case "$active:$enabled" in 0:0|0:1|1:0|1:1) ;; *) return 1 ;; esac
    svc="cloudflared-$tag"
    if [ -f "$d/unit.absent" ]; then [ "$active:$enabled" = 0:0 ]; return $?; fi
    if [ "$SERVICE_MANAGER" = openrc ]; then
        if [ "$enabled" = 1 ]; then rc-update add "$svc" default || return 1
        elif [ -e "/etc/runlevels/default/$svc" ] || [ -L "/etc/runlevels/default/$svc" ]; then rc-update del "$svc" default || return 1; fi
        if [ "$active" = 1 ]; then
            rc-service "$svc" start && rc-service "$svc" status >/dev/null 2>&1 || return 1
        else
            rc=0
            rc-service "$svc" status >/dev/null 2>&1 || rc=$?
            case "$rc" in 0) rc-service "$svc" stop || return 1 ;; 3) ;; *) return 1 ;; esac
            rc=0
            rc-service "$svc" status >/dev/null 2>&1 || rc=$?
            [ "$rc" = 3 ] || return 1
        fi
    else
        if [ "$enabled" = 1 ]; then systemctl enable "$svc" >/dev/null 2>&1 || return 1
        else systemctl disable "$svc" >/dev/null 2>&1 || return 1; fi
        if [ "$active" = 1 ]; then
            systemctl start "$svc" && systemctl is-active --quiet "$svc" || return 1
        else
            systemctl stop "$svc" || return 1
            state=$(systemctl show "$svc" -p ActiveState --value) || return 1
            case "$state" in inactive|failed) ;; *) return 1 ;; esac
        fi
    fi
    return 0
}

cleanup_created_argo_service_impl() {
    local tag="$1" svc token_file
    [[ "$tag" =~ ^[A-Za-z0-9_-]+$ ]] || return 1
    svc="cloudflared-$tag"
    token_file=$(managed_tunnel_token_file "$svc") || return 1
    stop_managed_service "$svc" || return 1
    if [ "$SERVICE_MANAGER" = openrc ]; then
        rm -f -- "/etc/init.d/$svc" || return 1
    else
        rm -f -- "/etc/systemd/system/$svc.service" || return 1
        systemctl daemon-reload || return 1
    fi
    [ -z "$token_file" ] || rm -f -- "$token_file" || return 1
    return 0
}

backup_hopping_files() {
    local d="$1" role file
    for role in helper systemd openrc; do
        case "$role" in
            helper) file="$HOPPING_HELPER" ;;
            systemd) file=/etc/systemd/system/onebox.service.d/30-onebox-hopping.conf ;;
            openrc) file=/etc/init.d/onebox ;;
        esac
        [ ! -L "$file" ] || return 1
        if [ -e "$file" ]; then cp -p "$file" "$d/hopping.$role" || return 1
        else touch "$d/hopping.$role.absent" || return 1; fi
    done
}

restore_hopping_files() {
    local d="$1" role file tmp reload=0
    # A first failed OpenRC install may already have started its daemon. Stop it
    # before removing a service script which did not exist at transaction start.
    if [ "$SERVICE_MANAGER" = openrc ] && [ -f "$d/hopping.openrc.absent" ] && service_is_active; then
        stop_sing_box_if_present || return 1
    fi
    for role in helper systemd openrc; do
        case "$role" in
            helper) file="$HOPPING_HELPER" ;;
            systemd) file=/etc/systemd/system/onebox.service.d/30-onebox-hopping.conf ;;
            openrc) file=/etc/init.d/onebox ;;
        esac
        if [ -f "$d/hopping.$role.absent" ]; then
            if [ -e "$file" ]; then rm -f "$file" || return 1; [ "$role" != systemd ] || reload=1; fi
        elif [ -f "$d/hopping.$role" ]; then
            if ! cmp -s "$d/hopping.$role" "$file"; then
                tmp=$(mktemp "${file}.restore.XXXXXX") || return 1
                SB_OWNED_TEMP_FILES+=("$tmp")
                cp -p "$d/hopping.$role" "$tmp" && mv -f "$tmp" "$file" || return 1
                [ "$role" != systemd ] || reload=1
            fi
        else return 1; fi
    done
    if [ "$SERVICE_MANAGER" != openrc ] && [ "$reload" = 1 ]; then systemctl daemon-reload || return 1; fi
    return 0
}

backup_tsubasa_files() {
    local d="$1" file role active=0 enabled=0 unit state
    unit=$(tsubasa_service_unit_path) || return 1
    for role in state config unit; do
        case "$role" in
            state) file="$TSUBASA_STATE_FILE" ;;
            config) file="$TSUBASA_CONFIG_FILE" ;;
            unit) file="$unit" ;;
        esac
        [ ! -L "$file" ] || return 1
        if [ -e "$file" ]; then
            [ -f "$file" ] && cp -p "$file" "$d/tsubasa.$role" || return 1
        else
            : > "$d/tsubasa.$role.absent" || return 1
        fi
    done
    if [ "$SERVICE_MANAGER" = openrc ]; then
        [ ! -e "/etc/runlevels/default/$TSUBASA_SERVICE" ] && [ ! -L "/etc/runlevels/default/$TSUBASA_SERVICE" ] || enabled=1
        rc-service "$TSUBASA_SERVICE" status >/dev/null 2>&1 && active=1
    else
        state=$(systemctl show "$TSUBASA_SERVICE" -p LoadState --value 2>/dev/null) || state=not-found
        case "$state" in
            not-found) ;;
            loaded)
                systemctl is-active --quiet "$TSUBASA_SERVICE" && active=1
                systemctl is-enabled --quiet "$TSUBASA_SERVICE" 2>/dev/null && enabled=1 ;;
            *) return 1 ;;
        esac
    fi
    printf '%s\n' "$active" > "$d/tsubasa.active" &&
    printf '%s\n' "$enabled" > "$d/tsubasa.enabled"
}

restore_tsubasa_file() {
    local role="$1" source="$2" target="$3" tmp
    if [ -f "$source.absent" ]; then
        if [ -e "$target" ] || [ -L "$target" ]; then rm -f -- "$target" || return 1; fi
        return 0
    fi
    [ -f "$source" ] || return 1
    tmp=$(mktemp "${target}.restore.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$tmp")
    if cp -p "$source" "$tmp" && mv -f "$tmp" "$target"; then return 0; fi
    rm -f "$tmp"
    return 1
}

restore_tsubasa_files() {
    local d="$1" TSUBASA_STATE_SAVED='' active enabled unit rc
    local state_was_absent=0
    [ -f "$d/tsubasa.active" ] && [ -f "$d/tsubasa.enabled" ] || return 1
    IFS= read -r active < "$d/tsubasa.active" || return 1
    IFS= read -r enabled < "$d/tsubasa.enabled" || return 1
    case "$active:$enabled" in 0:0|0:1|1:0|1:1) ;; *) return 1 ;; esac
    [ -f "$d/tsubasa.state.absent" ] && state_was_absent=1
    if [ "$state_was_absent" = 1 ] && [ "$active:$enabled" != 0:0 ]; then return 1; fi
    unit=$(tsubasa_service_unit_path) || return 1
    tsubasa_stop_runtime || return 1
    restore_tsubasa_file state "$d/tsubasa.state" "$TSUBASA_STATE_FILE" || return 1
    restore_tsubasa_file config "$d/tsubasa.config" "$TSUBASA_CONFIG_FILE" || return 1
    restore_tsubasa_file unit "$d/tsubasa.unit" "$unit" || return 1
    [ "$SERVICE_MANAGER" = openrc ] || systemctl daemon-reload || return 1
    load_secrets || return 1
    if [ -f "$unit" ] || [ -L "$unit" ]; then
        if [ "$enabled" = 1 ]; then
            if [ "$SERVICE_MANAGER" = openrc ]; then
                rc-update add "$TSUBASA_SERVICE" default >/dev/null 2>&1 || return 1
            else
                systemctl enable "$TSUBASA_SERVICE" >/dev/null 2>&1 || return 1
            fi
        else
            if [ "$SERVICE_MANAGER" = openrc ]; then
                if [ -e "/etc/runlevels/default/$TSUBASA_SERVICE" ] || [ -L "/etc/runlevels/default/$TSUBASA_SERVICE" ]; then
                    rc-update del "$TSUBASA_SERVICE" default || return 1
                fi
            else
                systemctl disable "$TSUBASA_SERVICE" >/dev/null 2>&1 || {
                    rc=$(systemctl show "$TSUBASA_SERVICE" -p LoadState --value 2>/dev/null) || rc=""
                    [ "$rc" = not-found ] && return 0
                    rc=$(systemctl show "$TSUBASA_SERVICE" -p UnitFileState --value 2>/dev/null) || rc=""
                    [ "$rc" = disabled ] || return 1
                }
            fi
        fi
    elif [ "$enabled" = 1 ]; then
        return 1
    fi
    if [ "$active" = 1 ]; then
        tsubasa_load_state || return 1
        tsubasa_validate_config "$TSUBASA_CONFIG_FILE" 127.0.0.1 || return 1
        if [ "$SERVICE_MANAGER" = openrc ]; then
            rc-service "$TSUBASA_SERVICE" start || return 1
        else
            systemctl start "$TSUBASA_SERVICE" || return 1
        fi
        tsubasa_wait_ready "$TSUBASA_STATE"
    fi
}

backup_config() {
    if [ -n "${CONFIG_TX_DIR:-}" ]; then
        printf '%s\n' '上一次配置事务尚未结束，拒绝覆盖备份。' >&2
        return 1
    fi
    local d
    d=$(mktemp -d "$CONFIG_DIR/.transaction.XXXXXX") || return 1
    if ! cp -p "$CONFIG_FILE" "$d/config.json"; then rm -rf "$d"; return 1; fi
    if [ -e "$SECRETS_FILE" ]; then
        if ! cp -p "$SECRETS_FILE" "$d/secrets"; then rm -rf "$d"; return 1; fi
    else
        touch "$d/secrets.absent" || { rm -rf "$d"; return 1; }
    fi
    if [ -e "$HOPPING_FILE" ]; then
        hopping_load && cp -p "$HOPPING_FILE" "$d/hopping.json" || { rm -rf "$d"; return 1; }
    else
        touch "$d/hopping.absent" || { rm -rf "$d"; return 1; }
    fi
    backup_hopping_files "$d" || { rm -rf "$d"; return 1; }
    backup_tsubasa_files "$d" || { rm -rf "$d"; return 1; }
    if [ -d "$KNS_STATE_DIR" ]; then
        if ! mkdir -p "$d/kns" || ! cp -a "$KNS_STATE_DIR/." "$d/kns/"; then rm -rf "$d"; return 1; fi
    else
        touch "$d/kns.absent" || { rm -rf "$d"; return 1; }
    fi
    if ! cp -p "$CONFIG_FILE" "${CONFIG_FILE}.bak"; then rm -rf "$d"; return 1; fi
    if ! snapshot_service_state "$d"; then rm -rf "$d"; return 1; fi
    CONFIG_TX_TSUBASA_CHANGED=0
    CONFIG_TX_DIR="$d"
}
restore_config_and_service() {
    if [ "${CONFIG_TX_BLOCKED:-0}" = 1 ]; then
        echo '事务已阻塞，跳过自动恢复，保留配置、密钥和备份供人工处理。' >&2
        return 1
    fi
    local d="${CONFIG_TX_DIR:-}" active enabled hopping_recovery_failed=0 tsubasa_recovery_failed=0
    if [ -z "$d" ] || [ ! -f "$d/config.json" ]; then
        printf '%s\n' '缺少完整事务备份，拒绝不完整恢复。' >&2
        return 1
    fi
    if ! IFS= read -r active < "$d/service.active" ||
       ! IFS= read -r enabled < "$d/service.enabled"; then
        echo '服务状态备份缺失，拒绝修改当前配置。' >&2
        return 1
    fi
    case "$active:$enabled" in
        0:0|0:1|1:0|1:1) ;;
        *) echo '服务状态备份无效，拒绝修改当前配置。' >&2; return 1 ;;
    esac
    if [ ! -f "$d/secrets.absent" ] && [ ! -f "$d/secrets" ]; then
        echo '密钥备份缺失，拒绝修改当前配置。' >&2
        return 1
    fi
    if [ -n "${CONFIG_TX_ARGO_PENDING:-}" ]; then
        cleanup_created_argo_service "$CONFIG_TX_ARGO_PENDING" || return 1
    fi
    if ! restore_deleted_argo_service_files "$d"; then
        printf '隧道文件恢复失败；备份保留在 %s\n' "$d" >&2
        return 1
    fi
    local restore_tmp
    restore_tmp=$(mktemp "${CONFIG_FILE}.restore.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$restore_tmp")
    if ! cp -p "$d/config.json" "$restore_tmp" || ! mv -f "$restore_tmp" "$CONFIG_FILE"; then
        rm -f "$restore_tmp"
        return 1
    fi
    if [ -f "$d/secrets.absent" ]; then
        rm -f "$SECRETS_FILE" || return 1
    else
        restore_tmp=$(mktemp "${SECRETS_FILE}.restore.XXXXXX") || return 1
        SB_OWNED_TEMP_FILES+=("$restore_tmp")
        if ! cp -p "$d/secrets" "$restore_tmp" || ! mv -f "$restore_tmp" "$SECRETS_FILE"; then
            rm -f "$restore_tmp"
            return 1
        fi
    fi
    if [ -f "$d/kns.absent" ]; then
        rm -rf "$KNS_STATE_DIR" || return 1
    elif [ -d "$d/kns" ]; then
        local kns_restore
        kns_restore=$(mktemp -d "$CONFIG_DIR/.kns.restore.XXXXXX") || return 1
        if ! cp -a "$d/kns/." "$kns_restore/"; then rm -rf "$kns_restore"; return 1; fi
        rm -rf "$KNS_STATE_DIR" || { rm -rf "$kns_restore"; return 1; }
        if ! mv "$kns_restore" "$KNS_STATE_DIR"; then rm -rf "$kns_restore"; return 1; fi
        chmod 700 "$KNS_STATE_DIR" || return 1
    else
        printf 'KNS 实例备份缺失；事务备份保留在 %s\n' "$d" >&2
        return 1
    fi
    if [ -f "$d/hopping.absent" ]; then
        rm -f "$HOPPING_FILE" || return 1
    elif [ -f "$d/hopping.json" ]; then
        restore_tmp=$(mktemp "$CONFIG_DIR/.hopping.restore.XXXXXX") || return 1
        SB_OWNED_TEMP_FILES+=("$restore_tmp")
        cp -p "$d/hopping.json" "$restore_tmp" && mv -f "$restore_tmp" "$HOPPING_FILE" || return 1
    else
        printf '端口跳跃备份缺失；事务备份保留在 %s\n' "$d" >&2; return 1
    fi
    clear_hopping_if_present || hopping_recovery_failed=1
    restore_hopping_files "$d" || hopping_recovery_failed=1
    load_secrets || return 1
    if [ "${CONFIG_TX_TSUBASA_CHANGED:-0}" = 1 ]; then
        restore_tsubasa_files "$d" || tsubasa_recovery_failed=1
    fi
    if ! restore_service_state "$d"; then
        printf '配置与 secrets 已恢复，但服务恢复失败；备份保留在 %s\n' "$d" >&2
        return 1
    fi
    if ! restore_deleted_argo_service_state "$d"; then
        printf '隧道运行状态恢复失败；备份保留在 %s\n' "$d" >&2
        return 1
    fi
    if [ "$hopping_recovery_failed" = 1 ]; then
        printf '服务已尝试恢复，端口跳跃文件或规则仍需核查；备份保留在 %s\n' "$d" >&2
        return 1
    fi
    if [ "$tsubasa_recovery_failed" = 1 ]; then
        printf '服务已尝试恢复，Tsubasa 文件或服务仍需核查；备份保留在 %s\n' "$d" >&2
        return 1
    fi
    commit_config
}

valid_tunnel_token_format() {
    [ "${#1}" -ge 64 ] && [ "${#1}" -le 16384 ] && [[ "$1" =~ ^[A-Za-z0-9+/]+={0,2}$ ]]
}

valid_tunnel_token() {
    local decoded
    valid_tunnel_token_format "$1" || return 1
    decoded=$(printf '%s' "$1" | base64 -d 2>/dev/null) || return 1
    printf '%s' "$decoded" | jq -e '
      type == "object" and
      (.a | type == "string" and length > 0) and
      (.s | type == "string" and length > 0) and
      (.t | type == "string" and test("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$"))
    ' >/dev/null 2>&1 || return 1
}

managed_tunnel_metrics_addr() {
    local svc="$1" file addr port
    [[ "$svc" =~ ^cloudflared-[A-Za-z0-9_-]+$ ]] || return 1
    if [ "$SERVICE_MANAGER" = openrc ]; then file="/etc/init.d/$svc"
    else file="/etc/systemd/system/$svc.service"; fi
    [ -r "$file" ] || return 1
    addr=$(sed -n 's/.*--metrics \(127\.0\.0\.1:[0-9]*\).*/\1/p' "$file" | head -n 1)
    port="${addr##*:}"
    [[ "$addr" == 127.0.0.1:* && "$port" =~ ^[1-9][0-9]{0,4}$ ]] && [ "$port" -le 65535 ] || return 1
    printf '%s\n' "$addr"
}

tunnel_is_ready() {
    local body
    body=$(curl --noproxy '*' -fsS --connect-timeout 1 --max-time 2 "http://$1/ready" 2>/dev/null) || return 1
    printf '%s' "$body" | jq -e '.readyConnections | type == "number" and . > 0' >/dev/null 2>&1 || return 1
}

wait_tunnel_ready() {
    local addr="$1" tag="$2" attempt
    for ((attempt=0; attempt<15; attempt++)); do
        if tunnel_is_ready "$addr"; then return 0; fi
        sleep 2
    done
    printf '[错误] 未确认连接到 Cloudflare；请检查 Token 是否有效，以及 DNS 和出站 TCP 7844 是否可达。\n' >&2
    if [ "$SERVICE_MANAGER" = systemd ]; then
        printf '连接器日志：journalctl -u cloudflared-%s.service --no-pager -n 50\n' "$tag" >&2
    fi
    return 1
}

create_argo_service() {
    local tag="$1" bin="$2" token="$3" token_file unit metrics_port metrics_addr
    [[ "$tag" =~ ^[A-Za-z0-9_-]+$ && "$bin" =~ ^/[A-Za-z0-9_./-]+$ ]] || return 1
    valid_tunnel_token "$token" || return 1
    metrics_port=$(rand_port) || return 1
    metrics_addr="127.0.0.1:$metrics_port"
    token_file=$(mktemp "$CONFIG_DIR/.tunnel-token.XXXXXX") || return 1
    printf '%s' "$token" > "$token_file" && chmod 600 "$token_file" || { rm -f "$token_file"; return 1; }
    if [ "$SERVICE_MANAGER" = openrc ]; then unit="/etc/init.d/cloudflared-$tag"
    else unit="/etc/systemd/system/cloudflared-$tag.service"; fi
    if [ -e "$unit" ] || [ -L "$unit" ]; then rm -f "$token_file"; return 1; fi
    if ! (set -C; : > "$unit"); then rm -f "$token_file"; return 1; fi
    CONFIG_TX_ARGO_PENDING="$tag"
    if [ "$SERVICE_MANAGER" = openrc ]; then
        if ! cat > "$unit" <<EOF
#!/sbin/openrc-run
name="cloudflared-$tag"
command="$bin"
command_args="tunnel --no-autoupdate --protocol http2 --metrics $metrics_addr run --token-file $token_file"
command_background=true
pidfile="/var/run/cloudflared-$tag.pid"
depend() { need net; }
EOF
        then rm -f "$token_file"; return 1; fi
        chmod 755 "$unit" && rc-update add "cloudflared-$tag" default &&
        rc-service "cloudflared-$tag" start && rc-service "cloudflared-$tag" status || return 1
    else
        if ! cat > "$unit" <<EOF
[Unit]
Description=cloudflared tunnel for $tag
After=network-online.target
Wants=network-online.target
[Service]
ExecStart=$bin tunnel --no-autoupdate --protocol http2 --metrics $metrics_addr run --token-file $token_file
Restart=on-failure
RestartSec=10s
[Install]
WantedBy=multi-user.target
EOF
        then rm -f "$token_file"; return 1; fi
        chmod 644 "$unit" && systemctl daemon-reload && systemctl enable "cloudflared-$tag" --now &&
        systemctl is-active --quiet "cloudflared-$tag" || return 1
    fi
    run_step '等待隧道连接 Cloudflare' wait_tunnel_ready "$metrics_addr" "$tag" || return 1
    register_argo_service "cloudflared-$tag"
}

valid_host() {
    local value="$1" allow_ip="${2:-false}" label
    [ "${#value}" -le 253 ] || return 1
    if [ "$allow_ip" = true ] && [[ "$value" == *:* ]]; then
        [[ "$value" =~ ^[0-9A-Fa-f:]+$ && "$value" == *:*:* && "${#value}" -le 45 ]]
        return
    fi
    [[ "$value" =~ ^[A-Za-z0-9.-]+$ && "$value" != .* && "$value" != *. && "$value" != *..* ]] || return 1
    local -a labels=()
    IFS=. read -r -a labels <<< "$value"
    for label in "${labels[@]}"; do
        [ "${#label}" -le 63 ] && [[ "$label" != -* && "$label" != *- ]] || return 1
    done
}

read_secret_file() {
    local file="$1" destination="$2" content
    [ -f "$file" ] && [ -r "$file" ] && [ ! -L "$file" ] || die "密钥文件不可读、不是普通文件或是符号链接：$file" 2
    content=$(cat -- "$file") || die "读取密钥文件失败：$file"
    [ -n "$content" ] && [[ "$content" != *$'\n'* && "$content" != *$'\r'* ]] || die '密钥文件必须包含一行非空内容。' 2
    printf -v "$destination" '%s' "$content"
}

cli_help() {
    cat <<'EOF'
onebox 仅供学习与技术研究，请遵守适用法律法规，在获得授权的环境中使用。
用法: sh install.sh <命令> [选项]  或  onebox <命令> [选项]
直接运行 install.sh 默认无交互安装 VLESS + Reality，端口 443。
安装后的 onebox 不带参数进入菜单；菜单浏览不占用操作锁。
onebox -n 使用上述默认安装。
显式使用 menu 进入交互菜单；指定其他命令即为无交互模式。
命令:
  install          安装到 /usr/local/bin/onebox（可指定 --version）
  add              添加一个节点（自动安装缺少的依赖及内核）
  delete           删除节点，需要 --tag NAME --yes
  list | links     节点列表 / 分享链接（--tag 可筛选）
  hopping          设置已有 HY2 的端口跳跃：--tag NAME --hop-ports START-END|off
  kns              KNS 节点接口：discover/import/install/reconfigure/reinstall/status/uninstall/list/schema
  status | check   服务状态 / 配置检查
  doctor           只读体检：程序、配置 JSON、服务、隧道和证书
  logs             最近 80 行服务日志（systemd），--source install 查看安装步骤日志
  start | stop | restart
  update           更新 sing-box 内核（--version latest 或 x.y.z）
  update-script    从项目 GitHub main 分支更新管理脚本
  cert             生成/申请证书（--cert self|real）
  outbound         设置出站与 DNS（--strategy PRESET [--dns-server local|IP]）
  bbr              启用 BBR+FQ；内核或外部配置不允许时返回失败
  uninstall        卸载，需要 --yes；默认恢复本脚本管理的 BBR
add 选项:
  --protocol reality|hysteria2|tuic|anytls|argo|shadowsocks|tsubasa
  --tag NAME --port 1..65535 --uuid UUID --password VALUE
  --password-file PATH（或环境变量 SB_PASSWORD）
  --sni DOMAIN                 指定 Reality 伪装域名或自签证书 SNI
                               Reality 无交互省略时自动优选，失败使用第一个预设
                               自签证书未指定时默认 www.python.org
                               Tsubasa QUIC 省略时同样自动优选
Tsubasa / Yamabiko（add --protocol tsubasa，服务端需 Linux TUN）:
  默认                          UDP 15300、多客户端、TCP streams、FEC、网关、QUIC 伪装
  --sni DOMAIN                 QUIC 握手伪装域名，默认自动优选；禁止 cloudflare.com
  --look quic|off              默认 quic；off 改用密钥混淆
  --transport udp|auto         默认 udp；auto 同时监听 UDP 与 fake-TCP 回退
  --listen-ports START-END     原生多端口寻路，必须以 --port 为起点，最多 64 个端口
  --tun-addr CIDR              默认 10.9.0.1/24；可写 10.9.2.1/24,fd09::1/64
  --tsubasa-version VERSION    默认/最低 310.34，也可用 latest
                              客户端使用 yamabiko；LXC 需 /dev/net/tun 与网络管理权限
SNI 自动检测选项（add --protocol reality|tsubasa）:
  --sni-region all|global|us|eu|jp|hk|sg|tw|cn|au|kr（省略时自动识别出口 IP 地区）
  --sni-category all|cdn,cloud,edu
                               默认 all；与地区筛选取交集，地区包含全球通用站
  --sni-hosts 'HOST URL ...'    自定义列表替代内置列表，空格/逗号分隔
                               不与地区/分类筛选混用；排除 Apple 旗下域名
  --sni-jobs 1..16             并发上限，默认 8；按剩余 PID/内存额度自动下调
  --sni-samples 1..5           每站测速次数，默认 3，取最小值
  --sni-timeout 1..15          每次请求超时秒数，默认 5
                               具体地区先测本地机构，再测该地区全球通用站
                               短证书链优先、同组按耗时排名；--sni 跳过检测
其他 add 选项:
  --cert self|real             默认 self
  --method METHOD              SS 默认 aes-128-gcm
  --firewall auto|skip         默认 auto
  --address IP_OR_HOST         分享链接地址（省略则自动获取公网 IP）
HY2 端口跳跃（add --protocol hysteria2 或 hopping）:
  --hop-ports START-END        连续 UDP 范围；hopping 使用 off 关闭
  --hop-interval 5..3600       客户端跳跃间隔秒数，默认 30
                               需要 nftables / 内核 inet NAT 权限；云安全组另行放行
链接导出:
  links --tag NAME --format uri|mihomo|sing-box
                               后两项导出 HY2 客户端配置片段（JSON）
出站预设:
  --strategy auto|prefer_ipv4|prefer_ipv6|ipv4_youtube_ipv6|ipv6_youtube_ipv4
             ipv4_only|ipv6_only 仍可使用
  --dns-server local|IP        系统 DNS 或指定 UDP/53 上游（IPv6 不加方括号）
                               省略时保留上次预设 DNS，首次使用系统 DNS
                               auto 不带 DNS 时恢复预设前的解析设置
                               域名策略不能转换客户端直接传入的 IP
argo 选项:
  --domain DOMAIN --tunnel-token-file PATH（完整连接器 Token，不是隧道 ID）
  --edge HOST 可选，默认连接自己的隧道域名；也可通过 SB_TUNNEL_TOKEN 提供 Token
真实证书:
  --domain DOMAIN --validation dns|http（默认 dns）
  --cf-token-file PATH（或环境变量 CF_Token；也支持 CF_Key + CF_Email）
  --validation http 必须同时指定 --http01-ready
通用: --non-interactive/-n、--yes/-y、--help/-h
日志: --lines 1..1000、--source service|install；--tag NAME 查看已登记隧道
卸载: --keep-bbr 可保留网络参数和恢复记录
退出码: 0 成功；1 操作失败/服务未运行；2 参数错误；3 环境不支持；75 另一个操作正在运行
EOF
}

parse_cli() {
    CLI_COMMAND="" CLI_PROTOCOL="" CLI_TAG="" CLI_PORT="" CLI_UUID=""
    CLI_PASSWORD="${SB_PASSWORD:-}" CLI_TUNNEL_TOKEN="${SB_TUNNEL_TOKEN:-}"
    CLI_CERT=self CLI_METHOD=aes-128-gcm CLI_SNI="" CLI_DOMAIN=""
    CLI_SNI_REGION=all CLI_SNI_REGION_EXPLICIT=0 CLI_SNI_CATEGORIES=all CLI_SNI_HOSTS=""
    CLI_SNI_JOBS=8 CLI_SNI_SAMPLES=3 CLI_SNI_TIMEOUT=5
    CLI_VERSION=latest CLI_VALIDATION=dns CLI_HTTP01_READY=0 CLI_ADDRESS=""
    CLI_FIREWALL=y CLI_EDGE="" CLI_STRATEGY="" CLI_DNS_SERVER="" CLI_RESTORE_BBR=1
    CLI_LINES=80 CLI_LOG_SOURCE=service
    CLI_HOP_PORTS="" CLI_HOP_INTERVAL=30 CLI_LINK_FORMAT=uri
    CLI_LOOK="" CLI_TUN_ADDR="" CLI_LISTEN_PORTS="" CLI_TRANSPORT="" CLI_TSUBASA_VERSION=""
    local option value
    local -a used_options=()
    while [ "$#" -gt 0 ]; do
        option="$1"; shift
        case "$option" in
            -h|--help|help) CLI_COMMAND=help; return 0 ;;
            -n|--non-interactive) NON_INTERACTIVE=1 ;;
            -y|--yes) ASSUME_YES=1 ;;
            --http01-ready) CLI_HTTP01_READY=1; used_options+=("$option") ;;
            --keep-bbr) CLI_RESTORE_BBR=0; used_options+=("$option") ;;
            --protocol|--tag|--port|--uuid|--password|--password-file|--tunnel-token-file|--cf-token-file|--cert|--method|--sni|--sni-region|--sni-category|--sni-hosts|--sni-jobs|--sni-samples|--sni-timeout|--domain|--version|--validation|--address|--edge|--strategy|--dns-server|--firewall|--lines|--source|--hop-ports|--hop-interval|--format|--look|--tun-addr|--listen-ports|--transport|--tsubasa-version)
                [ "$#" -gt 0 ] && [[ "$1" != --* ]] || die "选项 $option 缺少值。" 2
                value="$1"; shift
                [ -n "$value" ] || die "选项 $option 不能为空。" 2
                used_options+=("$option")
                case "$option" in
                    --protocol) CLI_PROTOCOL="$value" ;;
                    --tag) CLI_TAG="$value" ;;
                    --port) CLI_PORT="$value" ;;
                    --uuid) CLI_UUID="$value" ;;
                    --password) CLI_PASSWORD="$value" ;;
                    --password-file) read_secret_file "$value" CLI_PASSWORD ;;
                    --tunnel-token-file) read_secret_file "$value" CLI_TUNNEL_TOKEN ;;
                    --cf-token-file) read_secret_file "$value" CF_Token ;;
                    --cert) CLI_CERT="$value" ;;
                    --method) CLI_METHOD="$value" ;;
                    --sni) CLI_SNI="$value" ;;
                    --sni-region) CLI_SNI_REGION="$value"; CLI_SNI_REGION_EXPLICIT=1 ;;
                    --sni-category) CLI_SNI_CATEGORIES="$value" ;;
                    --sni-hosts) CLI_SNI_HOSTS="$value" ;;
                    --sni-jobs) CLI_SNI_JOBS="$value" ;;
                    --sni-samples) CLI_SNI_SAMPLES="$value" ;;
                    --sni-timeout) CLI_SNI_TIMEOUT="$value" ;;
                    --domain) CLI_DOMAIN="$value" ;;
                    --version) CLI_VERSION="${value#v}" ;;
                    --validation) CLI_VALIDATION="$value" ;;
                    --address) CLI_ADDRESS="$value" ;;
                    --edge) CLI_EDGE="$value" ;;
                    --strategy) CLI_STRATEGY="$value" ;;
                    --dns-server) CLI_DNS_SERVER="$value" ;;
                    --lines) CLI_LINES="$value" ;;
                    --source) CLI_LOG_SOURCE="$value" ;;
                    --hop-ports) CLI_HOP_PORTS="$value" ;;
                    --hop-interval) CLI_HOP_INTERVAL="$value" ;;
                    --format) CLI_LINK_FORMAT="$value" ;;
                    --look) CLI_LOOK="$value" ;;
                    --tun-addr) CLI_TUN_ADDR="$value" ;;
                    --listen-ports) CLI_LISTEN_PORTS="$value" ;;
                    --transport) CLI_TRANSPORT="$value" ;;
                    --tsubasa-version) CLI_TSUBASA_VERSION="${value#v}" ;;
                    --firewall) case "$value" in auto) CLI_FIREWALL=y ;; skip) CLI_FIREWALL=n ;; *) die '--firewall 只能是 auto 或 skip。' 2 ;; esac ;;
                esac ;;
            -*) die "未知选项：$option" 2 ;;
            *) [ -z "$CLI_COMMAND" ] || die "只能指定一个命令，多余参数：$option" 2; CLI_COMMAND="$option" ;;
        esac
    done
    if [ -z "$CLI_COMMAND" ]; then
        if [ "${0##*/}" = onebox ] && [ "$NON_INTERACTIVE" = 0 ]; then
            CLI_COMMAND=menu
        else
            CLI_COMMAND=add
            CLI_PROTOCOL="${CLI_PROTOCOL:-reality}"
            case "$CLI_PROTOCOL" in
                tsubasa|yamabiko|tsubasa-yamabiko) ;;
                *) CLI_PORT="${CLI_PORT:-443}" ;;
            esac
        fi
    fi
    if [ "$CLI_COMMAND" = menu ]; then
        [ "$NON_INTERACTIVE" = 0 ] || die '交互菜单需要终端；无交互默认安装请使用 onebox -n。' 2
        if [ ! -t 0 ]; then
            [ -r /dev/tty ] || die '交互菜单需要可用终端；无交互默认安装请使用 onebox -n。' 2
            exec </dev/tty || die '无法连接交互终端。' 2
        fi
        [ -t 0 ] || die '交互菜单需要终端；无交互默认安装请使用 onebox -n。' 2
    fi
    [ "$CLI_COMMAND" = menu ] || NON_INTERACTIVE=1
    case "$CLI_COMMAND" in install|add|hopping|delete|list|links|status|check|doctor|logs|start|stop|restart|update|update-script|cert|outbound|bbr|uninstall|menu) ;; *) die "未知命令：$CLI_COMMAND（使用 --help 查看用法）。" 2 ;; esac
    # Reject irrelevant options rather than silently ignoring a typo in automation.
    for option in "${used_options[@]}"; do
        case "$CLI_COMMAND:$option" in
            add:--protocol|add:--tag|add:--port|add:--uuid|add:--password|add:--password-file|add:--tunnel-token-file|add:--cf-token-file|add:--cert|add:--method|add:--sni|add:--domain|add:--version|add:--validation|add:--address|add:--edge|add:--http01-ready|add:--firewall|add:--look|add:--tun-addr|add:--listen-ports|add:--transport|add:--tsubasa-version|install:--version|update:--version|delete:--tag|list:--tag|links:--tag|links:--address|cert:--cert|cert:--sni|cert:--domain|cert:--validation|cert:--cf-token-file|cert:--http01-ready|outbound:--strategy|outbound:--dns-server|uninstall:--keep-bbr) ;;
            logs:--lines|logs:--source|logs:--tag) ;;
            add:--hop-ports|add:--hop-interval|hopping:--tag|hopping:--hop-ports|hopping:--hop-interval|links:--format) ;;
            add:--sni-region|add:--sni-category|add:--sni-hosts|add:--sni-jobs|add:--sni-samples|add:--sni-timeout) ;;
            *) die "命令 $CLI_COMMAND 不接受选项 $option。" 2 ;;
        esac
    done
    [ -z "$CLI_TAG" ] || [[ "$CLI_TAG" =~ ^[A-Za-z0-9_-]+$ ]] || die '节点名称只能包含字母、数字、短横线和下划线。' 2
    [[ "$CLI_LINES" =~ ^[1-9][0-9]{0,3}$ ]] && [ "$CLI_LINES" -le 1000 ] || die '--lines 必须为 1–1000 的整数。' 2
    case "$CLI_LOG_SOURCE" in service|install) ;; *) die '--source 只能为 service 或 install。' 2 ;; esac
    [ "$CLI_LOG_SOURCE" != install ] || [ -z "$CLI_TAG" ] || die '--source install 不支持 --tag。' 2
    [ -z "$CLI_PORT" ] || { [[ "$CLI_PORT" =~ ^[1-9][0-9]{0,4}$ ]] && [ "$CLI_PORT" -le 65535 ]; } || die '端口必须为 1–65535 的整数。' 2
    [[ "$CLI_HOP_INTERVAL" =~ ^[1-9][0-9]{0,3}$ ]] && [ "$CLI_HOP_INTERVAL" -ge 5 ] && [ "$CLI_HOP_INTERVAL" -le 3600 ] || die '--hop-interval 必须为 5–3600 秒。' 2
    case "$CLI_LINK_FORMAT" in uri|mihomo|sing-box) ;; *) die '--format 只能为 uri、mihomo 或 sing-box。' 2 ;; esac
    if [ "$CLI_LINK_FORMAT" != uri ]; then [ -n "$CLI_TAG" ] || die '配置片段导出需要 --tag。' 2; fi
    if [ -n "$CLI_HOP_PORTS" ] && [ "$CLI_HOP_PORTS" != off ]; then
        valid_hopping_range "$CLI_HOP_PORTS" || die '--hop-ports 必须为 START-END（1–65535，起点小于终点）。' 2
    fi
    if [ "$CLI_COMMAND" = hopping ]; then
        [ -n "$CLI_TAG" ] && [ -n "$CLI_HOP_PORTS" ] || die 'hopping 需要 --tag 和 --hop-ports START-END|off。' 2
    fi
    for option in "${used_options[@]}"; do
        if [ "$option" = --hop-interval ] && { [ -z "$CLI_HOP_PORTS" ] || [ "$CLI_HOP_PORTS" = off ]; }; then
            die '--hop-interval 需要启用 --hop-ports START-END。' 2
        fi
    done
    [ -z "$CLI_UUID" ] || [[ "$CLI_UUID" =~ ^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$ ]] || die 'UUID 格式错误。' 2
    [[ "$CLI_PASSWORD" != *$'\n'* && "$CLI_PASSWORD" != *$'\r'* ]] || die '密码不能包含换行。' 2
    [ -z "$CLI_PASSWORD" ] || [[ "$CLI_PASSWORD" =~ [^[:space:]] ]] || die '密码不能全为空白。' 2
    [ "$CLI_VERSION" = latest ] || [[ "$CLI_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+([.-][A-Za-z0-9.-]+)?$ ]] || die '版本格式应为 x.y.z 或 latest。' 2
    case "$CLI_LOOK" in ''|quic|off) ;; *) die '--look 只能为 quic 或 off。' 2 ;; esac
    case "$CLI_TRANSPORT" in ''|udp|auto) ;; *) die '--transport 只能为 udp 或 auto。' 2 ;; esac
    [ -z "$CLI_TUN_ADDR" ] || valid_tun_addr "$CLI_TUN_ADDR" || die '--tun-addr 格式无效，例如 10.9.0.1/24 或 10.9.1.1/24,fd09::1/64。' 2
    [ -z "$CLI_TSUBASA_VERSION" ] || [ "$CLI_TSUBASA_VERSION" = latest ] || tsubasa_version_supported "$CLI_TSUBASA_VERSION" || die '--tsubasa-version 需为 310.34 或更新版本（或 latest）。' 2
    case "$CLI_CERT" in self|real) ;; *) die '--cert 只能为 self 或 real。' 2 ;; esac
    case "$CLI_VALIDATION" in dns|http) ;; *) die '--validation 只能为 dns 或 http。' 2 ;; esac
    case "$CLI_METHOD" in aes-128-gcm|aes-256-gcm|chacha20-ietf-poly1305|2022-blake3-aes-128-gcm|2022-blake3-aes-256-gcm|2022-blake3-chacha20-poly1305) ;; *) die '不支持的 Shadowsocks 加密方式。' 2 ;; esac
    if [ -n "${CF_Token:-}" ]; then [[ "$CF_Token" =~ ^[A-Za-z0-9_-]+$ ]] || die 'Cloudflare API Token 格式错误。' 2; fi
    local host
    for host in "$CLI_SNI" "$CLI_DOMAIN"; do [ -z "$host" ] || valid_host "$host" || die "域名格式错误：$host" 2; done
    for host in "$CLI_ADDRESS" "$CLI_EDGE"; do [ -z "$host" ] || valid_host "$host" true || die "地址格式错误：$host" 2; done
    valid_reality_sni_region "$CLI_SNI_REGION" || die '--sni-region 必须是 all/global/us/eu/jp/hk/sg/tw/cn/au/kr。' 2
    valid_reality_sni_categories "$CLI_SNI_CATEGORIES" || die '--sni-category 含未知分类，请查看 --help。' 2
    [[ "$CLI_SNI_JOBS" =~ ^[1-9][0-9]?$ ]] && [ "$CLI_SNI_JOBS" -le 16 ] || die '--sni-jobs 必须为 1–16 的整数。' 2
    [[ "$CLI_SNI_SAMPLES" =~ ^[1-5]$ ]] || die '--sni-samples 必须为 1–5 的整数。' 2
    [[ "$CLI_SNI_TIMEOUT" =~ ^[1-9][0-9]?$ ]] && [ "$CLI_SNI_TIMEOUT" -le 15 ] || die '--sni-timeout 必须为 1–15 的整数。' 2
    if [ -n "$CLI_SNI_HOSTS" ]; then
        [ "$CLI_SNI_REGION" = all ] && [ "$CLI_SNI_CATEGORIES" = all ] || die '--sni-hosts 不与地区/分类筛选混用。' 2
        CLI_SNI_HOSTS=$(normalize_reality_sni_hosts "$CLI_SNI_HOSTS") || die '--sni-hosts 列表无效。' 2
    fi
    if [ "$CLI_COMMAND" = delete ] || [ "$CLI_COMMAND" = uninstall ]; then
        [ "$ASSUME_YES" = 1 ] || die "$CLI_COMMAND 必须显式指定 --yes。" 2
    fi
    if [ "$CLI_COMMAND" = delete ]; then [ -n "$CLI_TAG" ] || die 'delete 需要 --tag。' 2; fi
    if [ "$CLI_COMMAND" = outbound ]; then
        valid_outbound_strategy "$CLI_STRATEGY" || die 'outbound 需要 --strategy auto|prefer_ipv4|prefer_ipv6|ipv4_youtube_ipv6|ipv6_youtube_ipv4|ipv4_only|ipv6_only。' 2
        valid_outbound_dns "$CLI_DNS_SERVER" || die '--dns-server 必须为 local 或 IPv4/IPv6 地址（UDP/53）。' 2
    fi
    if [ "$CLI_COMMAND" = add ]; then
        case "$CLI_PROTOCOL" in
            reality|vless-reality) CLI_PROTOCOL_INDEX=1 ;;
            hysteria2|hy2) CLI_PROTOCOL_INDEX=2 ;;
            tuic) CLI_PROTOCOL_INDEX=3 ;;
            anytls) CLI_PROTOCOL_INDEX=4 ;;
            argo|vless-argo) CLI_PROTOCOL_INDEX=5
                [ -n "$CLI_DOMAIN" ] || die 'Argo 需要 --domain。' 2
                valid_tunnel_token_format "$CLI_TUNNEL_TOKEN" || die 'Argo 需要完整 Tunnel Token（--tunnel-token-file 或 SB_TUNNEL_TOKEN）；不能使用隧道 ID、API Token 或 VLESS UUID。' 2 ;;
            shadowsocks|ss) CLI_PROTOCOL_INDEX=6 ;;
            tsubasa|yamabiko|tsubasa-yamabiko) CLI_PROTOCOL_INDEX=7 ;;
            *) die 'add 需要 --protocol reality|hysteria2|tuic|anytls|argo|shadowsocks|tsubasa。' 2 ;;
        esac
        for option in "${used_options[@]}"; do
            case "$option" in --sni-*)
                [ "$CLI_PROTOCOL_INDEX" = 1 ] || [ "$CLI_PROTOCOL_INDEX" = 7 ] ||
                    die "$option 仅适用于 Reality 或 Tsubasa。" 2 ;;
            esac
            case "$option" in --hop-*) [ "$CLI_PROTOCOL_INDEX" = 2 ] || die "$option 仅适用于 Hysteria2。" 2 ;; esac
            case "$option" in --look|--tun-addr|--listen-ports|--transport|--tsubasa-version)
                [ "$CLI_PROTOCOL_INDEX" = 7 ] || die "$option 仅适用于 Tsubasa。" 2 ;; esac
        done
        if [ "$CLI_PROTOCOL_INDEX" = 7 ]; then
            local tsubasa_end tsubasa_host
            if [ -n "$CLI_LISTEN_PORTS" ]; then
                case "$CLI_LISTEN_PORTS" in
                    "$CLI_PORT"-*) tsubasa_end="${CLI_LISTEN_PORTS##*-}" ;;
                    *) die '--listen-ports 必须以 --port 指定值为起点，如 --port 15300 --listen-ports 15300-15307。' 2 ;;
                esac
                valid_tsubasa_ports "$CLI_PORT" "$tsubasa_end" || die '--listen-ports 最多包含 64 个连续端口。' 2
            fi
            if [ -n "$CLI_PASSWORD" ] && [[ "$CLI_PASSWORD" == *"'"* ]]; then
                die 'Tsubasa 密码不能包含单引号。' 2
            fi
            if [ "$CLI_LOOK" = off ] && [ -n "$CLI_SNI" ]; then
                die '--look off 时不使用 --sni；请删除该参数或改用 --look quic。' 2
            fi
            if [ -n "$CLI_SNI" ]; then
                tsubasa_sni_allowed_host "$CLI_SNI" || die 'Tsubasa QUIC 伪装禁止使用 cloudflare.com 或其子域名。' 2
            fi
            if [ -n "$CLI_SNI_HOSTS" ]; then
                while IFS= read -r tsubasa_host; do
                    tsubasa_sni_allowed_host "$tsubasa_host" || die "Tsubasa SNI 候选禁止使用 cloudflare.com：$tsubasa_host" 2
                done <<< "$CLI_SNI_HOSTS"
            fi
        fi
        if [ "$CLI_PROTOCOL_INDEX" = 1 ] && [ -n "$CLI_SNI" ]; then
            reality_sni_allowed_host "$CLI_SNI" || die 'Reality SNI 已排除 Apple 旗下域名，请使用其他域名。' 2
        fi
        if [ "$CLI_PROTOCOL_INDEX" = 6 ] && [ -n "$CLI_PASSWORD" ]; then
            # base64 is a base dependency on all supported distributions (including BusyBox).
            get_ss_pass_valid "$CLI_METHOD" "$CLI_PASSWORD" || die 'Shadowsocks 密码不符合所选加密方式。' 2
        fi
    fi
    if { [ "$CLI_COMMAND" = cert ] || { [ "$CLI_COMMAND" = add ] && [[ "$CLI_PROTOCOL_INDEX" =~ ^[234]$ ]]; }; } && [ "$CLI_CERT" = real ]; then
        [ -n "$CLI_DOMAIN" ] || die '真实证书需要 --domain。' 2
        if [ "$CLI_VALIDATION" = http ]; then
            [ "$CLI_HTTP01_READY" = 1 ] || die 'HTTP-01 需要 --http01-ready，并保证公网 80/TCP 长期可达。' 2
        elif [ -z "${CF_Token:-}" ] && { [ -z "${CF_Key:-}" ] || [ -z "${CF_Email:-}" ]; }; then
            die 'DNS 验证需要 --cf-token-file、CF_Token，或 CF_Key + CF_Email。' 2
        elif [ -z "${CF_Token:-}" ]; then
            [[ "$CF_Key" =~ ^[A-Za-z0-9]+$ ]] || die 'Cloudflare Global API Key 格式错误。' 2
            [[ "$CF_Email" =~ ^[^@]+@[^@]+\.[^@]+$ ]] || die 'Cloudflare 邮箱格式错误。' 2
        fi
    fi
}

require_config() {
    [ -f "$CONFIG_FILE" ] || { echo '[错误] 尚未安装，请先执行 install。' >&2; return 1; }
    if [ "${1:-}" = readonly ]; then
        command -v jq >/dev/null 2>&1 || { echo '[错误] 缺少 jq，请先安装后重试。' >&2; return 1; }
    else
        ensure_deps jq || return 1
    fi
    jq -e 'type == "object" and (.inbounds | type == "array")' "$CONFIG_FILE" >/dev/null || return 1
}

valid_outbound_strategy() {
    case "$1" in auto|prefer_ipv4|prefer_ipv6|ipv4_youtube_ipv6|ipv6_youtube_ipv4|ipv4_only|ipv6_only) return 0 ;; *) return 1 ;; esac
}

valid_outbound_dns() {
    local address="$1" part left right
    [ -z "$address" ] || [ "$address" = local ] || {
        if [[ "$address" == *:* ]]; then
            [[ "$address" =~ ^[0-9A-Fa-f:]+$ && "$address" == *:*:* && ${#address} -le 39 ]] || return 1
            [[ "$address" != *:::* ]] || return 1
            local -a groups=() tail_groups=()
            if [[ "$address" == *::* ]]; then
                left="${address%%::*}" right="${address#*::}"
                [[ "$right" != *::* && "$left" != :* && "$right" != *: ]] || return 1
                [ -z "$left" ] || IFS=: read -r -a groups <<< "$left"
                [ -z "$right" ] || IFS=: read -r -a tail_groups <<< "$right"
                groups+=("${tail_groups[@]}")
                [ "${#groups[@]}" -lt 8 ] || return 1
            else
                [[ "$address" != :* && "$address" != *: ]] || return 1
                IFS=: read -r -a groups <<< "$address"
                [ "${#groups[@]}" -eq 8 ] || return 1
            fi
            for part in "${groups[@]}"; do [[ "$part" =~ ^[0-9A-Fa-f]{1,4}$ ]] || return 1; done
        else
            [[ "$address" =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]] || return 1
            local -a octets
            IFS=. read -r -a octets <<< "$address"
            for part in "${octets[@]}"; do
                [ "$((10#$part))" -le 255 ] && { [ "$part" = 0 ] || [[ "$part" != 0* ]]; } || return 1
            done
        fi
    }
}

# Generate a candidate without touching the running config. State in .secrets
# records only fields owned by this feature, so auto can restore custom DNS.
write_outbound_config() {
    local target="$1" modern="$2" state="$3" preset="$4" dns="$5" reset="$6"
    jq --argjson modern "$modern" --argjson state "$state" --arg preset "$preset" --arg dns "$dns" --argjson reset "$reset" '
      def resolver_tag: "onebox-outbound-dns";
      def youtube_tag: "onebox-youtube";
      def restore_fields($saved; $keys):
        . as $current | reduce $keys[] as $key ($current;
          if ($saved | has($key)) then .[$key] = $saved[$key] else del(.[$key]) end);
      def strategy($value):
        del(.domain_strategy, .domain_resolver) |
        if $modern then .domain_resolver = ({server:resolver_tag} +
          if $value == "auto" then {} else {strategy:$value} end)
        elif $value != "auto" then .domain_strategy = $value else . end;
      if ([.outbounds[]? | select(.tag == "direct")] | length) > 1 or
         any(.outbounds[]?; .tag == "direct" and .type != "direct") then
        error("direct tag must uniquely identify a direct outbound") else . end |
      if $state != null then
        .outbounds |= map(select(.tag != youtube_tag)) |
        if .route.rules != null then .route.rules |= map(select(.outbound != youtube_tag)) else . end |
        if .dns.servers != null then .dns.servers |= map(select(.tag != resolver_tag)) else . end |
        (.outbounds[]? | select(.tag == "direct")) |= restore_fields($state.base.direct; ["domain_strategy","domain_resolver"]) |
        .dns |= restore_fields($state.base.dns; ["strategy","final"]) |
        .route |= restore_fields($state.base.route; ["default_domain_resolver"])
      elif any(.outbounds[]?; .tag == youtube_tag) or any(.dns.servers[]?; .tag == resolver_tag) or
           any(.route.rules[]?; .outbound == youtube_tag) then
        error("reserved OneBox routing tags already exist; refusing to overwrite")
      else . end |
      if ([.outbounds[]? | select(.tag == "direct")] | length) == 0 then
        .outbounds = ((.outbounds // []) + [{type:"direct",tag:"direct"}]) else . end |
      if $reset then
        if $state == null then (.outbounds[] | select(.tag == "direct")) |= del(.domain_strategy,.domain_resolver) else . end
      else
        (if $preset == "ipv4_youtube_ipv6" then "ipv4_only"
         elif $preset == "ipv6_youtube_ipv4" then "ipv6_only" else $preset end) as $default |
        .dns.servers = ((.dns.servers // []) + [
          if $modern then
            if $dns == "local" then {type:"local",tag:resolver_tag}
            else {type:"udp",tag:resolver_tag,server:$dns} end
          else {tag:resolver_tag,address:(if $dns == "local" then "local" else "udp://" + (if ($dns | contains(":")) then "["+$dns+"]" else $dns end) end)} end
        ]) |
        .dns.final = resolver_tag |
        if $default == "auto" then del(.dns.strategy) else .dns.strategy = $default end |
        if $modern then .route.default_domain_resolver = ({server:resolver_tag} +
          if $default == "auto" then {} else {strategy:$default} end) else . end |
        (.outbounds[] | select(.tag == "direct")) |= strategy($default) |
        if $preset == "ipv4_youtube_ipv6" or $preset == "ipv6_youtube_ipv4" then
          .outbounds += [({type:"direct",tag:youtube_tag} |
            strategy(if $preset == "ipv4_youtube_ipv6" then "ipv6_only" else "ipv4_only" end))] |
          # Append after existing rules to preserve private-network rejects and
          # user overrides; route.final remains unchanged.
          .route.rules = ((.route.rules // []) + [{
            domain_suffix:["youtube.com","googlevideo.com","ytimg.com","youtu.be","yt.be",
              "youtube-nocookie.com","youtubekids.com","youtubei.googleapis.com",
              "youtube.googleapis.com","youtubeembeddedplayer.googleapis.com"],
            domain:["yt3.googleusercontent.com"],outbound:youtube_tag}])
        else . end
      end |
      if (.dns.servers | length) == 0 then del(.dns.servers) else . end |
      if .dns == {} or .dns == null then del(.dns) else . end |
      if .route == {} or .route == null then del(.route) else . end
    ' "$CONFIG_FILE" > "$target"
}

cli_outbound() {
    valid_outbound_strategy "$CLI_STRATEGY" && valid_outbound_dns "${CLI_DNS_SERVER:-}" || return 2
    load_secrets || return 1
    local modern=false reset=false state="${OUTBOUND_STATE:-null}" dns="${CLI_DNS_SERVER:-}" candidate next_state
    require_kernel_binary || return 1
    sb_ge_112 && modern=true
    if [ "$state" != null ]; then
        jq -e 'type == "object" and .schema == 1 and (.base | type == "object") and (.preset | type == "string") and (.dns | type == "string")' <<< "$state" >/dev/null || {
            printf '[错误] 出站预设恢复记录损坏，拒绝覆盖；请检查 .secrets 中的 OUTBOUND_STATE。\n' >&2; return 1;
        }
    fi
    if [ "$CLI_STRATEGY" = auto ] && [ -z "$dns" ]; then reset=true; fi
    if [ -z "$dns" ]; then
        if [ "$state" != null ]; then dns=$(jq -r '.dns' <<< "$state"); else dns=local; fi
    fi
    valid_outbound_dns "$dns" || return 2
    if [ "$state" = null ]; then
        next_state=$(jq -c '{schema:1,base:{
          direct:([.outbounds[]? | select(.tag == "direct") | {domain_strategy,domain_resolver} | with_entries(select(.value != null))][0] // {}),
          dns:((.dns // {}) | {strategy,final} | with_entries(select(.value != null))),
          route:((.route // {}) | {default_domain_resolver} | with_entries(select(.value != null)))}}' "$CONFIG_FILE") || return 1
    else next_state="$state"; fi
    next_state=$(jq -c --arg preset "$CLI_STRATEGY" --arg dns "$dns" '. + {preset:$preset,dns:$dns}' <<< "$next_state") || return 1
    candidate=$(mktemp "${CONFIG_FILE}.outbound.XXXXXX") || return 1
    SB_OWNED_TEMP_FILES+=("$candidate")
    if ! write_outbound_config "$candidate" "$modern" "$state" "$CLI_STRATEGY" "$dns" "$reset" ||
       ! check_kernel_config "$candidate"; then
        rm -f "$candidate"
        printf '[错误] 出站预设校验失败，当前配置与服务未修改。\n' >&2
        return 1
    fi
    backup_config || return 1
    chmod 600 "$candidate" && mv -f "$candidate" "$CONFIG_FILE" || return 1
    if [ "$reset" = true ]; then
        remove_secret OUTBOUND_STATE || return 1
        unset OUTBOUND_STATE
    else
        save_secret OUTBOUND_STATE "$next_state" || return 1
        OUTBOUND_STATE="$next_state"
    fi
    restart_service && commit_config || return 1
    if [ "$reset" = true ]; then printf '[完成] 已恢复默认出站/预设前的解析设置。\n'
    else printf '[完成] 出站预设：%s；DNS：%s。\n' "$CLI_STRATEGY" "$dns"; fi
}

managed_service_state() {
    local svc="$1" state rc=0
    [[ "$svc" == onebox || "$svc" == "$TSUBASA_SERVICE" || "$svc" =~ ^cloudflared-[A-Za-z0-9_-]+$ ]] || return 1
    if [ "$SERVICE_MANAGER" = openrc ]; then
        if [ ! -e "/etc/init.d/$svc" ] && [ ! -L "/etc/init.d/$svc" ]; then
            printf 'not-installed\n'; return 0
        fi
        rc-service "$svc" status >/dev/null 2>&1 || rc=$?
        case "$rc" in 0) state=active ;; 3) state=stopped ;; *) state=failed ;; esac
    else
        state=$(systemctl show "$svc" -p LoadState --value 2>/dev/null) || state=unknown
        case "$state" in
            not-found) printf 'not-installed\n'; return 0 ;;
            masked) printf 'masked\n'; return 0 ;;
            loaded) state=$(systemctl show "$svc" -p ActiveState --value 2>/dev/null) || state=unknown ;;
            *) state=unknown ;;
        esac
        case "$state" in active|inactive|failed|activating|deactivating|reloading) ;; *) state=unknown ;; esac
    fi
    printf '%s\n' "$state"
}

cli_status() {
    local state rc=0 count="" tstate tver has_tsubasa=0
    printf 'system: Linux %s; package-manager: %s; init: %s\n' "$ARCH" "$PACKAGE_MANAGER" "$SERVICE_MANAGER"
    if kernel_ok; then
        /usr/local/lib/onebox/sing-box version | head -n 1
    elif [ -e /usr/local/lib/onebox/sing-box ]; then
        printf 'sing-box: 无法运行\n'; rc=1
    else
        printf 'sing-box: 未安装\n'; rc=1
    fi
    if [ -r "$CONFIG_FILE" ]; then printf 'config: present\n'
    else printf 'config: missing-or-unreadable\n'; rc=1; fi
    if command -v jq >/dev/null 2>&1 && [ -r "$CONFIG_FILE" ]; then
        count=$(jq -r 'if (.inbounds | type) == "array" then (.inbounds | length) else -1 end' "$CONFIG_FILE" 2>/dev/null) || count=-1
    fi
    tsubasa_state_present && has_tsubasa=1
    state=$(managed_service_state onebox)
    if [ "$count" = 0 ] && [ "$has_tsubasa" = 1 ]; then
        printf 'service (sing-box): %s（无 sing-box 节点）\n' "$state"
    else
        printf 'service (sing-box): %s\n' "$state"
        [ "$state" = active ] || rc=1
    fi
    if [ "$has_tsubasa" = 1 ]; then
        tver=$(tsubasa_bin_version 2>/dev/null || printf '不可用')
        tstate=$(managed_service_state "$TSUBASA_SERVICE" 2>/dev/null) || tstate=unknown
        printf 'tsubasa-tun: %s\n' "$tver"
        printf 'service (tsubasa): %s\n' "$tstate"
        [ "$tver" != 不可用 ] || rc=1
        [ "$tstate" = active ] || rc=1
    fi
    return "$rc"
}

cli_doctor() {
    local rc=0 count certs cert days svc state metrics_addr
    local -a registered=()
    printf 'onebox 只读体检（不会安装依赖、下载脚本或更改服务）\n'
    cli_status || rc=1
    if ! command -v jq >/dev/null 2>&1; then
        printf '[待检查] 缺少 jq，无法检查配置 JSON 及引用证书；请安装 jq 后重试。\n'
        rc=1
    elif [ ! -r "$CONFIG_FILE" ] ||
         ! count=$(jq -er 'if type == "object" and (.inbounds | type) == "array" then (.inbounds | length) else error("invalid inbounds") end' "$CONFIG_FILE" 2>/dev/null); then
        printf '[异常] 配置 JSON 不可读或缺少 inbounds 数组。\n'
        rc=1
    else
        printf '[正常] 配置 JSON，节点数: %s；内核配置校验请执行 onebox check。\n' "$count"
        certs=$(jq -r --arg prefix "$CERT_DIR/" '[.inbounds[]?.tls.certificate_path? | select(type == "string") | select(startswith($prefix))] | unique[]' "$CONFIG_FILE" 2>/dev/null) || rc=1
        if [ -n "$certs" ]; then
            while IFS= read -r cert; do
                if ! command -v openssl >/dev/null 2>&1; then
                    printf '[待检查] 缺少 openssl，无法检查证书。\n'; rc=1; break
                elif ! openssl x509 -in "$cert" -noout -checkend 0 >/dev/null 2>&1; then
                    printf '[异常] 证书缺失、不可读或已过期: %s\n' "$cert"; rc=1
                elif ! openssl x509 -in "$cert" -noout -checkend 604800 >/dev/null 2>&1; then
                    printf '[提醒] 证书将在 7 天内过期: %s\n' "$cert"; rc=1
                elif days=$(cert_remaining_days "$cert"); then
                    printf '[正常] 证书剩余 %s 天: %s\n' "$days" "$cert"
                else
                    printf '[正常] 证书有效且超过 7 天: %s\n' "$cert"
                fi
            done <<< "$certs"
        fi
    fi
    if ! load_secrets; then
        printf '[异常] 无法读取隧道服务登记记录。\n'; rc=1
    else
        IFS=',' read -r -a registered <<< "${ARGO_SERVICES:-}"
        for svc in "${registered[@]}"; do
            [ -n "$svc" ] || continue
            if [[ ! "$svc" =~ ^cloudflared-[A-Za-z0-9_-]+$ ]]; then
                printf '[异常] 隧道服务登记记录格式错误。\n'; rc=1; continue
            fi
            state=$(managed_service_state "$svc")
            printf 'tunnel %s: %s\n' "$svc" "$state"
            if [ "$state" != active ]; then
                rc=1
            elif ! command -v curl >/dev/null 2>&1 || ! command -v jq >/dev/null 2>&1; then
                printf '[待检查] 缺少 curl/jq，未确认隧道连接 Cloudflare。\n'; rc=1
            elif ! metrics_addr=$(managed_tunnel_metrics_addr "$svc"); then
                printf '[待检查] 旧隧道服务未配置本机 /ready 检查，进程运行不能证明连接成功。\n'; rc=1
            elif tunnel_is_ready "$metrics_addr"; then
                printf '[正常] 连接器已连接 Cloudflare；云端域名及 origin 映射仍需核对。\n'
            else
                printf '[异常] 连接器尚未连上 Cloudflare，请检查 Token、DNS、出站连接及隧道日志。\n'; rc=1
            fi
        done
    fi
    if tsubasa_state_present; then
        if tsubasa_load_state; then
            printf '[正常] Tsubasa 状态文件，节点: %s\n' "$(jq -r '.node.tag' <<< "$TSUBASA_STATE")"
            if [ -f "$TSUBASA_CONFIG_FILE" ] && [ ! -L "$TSUBASA_CONFIG_FILE" ] && tsubasa_validate_config "$TSUBASA_CONFIG_FILE" 127.0.0.1; then
                printf '[正常] Tsubasa 配置可由 tsubasa-tun 解析。\n'
            else
                printf '[异常] Tsubasa 配置缺失或无法解析。\n'; rc=1
            fi
            if [ -c /dev/net/tun ] && [ -r /dev/net/tun ] && [ -w /dev/net/tun ]; then
                printf '[正常] /dev/net/tun 可用。\n'
            else
                printf '[异常] /dev/net/tun 不可用；LXC/容器需允许 TUN 设备与网络管理能力。\n'; rc=1
            fi
            state=$(managed_service_state "$TSUBASA_SERVICE" 2>/dev/null) || state=unknown
            if [ "$state" = active ] && command -v ip >/dev/null 2>&1 && command -v ss >/dev/null 2>&1 &&
               tsubasa_wait_ready "$TSUBASA_STATE"; then
                printf '[正常] tsubasa-tun 正在监听配置端口并已创建 tsub0。\n'
            else
                printf '[异常] Tsubasa 服务未就绪（当前状态: %s）；请检查 TUN/CAP_NET_ADMIN/转发与 NAT 权限。\n' "$state"; rc=1
            fi
        else
            printf '[异常] Tsubasa 状态文件不可读取。\n'; rc=1
        fi
    fi
    [ "$rc" = 0 ] || printf '[提示] 服务异常可执行 onebox logs；安装排障可执行 onebox logs --source install。\n'
    return "$rc"
}

cli_logs() {
    local svc=onebox file latest=""
    if [ "$CLI_LOG_SOURCE" = install ]; then
        for file in /var/log/onebox/step.*; do
            [ -f "$file" ] && [ ! -L "$file" ] || continue
            if [ -z "$latest" ] || [ "$file" -nt "$latest" ]; then latest="$file"; fi
        done
        [ -n "$latest" ] || { printf '[提示] 没有安装步骤日志。\n' >&2; return 1; }
        printf '安装步骤日志（执行中或失败保留）: %s\n' "$latest"
        tail -n "$CLI_LINES" -- "$latest"
        return $?
    fi
    if [ -n "$CLI_TAG" ]; then
        if tsubasa_is_tag "$CLI_TAG"; then
            svc="$TSUBASA_SERVICE"
        else
            load_secrets || return 1
            svc="cloudflared-$CLI_TAG"
            case ",${ARGO_SERVICES:-}," in
                *",$svc,"*) ;;
                *) printf '[错误] 未登记此隧道服务或 Tsubasa 节点: %s\n' "$CLI_TAG" >&2; return 1 ;;
            esac
        fi
    fi
    if [ "$SERVICE_MANAGER" = openrc ]; then
        printf '[提示] 当前 OpenRC 服务未配置运行日志落盘；可查看 onebox doctor 或 onebox logs --source install。\n' >&2
        return 3
    fi
    command -v journalctl >/dev/null 2>&1 || { printf '[错误] 缺少 journalctl。\n' >&2; return 1; }
    journalctl -u "$svc.service" --no-pager -n "$CLI_LINES"
}

kns_runtime_engine() {
    if [ "${1:-${KNS_PROTOCOL:-}}" = tsubasa ]; then printf 'tsubasa-tun'; else printf 'sing-box'; fi
}

kns_runtime_id() {
    if [ "${1:-${KNS_PROTOCOL:-}}" = tsubasa ]; then printf 'onebox-tsubasa'; else printf 'onebox-main'; fi
}

kns_emit_error() {
    local code="$1" message="$2" engine
    engine=$(kns_runtime_engine)
    jq -cn --arg version "$KNS_ADAPTER_VERSION" --arg job "${KNS_JOB_ID:-}" --arg machine "${KNS_MACHINE_UUID:-}" \
        --arg runtime "${KNS_RUNTIME_ID:-onebox-main}" --arg engine "$engine" --arg id "${KNS_INSTANCE_ID:-}" --arg code "$code" --arg message "$message" \
        '{schema:1,jobId:$job,machineUuid:$machine,status:"failed",runtime:{engine:$engine,id:$runtime},instances:(if $id == "" then [] else [{id:$id}] end),artifactVersion:$version,error:{code:$code,message:$message}}'
}

kns_emit_result() {
    local operation="$1" id="$2" changed="$3" installed="$4" state="$5" health="$6" engine
    engine=$(kns_runtime_engine)
    jq -cn --arg version "$KNS_ADAPTER_VERSION" --arg job "${KNS_JOB_ID:-}" --arg machine "${KNS_MACHINE_UUID:-}" \
        --arg runtime "${KNS_RUNTIME_ID:-onebox-main}" --arg engine "$engine" --arg operation "$operation" --arg id "$id" \
        --arg state "$state" --arg health "$health" --argjson changed "$changed" --argjson installed "$installed" \
        '{schema:1,jobId:$job,machineUuid:$machine,status:"succeeded",action:$operation,runtime:{engine:$engine,id:$runtime},instances:[{id:$id,installed:$installed,installState:$state,healthLevel:$health,changed:$changed}],artifactVersion:$version}'
}

kns_instance_file() { printf '%s/%s.json\n' "$KNS_INSTANCES_DIR" "$1"; }

kns_tsubasa_listen_json() {
    jq -cn --argjson port "$1" --argjson endPort "$2" '{host:"::",port:$port,endPort:$endPort,transport:"udp"}'
}

kns_tsubasa_resources_json() {
    local id="$1" tag="$2" port="$3" end_port="$4" state_present="$5" config_present="$6" unit_present="$7"
    local range_id="$port"
    [ "$port" = "$end_port" ] || range_id="${port}-${end_port}"
    jq -cn --arg id "$id" --arg tag "$tag" --arg range "$range_id/udp" \
        --argjson state "$state_present" --argjson config "$config_present" --argjson unit "$unit_present" '
      [{type:"oneboxInbound",id:$tag,owned:true,shared:false,present:true,referenceCount:1,action:"remove"},
       {type:"tsubasaState",id:"/etc/onebox/tsubasa.json",owned:true,shared:false,present:$state,referenceCount:(if $state then 1 else 0 end),action:(if $state then "remove" else "already_absent" end)},
       {type:"tsubasaConfig",id:"/etc/onebox/tsubasa.toml",owned:true,shared:false,present:$config,referenceCount:(if $config then 1 else 0 end),action:(if $config then "remove" else "already_absent" end)},
       {type:"tsubasaService",id:"onebox-tsubasa",owned:true,shared:false,present:$unit,referenceCount:(if $unit then 1 else 0 end),action:(if $unit then "remove" else "already_absent" end)},
       {type:"firewallRule",id:$range,owned:true,shared:false,present:true,referenceCount:1,action:"close"}]'
}

kns_tsubasa_client_json() {
    local id="$1" state="$2" password="$3" tag="${4:-}" legacy="${5:-}"
    local port end_port look sni
    port=$(jq -r '.node.port' <<< "$state") || return 1
    end_port=$(jq -r '.node.end_port' <<< "$state") || return 1
    look=$(jq -r '.node.look' <<< "$state") || return 1
    sni=$(jq -r '.node.sni // ""' <<< "$state") || return 1
    [ -n "$tag" ] || tag=$(jq -r '.node.tag' <<< "$state") || return 1
    local resources
    resources=$(kns_tsubasa_resources_json "$id" "$tag" "$port" "$end_port" true true true) || return 1
    jq -cn --arg id "$id" --arg tag "$tag" --arg legacy "$legacy" --arg password "$password" \
        --argjson state "$state" --argjson resources "$resources" '
      ($state.node) as $n |
      ({id:$id,protocol:"tsubasa",tag:$tag,listen:{port:$n.port,endPort:$n.end_port,transport:"udp"},
        tls:(if $n.look == "quic" then {security:"quic",sni:$n.sni} else {security:"none"} end),
        credential:{type:"password",value:$password},
        tsubasa:{port:$n.port,endPort:$n.end_port,transport:$n.transport,look:$n.look,sni:($n.sni // ""),tunAddr:$n.tun_addr,version:$n.version},
        resources:$resources}
       + (if $legacy == "" then {} else {legacyTag:$legacy} end))
      ' || return 1
}

kns_schema() {
    cat <<EOF
{"schema":1,"adapterVersion":"$KNS_ADAPTER_VERSION","scriptVersion":"$ONEBOX_SCRIPT_VERSION","runtime":{"engine":"sing-box","id":"onebox-main"},"commands":["install","reconfigure","reinstall","enable","disable","status","runtime-status","update-script","update-kernel","uninstall","list","discover","import","claim","schema"],"actions":["install","reconfigure","reinstall","enable","disable","uninstall","import","claim","update-script","update-kernel"],"protocols":{"vless":{"transports":["tcp"],"security":"reality"},"hysteria2":{"transports":["udp"]},"tuic":{"transports":["udp"]},"anytls":{"transports":["tcp"]},"shadowsocks":{"transports":["tcp+udp"]},"trojan":{"transports":["tcp"]},"vmess":{"transports":["tcp"]},"tsubasa":{"transports":["udp"],"runtime":{"engine":"tsubasa-tun","id":"onebox-tsubasa"}}},"runtimes":[{"protocols":["vless","hysteria2","tuic","anytls","shadowsocks","trojan","vmess"],"engine":"sing-box","id":"onebox-main"},{"protocols":["tsubasa"],"engine":"tsubasa-tun","id":"onebox-tsubasa"}],"request":{"required":["schema","jobId","machineUuid","action","runtime","idempotencyKey","report"],"instance":{"required":["id","protocol","listenPort","transport","options"],"optional":{"listenAddress":"::, 0.0.0.0, 127.0.0.1, or ::1; default ::","legacyTag":"existing inbound tag for read-only import or explicit claim"},"options":{"security":"reality for vless; quic or none for tsubasa","sni":"optional for VLESS Reality and TLS/QUIC protocols (automatically optimized by OneBox when omitted)","method":"optional for shadowsocks","alpn":"optional TLS ALPN array","allowInsecure":"optional client skip-cert-verify boolean","flow":"optional VLESS flow, default xtls-rprx-vision","fingerprint":"optional Reality client fingerprint","spiderX":"optional Reality spiderX path","handshakeServer":"optional Reality handshake server host","handshakePort":"optional Reality handshake server port","upMbps":"optional Hysteria2 upload Mbps","downMbps":"optional Hysteria2 download Mbps","obfs":"optional Hysteria2 obfs type (salamander)","obfsPassword":"optional Hysteria2 obfs password","alterId":"optional VMess alterId, default 0","cipher":"optional VMess cipher, default auto","congestionControl":"optional TUIC congestion control, default bbr","udpRelayMode":"optional TUIC UDP relay mode, default native","endPort":"optional Tsubasa end UDP port (range up to 64 ports)","transport":"optional Tsubasa transport udp or auto, default udp","look":"optional Tsubasa look quic or off, default quic","tunAddr":"optional Tsubasa TUN CIDR, default 10.9.0.1/24","tsubasaVersion":"optional Tsubasa server version, default 310.34 or latest"}},"upgrade":{"update-script":{"scriptSha256":"fixed SHA-256 of the trusted installer artifact; instance is null"},"update-kernel":{"version":"latest stable sing-box release; instance is null"}}},"callback":{"method":"POST","contentType":"application/json","authorization":"Bearer report.oneTimeToken","successStatus":"any HTTP 2xx"},"result":{"stdout":"redacted JSON; never contains node credentials","discovery":"metadata only; never contains credentials","runtimeStatus":{"oneboxScriptVersion":"string","oneboxScriptSha256":"sha256","singBoxVersion":"semver","serviceState":"active, inactive, or unknown"},"operationResult":"script or kernel upgrade result with versions and checksums"},"requestTransport":"root-owned mode-0600 JSON file"}
EOF
}

kns_list() {
    local file
    [ -d "$KNS_INSTANCES_DIR" ] || { printf '{"schema":1,"runtime":{"engine":"sing-box","id":"onebox-main"},"instances":[]}\n'; return 0; }
    for file in "$KNS_INSTANCES_DIR"/*.json; do
        [ -f "$file" ] && [ ! -L "$file" ] || continue
        jq -c 'del(.client,.requestHash)' "$file" || return 1
    done | jq -s --arg version "$KNS_ADAPTER_VERSION" '[.[] | . as $x | {id:$x.id,machineUuid:$x.machineUuid,runtimeId:$x.runtimeId,protocol:$x.protocol,tag:$x.tag,listen:$x.listen,updatedAt:$x.updatedAt}] | {schema:1,adapterVersion:$version,runtime:{engine:"sing-box",id:"onebox-main"},instances:.}'
}

onebox_certificate_domain() {
    KNS_CERT_COMMON_NAME=''
    certificate_common_name "$1" && KNS_CERT_COMMON_NAME="$CERT_COMMON_NAME"
}

kns_discover() {
    local file registered='[]' real_domain self_domain='' public_key_ports='' port pub_var pub separator=''
    local tsubasa_discovered='[]' tsubasa_present=false tsubasa_tag='' tsubasa_config_ok=false tsubasa_binary_ok=false
    local -a manifests=() reality_ports=()
    require_config readonly || return 1
    hopping_load || return 1
    if [ -d "$KNS_INSTANCES_DIR" ] && [ ! -L "$KNS_INSTANCES_DIR" ]; then
        for file in "$KNS_INSTANCES_DIR"/*.json; do
            [ -f "$file" ] && [ ! -L "$file" ] || continue
            manifests+=("$file")
        done
    fi
    if [ "${#manifests[@]}" -gt 0 ]; then
        registered=$(jq -s '[.[] | .tag? | strings] | unique' "${manifests[@]}") || return 1
    fi
    load_secrets || return 1
    real_domain=${REAL_DOMAIN:-}
    self_domain=${SELF_DOMAIN:-}
    if [ -z "$self_domain" ] && [ -s "$CERT_DIR/self.cer" ] &&
       certificate_common_name "$CERT_DIR/self.cer"; then
        self_domain="$CERT_COMMON_NAME"
    fi
    [ -n "$self_domain" ] || self_domain="$DEFAULT_SELF_SNI"
    # Prefer OneBox metadata. A single openssl process is a legacy fallback;
    # avoid the former openssl|sed|tr pipeline in constrained containers.
    if [ -z "$real_domain" ] && [ -s "$CERT_DIR/real.cer" ]; then
        onebox_certificate_domain "$CERT_DIR/real.cer" && real_domain="$KNS_CERT_COMMON_NAME"
    fi
    while IFS= read -r port; do
        [[ "$port" =~ ^[0-9]{1,5}$ ]] && [ "$port" -ge 1 ] && [ "$port" -le 65535 ] || continue
        pub_var="REALITY_PUB_${port}"; pub=${!pub_var:-}
        [ -n "$pub" ] || continue
        reality_ports+=("$port")
    done < <(jq -r '.inbounds[]? | select(.type == "vless" and .tls.reality.enabled == true) | .listen_port // empty' "$CONFIG_FILE")
    for port in "${reality_ports[@]}"; do
        public_key_ports+="${separator}${port}"
        separator=,
    done
    public_key_ports="[${public_key_ports}]"
    if tsubasa_load_state 2>/dev/null; then
        if tsubasa_state_present; then
            tsubasa_present=true
            tsubasa_tag=$(jq -r '.node.tag // empty' <<< "$TSUBASA_STATE") || tsubasa_tag=""
            if [ -f "$TSUBASA_CONFIG_FILE" ] && [ ! -L "$TSUBASA_CONFIG_FILE" ]; then tsubasa_config_ok=true; fi
            if [ -f "$TSUBASA_BIN" ] && [ ! -L "$TSUBASA_BIN" ] && [ -x "$TSUBASA_BIN" ]; then tsubasa_binary_ok=true; fi
            tsubasa_discovered=$(jq -cn --argjson registered "$registered" --arg tag "$tsubasa_tag" \
                --argjson configOk "$tsubasa_config_ok" --argjson binaryOk "$tsubasa_binary_ok" \
                '.node as $n |
                {tag:$tag,protocol:"tsubasa",listen:{port:$n.port,endPort:$n.end_port,address:"::",transport:"udp"},
                 managed:(($registered | index($tag)) != null),
                 importable:($configOk and $binaryOk and (($registered | index($tag)) == null) and ($tag|test("^[A-Za-z0-9._:-]{1,128}$"))),
                 options:{security:(if $n.look == "quic" then "quic" else "none" end),sni:($n.sni // ""),method:"",
                   look:$n.look,transport:$n.transport,tunAddr:$n.tun_addr,tsubasaVersion:$n.version},
                 reason:(if (($registered | index($tag)) != null) then "already_managed" elif ($tag|test("^[A-Za-z0-9._:-]{1,128}$"))|not then "invalid_tag" elif (($configOk and $binaryOk)|not) then "unsupported_or_incomplete_config" else "" end)}' <<< "$TSUBASA_STATE") || tsubasa_discovered='[]'
        fi
    fi
    jq -c --arg version "$KNS_ADAPTER_VERSION" --argjson hops "$HOPPING_STATE" --argjson registered "$registered" --arg real "$real_domain" --arg self "$self_domain" --argjson publicKeyPorts "$public_key_ports" --argjson tsubasa "$tsubasa_discovered" '
      [.inbounds[]? | select((.tag? | type) == "string" and .tag != "" and .tag != "dns-in") | . as $inbound |
       ($inbound.type // "unknown") as $type |
       ($inbound.listen_port // 0) as $port |
       ($inbound.users // []) as $users |
       (if $type == "hysteria2" or $type == "tuic" then "udp"
        elif $type == "shadowsocks" then "tcp+udp"
        elif $inbound.transport.type? == "ws" then "ws" else "tcp" end) as $transport |
       (if $type == "vless" then (if $inbound.tls.reality.enabled? == true and $transport == "tcp" then "reality" else "unsupported" end)
        elif $type == "shadowsocks" then "none" else "tls" end) as $security |
       (if $type == "vless" then $security else "" end) as $optionSecurity |
       ([ $inbound.tls.server_name,
          (if $type == "vless" then $inbound.tls.reality.handshake.server else null end),
          (if (($inbound.tls.certificate_path // "") | endswith("/real.cer")) then $real else null end),
          (if (($inbound.tls.certificate_path // "") | endswith("/self.cer")) then $self else null end) ]
        | map(select(type == "string" and length > 0)) | .[0] // "") as $sni |
       (($registered | index($inbound.tag)) != null) as $managed |
       ($hops | has($inbound.tag)) as $hopping |
       (if $type == "vless" then ($security == "reality" and ($users|length) == 1 and (($users[0].uuid // "")|test("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$")) and (($inbound.tls.reality.short_id[0] // "")|length) > 0 and (($inbound.listen_port // 0) > 0) and (($publicKeyPorts | index($port)) != null))
        elif $type == "shadowsocks" then ((["aes-128-gcm","aes-256-gcm","chacha20-ietf-poly1305","2022-blake3-aes-128-gcm","2022-blake3-aes-256-gcm","2022-blake3-chacha20-poly1305"] | index($inbound.method // "")) != null and (($inbound.password // "")|length) > 0 and $transport == "tcp+udp" and ($port > 0))
        elif $type == "hysteria2" or $type == "anytls" then (($users|length) == 1 and (($users[0].password // "")|length) > 0 and ($port > 0))
        elif $type == "tuic" then (($users|length) == 1 and (($users[0].uuid // "")|test("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$")) and (($users[0].password // "")|length) > 0 and ($port > 0))
        else false end) as $credentialShape |
       (($inbound.listen // "::") as $listenAddr |
        {tag:$inbound.tag,protocol:$type,listen:{port:(if ($port|type)=="number" then $port else 0 end),address:$listenAddr,transport:$transport},managed:$managed,
         importable:($credentialShape and ($managed|not) and ($hopping|not) and ($inbound.tag|test("^[A-Za-z0-9._:-]{1,128}$")) and ((["::","0.0.0.0"] | index($listenAddr)) != null) and ($type == "shadowsocks" or $sni != "")),
         options:{security:$optionSecurity,sni:$sni,method:($inbound.method // "")},
         reason:(if $managed then "already_managed" elif $hopping then "port_hopping_requires_onebox" elif (["::","0.0.0.0"] | index($listenAddr)) == null then "unsupported_listen_address" elif (($inbound.tag|test("^[A-Za-z0-9._:-]{1,128}$"))|not) then "invalid_tag" elif (["vless","hysteria2","tuic","anytls","shadowsocks"] | index($type)) == null then "unsupported_protocol" elif ($users|length) > 1 then "multiple_users" elif $type != "shadowsocks" and $sni == "" then "missing_sni" elif $credentialShape then "" else "unsupported_or_incomplete_config" end)})]
      + $tsubasa | {schema:1,adapterVersion:$version,runtime:{engine:"sing-box",id:"onebox-main"},instances:.}' "$CONFIG_FILE"
}

kns_config_transport_references() {
    local port="$1" network="$2"
    [ -r "$CONFIG_FILE" ] || return 2
    jq -er --argjson port "$port" --arg network "$network" '
      [.inbounds[]? | select(.listen_port == $port) | select(
        if $network == "tcp" then (.type != "hysteria2" and .type != "tuic")
        elif $network == "udp" then (.type == "hysteria2" or .type == "tuic" or .type == "shadowsocks" or (.type != "vless" and .type != "trojan" and .type != "vmess" and .type != "anytls"))
        else true end
      )] | length' "$CONFIG_FILE"
}

kns_close_unused_firewall() {
    local port="$1" network="$2" proto refs failed=0
    case "$network" in tcp|udp) set -- "$network" ;; tcp+udp) set -- tcp udp ;; *) return 1 ;; esac
    for proto in "$@"; do
        refs=$(kns_config_transport_references "$port" "$proto") || return 1
        if [ "$refs" -eq 0 ]; then
            if ! close_fw_port "$port" "$proto" || ! remove_fw_record "$port" "$proto"; then failed=1; fi
        fi
    done
    return "$failed"
}

kns_status_preview() {
    local id="$1" tag="$2" port="$3" network="$4" config_present="$5"
    local complete=false tcp_refs=0 udp_refs=0 total_refs=0 certificate_present=false
    if [ -r "$CONFIG_FILE" ] && jq -e 'type == "object" and (.inbounds | type == "array")' "$CONFIG_FILE" >/dev/null 2>&1; then
        complete=true
        total_refs=$(jq -r '.inbounds | length' "$CONFIG_FILE") || return 1
        tcp_refs=$(kns_config_transport_references "$port" tcp) || return 1
        udp_refs=$(kns_config_transport_references "$port" udp) || return 1
    fi
    if [ -e "$KNS_CERTS_DIR/${id}.cer" ] || [ -e "$KNS_CERTS_DIR/${id}.key" ]; then certificate_present=true; fi
    jq -cn --arg id "$id" --arg tag "$tag" --arg port "$port" --arg network "$network" \
        --argjson complete "$complete" --argjson configPresent "$config_present" --argjson tcpRefs "$tcp_refs" \
        --argjson udpRefs "$udp_refs" --argjson totalRefs "$total_refs" --argjson certificatePresent "$certificate_present" '
      {complete:$complete,serviceImpact:"reload",resources:(
        [{type:"instanceRecord",id:$id,owned:true,shared:false,present:true,referenceCount:1,action:"remove"},
         {type:"configFragment",id:$tag,owned:true,shared:false,present:$configPresent,referenceCount:(if $configPresent then 1 else 0 end),action:(if $configPresent then "remove" else "already_absent" end)},
         {type:"certificateFiles",id:$id,owned:true,shared:false,present:$certificatePresent,referenceCount:(if $certificatePresent then 1 else 0 end),action:(if $certificatePresent then "remove" else "already_absent" end)},
         {type:"runtimeService",id:"onebox",owned:false,shared:true,present:true,referenceCount:$totalRefs,action:"reload"},
         (if $network == "udp" or $network == "tcp+udp" then {type:"firewallRule",id:($port+"/udp"),owned:true,shared:($udpRefs>1),present:($udpRefs>0),referenceCount:$udpRefs,action:(if $udpRefs>1 then "preserve" elif $udpRefs==1 then "close" else "already_absent" end)} else null end),
         (if $network == "tcp" or $network == "tcp+udp" then {type:"firewallRule",id:($port+"/tcp"),owned:true,shared:($tcpRefs>1),present:($tcpRefs>0),referenceCount:$tcpRefs,action:(if $tcpRefs>1 then "preserve" elif $tcpRefs==1 then "close" else "already_absent" end)} else null end)] | map(select(. != null))
      )}'
}

kns_tsubasa_status_preview() {
    local id="$1" tag="$2" port="$3" end_port="$4"
    local state_present=false config_present=false unit_present=false resources
    if tsubasa_state_present && [ "$(tsubasa_state_tag 2>/dev/null || :)" = "$tag" ]; then state_present=true; fi
    if [ -f "$TSUBASA_CONFIG_FILE" ] && [ ! -L "$TSUBASA_CONFIG_FILE" ]; then config_present=true; fi
    if [ -f "$(tsubasa_service_unit_path)" ] && [ ! -L "$(tsubasa_service_unit_path)" ]; then unit_present=true; fi
    resources=$(kns_tsubasa_resources_json "$id" "$tag" "$port" "$end_port" "$state_present" "$config_present" "$unit_present") || return 1
    jq -cn --argjson state "$state_present" --argjson config "$config_present" --argjson unit "$unit_present" --argjson resources "$resources" \
        '{complete:($state and $config),serviceImpact:"stop",resources:$resources}'
}

kns_tsubasa_status() {
    local file="$1" tag port end_port service health=L0 installed=false enabled=false config_present=false
    local state_present=false unit_present=false manifest_enabled=true p all_listening=true sockets
    tag=$(jq -er '.tag | strings' "$file") || { kns_emit_error invalid_state 'Tsubasa 实例登记文件无效。'; return 1; }
    port=$(jq -er '.listen.port | numbers' "$file") || { kns_emit_error invalid_state 'Tsubasa 实例监听端口无效。'; return 1; }
    end_port=$(jq -r '.listen.endPort // .listen.port' "$file") || return 1
    manifest_enabled=$(jq -r 'if has("enabled") then (.enabled | tostring) else "true" end' "$file") || return 1
    if tsubasa_state_present && [ "$(tsubasa_state_tag 2>/dev/null || :)" = "$tag" ]; then state_present=true; fi
    if [ -f "$TSUBASA_CONFIG_FILE" ] && [ ! -L "$TSUBASA_CONFIG_FILE" ]; then config_present=true; fi
    if [ -f "$(tsubasa_service_unit_path)" ] && [ ! -L "$(tsubasa_service_unit_path)" ]; then unit_present=true; fi
    if [ "$state_present" = true ] && [ "$config_present" = true ]; then installed=true; fi
    [ "$manifest_enabled" = true ] && enabled=true || enabled=false
    service=$(managed_service_state "$TSUBASA_SERVICE" 2>/dev/null || printf 'unknown')
    if [ "$installed" = true ] && [ "$enabled" = true ] && [ "$service" = active ] && command -v ss >/dev/null 2>&1; then
        sockets=$(ss -H -lunp 2>/dev/null || :)
        for ((p=port; p<=end_port; p++)); do
            if ! grep -q ":$p " <<< "$sockets"; then all_listening=false; break; fi
        done
        [ "$all_listening" = true ] && health=L1
    fi
    local preview
    preview=$(kns_tsubasa_status_preview "$KNS_INSTANCE_ID" "$tag" "$port" "$end_port") || preview='{"complete":false,"serviceImpact":"unknown","resources":[]}'
    jq -c --arg version "$KNS_ADAPTER_VERSION" --arg service "$service" --arg health "$health" \
        --argjson enabled "$enabled" --argjson installed "$installed" --argjson preview "$preview" '
      {schema:1,adapterVersion:$version,operation:"status",
       instance:{id,machineUuid,protocol,tag,listen,installed:$installed,enabled:$enabled,
         installState:(if $installed then (if $enabled then "installed" else "disabled" end) else "orphaned" end),
         serviceState:$service,healthLevel:$health,updatedAt,resources:$preview.resources,
         uninstallPreview:{complete:$preview.complete,serviceImpact:$preview.serviceImpact}},
       runtime:{engine:"tsubasa-tun",id:"onebox-tsubasa"}}' "$file"
}

kns_status() {
    local file="$KNS_INSTANCE_FILE" tag port service health=L0 installed=false enabled=false config_present=false manifest_enabled=false preview
    [ -f "$file" ] && [ ! -L "$file" ] || { kns_emit_result status "$KNS_INSTANCE_ID" false false not_installed unknown; return 0; }
    if [ "$(jq -r '.protocol // empty' "$file" 2>/dev/null)" = tsubasa ]; then kns_tsubasa_status "$file"; return $?; fi
    tag=$(jq -er '.tag | strings' "$file") || { kns_emit_error invalid_state '实例登记文件无效。'; return 1; }
    port=$(jq -er '.listen.port | numbers' "$file") || { kns_emit_error invalid_state '实例监听端口无效。'; return 1; }
    manifest_enabled=$(jq -r 'if has("enabled") then (.enabled | tostring) else "true" end' "$file") || return 1
    if [ -r "$CONFIG_FILE" ] && jq -e --arg tag "$tag" '.inbounds[]? | select(.tag == $tag)' "$CONFIG_FILE" >/dev/null 2>&1; then config_present=true; fi
    if [ "$config_present" = true ]; then enabled=true; installed=true
    elif [ "$manifest_enabled" = false ]; then enabled=false; installed=true
    else enabled=false; installed=false
    fi
    service=$(managed_service_state onebox 2>/dev/null || printf 'unknown')
    if [ "$installed" = true ] && [ "$enabled" = true ] && [ "$service" = active ] && command -v ss >/dev/null 2>&1 && ss -H -lntup "( sport = :$port )" 2>/dev/null | grep -q .; then health=L1; fi
    preview=$(kns_status_preview "$KNS_INSTANCE_ID" "$tag" "$port" "$(jq -er '.listen.transport | strings' "$file")" "$config_present") || preview='{"complete":false,"serviceImpact":"unknown","resources":[]}'
    jq -c --arg version "$KNS_ADAPTER_VERSION" --arg service "$service" --arg health "$health" --argjson enabled "$enabled" --argjson installed "$installed" --argjson preview "$preview" \
        '{schema:1,adapterVersion:$version,operation:"status",instance:{id,machineUuid,protocol,tag,listen,installed:$installed,enabled:$enabled,installState:(if $installed then (if $enabled then "installed" else "disabled" end) else "orphaned" end),serviceState:$service,healthLevel:$health,updatedAt,resources:$preview.resources,uninstallPreview:{complete:$preview.complete,serviceImpact:$preview.serviceImpact}} ,runtime:{engine:"sing-box",id:.runtimeId}}' "$file"
}

kns_current_kernel_version() {
    local output version
    [ -x /usr/local/lib/onebox/sing-box ] || return 1
    output=$(/usr/local/lib/onebox/sing-box version 2>/dev/null) || return 1
    version=$(sed -n '1{s/^sing-box version //; s/[[:space:]].*$//; p;}' <<< "$output")
    [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+([.-][A-Za-z0-9.-]+)?$ ]] || return 1
    printf '%s\n' "$version"
}

kns_runtime_status() {
    local installed_script=/usr/local/bin/onebox script_version=unversioned script_sha256='' kernel_version=unknown service_state=unknown
    require_config readonly || { kns_emit_error onebox_not_installed 'OneBox 配置不存在或不可读。'; return 1; }
    if [ -f "$installed_script" ] && [ ! -L "$installed_script" ]; then
        script_sha256=$(sha256sum "$installed_script" | awk '{print $1}') || return 1
        script_version=$(sed -n 's/^ONEBOX_SCRIPT_VERSION="\([0-9A-Za-z.-]*\)"$/\1/p' "$installed_script" | head -n 1)
        [ -n "$script_version" ] || script_version=unversioned
    fi
    kernel_version=$(kns_current_kernel_version 2>/dev/null) || kernel_version=unknown
    service_state=$(managed_service_state onebox 2>/dev/null) || service_state=unknown
    case "$service_state" in active) ;; inactive|stopped) service_state=inactive ;; *) service_state=unknown ;; esac
    jq -cn --arg adapter "$KNS_ADAPTER_VERSION" --arg scriptVersion "$script_version" --arg scriptSha256 "$script_sha256" \
        --arg kernelVersion "$kernel_version" --arg serviceState "$service_state" \
        '{schema:1,adapterVersion:$adapter,runtime:{engine:"sing-box",id:"onebox-main",oneboxScriptVersion:$scriptVersion,oneboxScriptSha256:$scriptSha256,singBoxVersion:$kernelVersion,serviceState:$serviceState}}'
}

kns_restore_script_backup() {
    local backup="$1" original_mode="$2"
    [ -f "$backup" ] && [ ! -L "$backup" ] || return 1
    [[ "$original_mode" =~ ^[0-7]{3,4}$ ]] || return 1
    chmod "$original_mode" "$backup" && mv -f -- "$backup" /usr/local/bin/onebox
}

kns_update_script() {
    local expected source actual backup='' current changed=false original_mode
    expected=$(jq -r '.upgrade.scriptSha256' "$KNS_REQUEST_FILE") || return 1
    [[ "$expected" =~ ^[0-9a-f]{64}$ ]] || { kns_emit_error invalid_request '固定的 OneBox 脚本 SHA-256 无效。'; return 1; }
    source=$(readlink -f -- "${BASH_SOURCE[0]}") || { kns_emit_error script_source_unavailable '无法定位已校验的 OneBox 安装脚本。'; return 1; }
    [ -f "$source" ] && [ ! -L "$source" ] && valid_script_file "$source" || { kns_emit_error script_source_invalid '已校验的 OneBox 脚本结构或语法无效。'; return 1; }
    actual=$(sha256sum "$source" | awk '{print $1}') || return 1
    [ "$actual" = "$expected" ] || { kns_emit_error script_digest_mismatch 'OneBox 脚本与 KNS 固定 SHA-256 不匹配。'; return 1; }
    [ -f /usr/local/bin/onebox ] && [ ! -L /usr/local/bin/onebox ] || { kns_emit_error onebox_script_missing '未找到可安全替换的 /usr/local/bin/onebox 管理脚本。'; return 1; }
    original_mode=$(stat -c '%a' -- /usr/local/bin/onebox) || { kns_emit_error onebox_script_mode_unavailable '无法读取现有 OneBox 管理脚本权限。'; return 1; }
    current=$(sha256sum /usr/local/bin/onebox | awk '{print $1}') || return 1
    if [ "$current" != "$expected" ]; then
        backup=$(mktemp /usr/local/bin/.onebox.rollback.XXXXXX) || return 1
        cp -p /usr/local/bin/onebox "$backup" && chmod 700 "$backup" || { rm -f -- "$backup"; return 1; }
        if ! fetch_script "$source"; then
            kns_restore_script_backup "$backup" "$original_mode" || kns_emit_error script_rollback_failed '脚本更新失败，旧脚本恢复失败；请使用 OneBox 管理脚本恢复记录。'
            return 1
        fi
        actual=$(sha256sum /usr/local/bin/onebox | awk '{print $1}') || actual=''
        if [ "$actual" != "$expected" ]; then
            kns_restore_script_backup "$backup" "$original_mode" || kns_emit_error script_rollback_failed '脚本校验失败，旧脚本恢复失败；请使用 OneBox 管理脚本恢复记录。'
            kns_emit_error script_verification_failed 'OneBox 管理脚本更新后 SHA-256 核验失败，已尝试恢复旧脚本。'
            return 1
        fi
        changed=true
    fi
    KNS_OPERATION_RESULT=$(jq -cn --arg version "$ONEBOX_SCRIPT_VERSION" --arg before "$current" --arg after "$expected" --argjson changed "$changed" \
        '{type:"script_update",version:$version,previousSha256:$before,scriptSha256:$after,changed:$changed}') || return 1
    if ! kns_callback; then
        if [ -n "$backup" ] && ! kns_restore_script_backup "$backup" "$original_mode"; then
            kns_emit_error script_rollback_failed '更新回调失败，旧管理脚本恢复失败；请检查 /usr/local/bin/.onebox.rollback.*。'
        fi
        kns_emit_error callback_failed 'OneBox 管理脚本更新结果未能回报 KNS；如果本次有更改，已尝试恢复原脚本。'
        return 1
    fi
    [ -z "$backup" ] || rm -f -- "$backup"
    printf 'KNS_OPERATION_RESULT=%s\n' "$KNS_OPERATION_RESULT"
}

kns_update_kernel() {
    local requested version previous service_before service_after current
    requested=$(jq -r '.upgrade.version' "$KNS_REQUEST_FILE") || return 1
    [ "$requested" = latest ] || { kns_emit_error invalid_request 'KNS 只接受经过确认的稳定版 latest 目标。'; return 1; }
    previous=$(kns_current_kernel_version) || { kns_emit_error kernel_version_unavailable '无法读取当前 sing-box 内核版本。'; return 1; }
    service_before=$(managed_service_state onebox 2>/dev/null) || { kns_emit_error service_state_unavailable '无法核实 OneBox 共享服务状态。'; return 1; }
    case "$service_before" in active) service_before=active ;; inactive|stopped) service_before=inactive ;; *) kns_emit_error service_state_unavailable 'OneBox 共享服务状态不明确，拒绝升级。'; return 1 ;; esac
    version=$(get_latest_version) || version=''
    [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+([.-][A-Za-z0-9.-]+)?$ ]] || { kns_emit_error latest_version_unavailable '无法取得有效的 sing-box 稳定版版本号。'; return 1; }
    if [ "$version" != "$previous" ]; then
        KNS_REQUIRE_KERNEL_DIGEST=1 install_kernel "$version" preserve || { kns_emit_error kernel_upgrade_failed 'sing-box 升级失败；OneBox 更新器已尝试恢复旧内核与配置，请核查机器状态。'; return 1; }
    fi
    current=$(kns_current_kernel_version) || { kns_emit_error kernel_version_unavailable '升级后无法读取 sing-box 内核版本。'; return 1; }
    service_after=$(managed_service_state onebox 2>/dev/null) || service_after=unknown
    case "$service_after" in active) ;; inactive|stopped) service_after=inactive ;; *) service_after=unknown ;; esac
    [ "$current" = "$version" ] || { kns_emit_error kernel_version_mismatch '升级后 sing-box 版本与目标不一致。'; return 1; }
    [ "$service_after" = "$service_before" ] || { kns_emit_error kernel_service_state_changed '内核安装后的共享服务状态与升级前不一致；请先核查机器状态。'; return 1; }
    KNS_OPERATION_RESULT=$(jq -cn --arg requested "$requested" --arg previous "$previous" --arg current "$current" --arg service "$service_after" \
        '{type:"kernel_update",requestedVersion:$requested,previousVersion:$previous,singBoxVersion:$current,serviceState:$service}') || return 1
    kns_callback || { kns_emit_error callback_failed '内核已更新，但结果未能回报 KNS；请通过只读版本核查确认。'; return 1; }
    printf 'KNS_OPERATION_RESULT=%s\n' "$KNS_OPERATION_RESULT"
}

kns_request_validate() {
    local request="$KNS_REQUEST_FILE" mode owner callback_authority callback_host callback_port request_parent
    [[ "$request" == "$KNS_REQUEST_DIR"/* && "$request" != *'/../'* && "$request" != *'/./'* ]] || { kns_emit_error invalid_request '请求文件必须位于 OneBox 受保护的 KNS requests 目录。'; return 1; }
    request_parent="${request%/*}"
    [ "$request_parent" = "$KNS_REQUEST_DIR" ] || { kns_emit_error invalid_request '请求文件必须直接位于 KNS requests 目录中。'; return 1; }
    [ -f "$request" ] && [ ! -L "$request" ] || { kns_emit_error invalid_request '请求文件必须是普通文件，且不能是符号链接。'; return 1; }
    mode=$(stat -c '%a' -- "$request" 2>/dev/null) || { kns_emit_error invalid_request '无法检查请求文件权限。'; return 1; }
    owner=$(stat -c '%u' -- "$request" 2>/dev/null) || { kns_emit_error invalid_request '无法检查请求文件所有者。'; return 1; }
    [ "$owner" = 0 ] && { [ "$mode" = 600 ] || [ "$mode" = 400 ]; } || { kns_emit_error invalid_request '请求文件必须由 root 拥有且权限为 0600 或 0400。'; return 1; }
    [ "$(wc -c < "$request" | tr -d ' ')" -le 65536 ] || { kns_emit_error invalid_request '请求文件超过 64 KiB。'; return 1; }
    jq -e --arg action "$KNS_COMMAND" '
      if type != "object" then false else
      ((keys - ["schema","jobId","machineUuid","action","runtime","instance","upgrade","idempotencyKey","report"]) | length == 0) and
      .schema == 1 and .action == $action and
      (.jobId | type == "string" and test("^[A-Za-z0-9._:-]{1,128}$")) and
      (.machineUuid | type == "string" and test("^[A-Za-z0-9._:-]{1,128}$")) and
      (.idempotencyKey | type == "string" and test("^[A-Za-z0-9._:-]{1,256}$")) and
      (. as $root | .runtime | type == "object" and ((keys - ["engine","id"]) | length == 0) and
        (if ($root.instance?.protocol? == "tsubasa") then .engine == "tsubasa-tun" and .id == "onebox-tsubasa"
         else .engine == "sing-box" and .id == "onebox-main" end)) and
      (if $action == "update-script" then
         .instance == null and (.upgrade | type == "object" and ((keys - ["scriptSha256"]) | length == 0) and (.scriptSha256 | type == "string" and test("^[0-9a-f]{64}$")))
       elif $action == "update-kernel" then
         .instance == null and (.upgrade | type == "object" and ((keys - ["version"]) | length == 0) and .version == "latest")
       else
         (.upgrade? == null) and
         (.instance | type == "object" and ((keys - ["id","protocol","listenPort","listenAddress","transport","options","legacyTag"]) | length == 0)) and
         (.instance.id | type == "string" and test("^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$")) and
         (.instance.protocol | type == "string" and length > 0 and length <= 32) and
         (.instance.listenPort | type == "number" and floor == . and . >= 1 and . <= 65535) and
         ((.instance.listenAddress // "::") | type == "string" and length > 0 and length <= 45) and
         (.instance.transport as $transport | (["tcp","udp","tcp+udp"] | index($transport)) != null) and
         (if ($action == "import" or $action == "claim") then (.instance.legacyTag | type == "string" and test("^[A-Za-z0-9._:-]{1,128}$")) else ((.instance | has("legacyTag")) | not) end) and
         (.instance.options | type == "object" and ((keys - ["security","sni","method","alpn","allowInsecure","flow","fingerprint","spiderX","handshakeServer","handshakePort","upMbps","downMbps","obfs","obfsPassword","alterId","cipher","congestionControl","udpRelayMode","endPort","transport","look","tunAddr","tsubasaVersion"]) | length == 0))
       end) and
      (.report | type == "object" and ((keys - ["callback","oneTimeToken"]) | length == 0)) and
      (.report.callback | type == "string" and test("^https://[A-Za-z0-9.-]+(:[0-9]{1,5})?/[A-Za-z0-9._~/-]*$")) and
      (.report.oneTimeToken | type == "string" and test("^[A-Za-z0-9._~-]{32,512}$"))
      end
    ' "$request" >/dev/null 2>&1 || { kns_emit_error invalid_request '请求字段、类型或格式不符合 KNS 任务 schema 1。'; return 1; }
    KNS_JOB_ID=$(jq -r '.jobId' "$request")
    KNS_MACHINE_UUID=$(jq -r '.machineUuid' "$request")
    KNS_INSTANCE_ID=$(jq -r '.instance.id // empty' "$request")
    KNS_RUNTIME_ID=$(jq -r '.runtime.id' "$request")
    KNS_IDEMPOTENCY_KEY=$(jq -r '.idempotencyKey' "$request")
    KNS_PROTOCOL=$(jq -r '.instance.protocol // empty' "$request")
    KNS_SECURITY=$(jq -r '.instance.options.security // empty' "$request")
    KNS_LISTEN_ADDR=$(jq -r '.instance.listenAddress // "::"' "$request")
    KNS_LISTEN_PORT=$(jq -r '.instance.listenPort // 0' "$request")
    KNS_NETWORK=$(jq -r '.instance.transport // empty' "$request")
    KNS_SNI=$(jq -r '.instance.options.sni // empty' "$request")
    KNS_METHOD=$(jq -r '.instance.options.method // "aes-128-gcm"' "$request")
    KNS_ALPN_JSON=$(jq -c '.instance.options.alpn // empty' "$request")
    KNS_ALLOW_INSECURE=$(jq -r '.instance.options.allowInsecure // empty' "$request")
    KNS_FLOW=$(jq -r '.instance.options.flow // "xtls-rprx-vision"' "$request")
    KNS_FINGERPRINT=$(jq -r '.instance.options.fingerprint // "chrome"' "$request")
    KNS_SPIDER_X=$(jq -r '.instance.options.spiderX // empty' "$request")
    KNS_HANDSHAKE_SERVER=$(jq -r '.instance.options.handshakeServer // empty' "$request")
    KNS_HANDSHAKE_PORT=$(jq -r '.instance.options.handshakePort // 443' "$request")
    KNS_UP_MBPS=$(jq -r '.instance.options.upMbps // 0' "$request")
    KNS_DOWN_MBPS=$(jq -r '.instance.options.downMbps // 0' "$request")
    KNS_OBFS=$(jq -r '.instance.options.obfs // empty' "$request")
    KNS_OBFS_PASSWORD=$(jq -r '.instance.options.obfsPassword // empty' "$request")
    KNS_ALTER_ID=$(jq -r '.instance.options.alterId // 0' "$request")
    KNS_VMESS_SECURITY=$(jq -r '.instance.options.cipher // "auto"' "$request")
    KNS_CONGESTION=$(jq -r '.instance.options.congestionControl // "bbr"' "$request")
    KNS_UDP_RELAY=$(jq -r '.instance.options.udpRelayMode // "native"' "$request")
    KNS_TSUBASA_END_PORT=$(jq -r '.instance.options.endPort // .instance.listenPort' "$request")
    KNS_TSUBASA_TRANSPORT=$(jq -r '.instance.options.transport // "udp"' "$request")
    KNS_TSUBASA_LOOK=$(jq -r '.instance.options.look // "quic"' "$request")
    KNS_TUN_ADDR=$(jq -r '.instance.options.tunAddr // "10.9.0.1/24"' "$request")
    KNS_TSUBASA_VERSION=$(jq -r '.instance.options.tsubasaVersion // "310.34"' "$request")
    KNS_LEGACY_TAG=$(jq -r '.instance.legacyTag // empty' "$request")
    KNS_CALLBACK_URL=$(jq -r '.report.callback' "$request")
    KNS_CALLBACK_TOKEN=$(jq -r '.report.oneTimeToken' "$request")
    KNS_INSTANCE_FILE=$(kns_instance_file "$KNS_INSTANCE_ID")
    KNS_UPDATE_VERSION=$(jq -r '.upgrade.version // empty' "$request")
    KNS_TARGET_SCRIPT_SHA256=$(jq -r '.upgrade.scriptSha256 // empty' "$request")
    callback_authority="${KNS_CALLBACK_URL#https://}"; callback_authority="${callback_authority%%/*}"; callback_host="${callback_authority%%:*}"
    if [[ "$callback_authority" == *:* ]]; then
        callback_port="${callback_authority#*:}"
        [[ "$callback_port" =~ ^[0-9]{1,5}$ ]] && [ "$callback_port" -ge 1 ] && [ "$callback_port" -le 65535 ] || { kns_emit_error invalid_request '回调 HTTPS 端口范围错误。'; return 1; }
    fi
    valid_host "$callback_host" || { kns_emit_error invalid_request '回调主机名格式错误。'; return 1; }
    case "$callback_host" in localhost|*.localhost|*.local) kns_emit_error invalid_request '回调必须使用可验证的 HTTPS 公网域名。'; return 1 ;; esac
    case "$KNS_COMMAND" in update-script|update-kernel) return 0 ;; esac
    case "$KNS_LISTEN_ADDR" in '::'|'0.0.0.0'|'127.0.0.1'|'::1') ;; *) kns_emit_error invalid_request 'listen.address 仅允许 ::、0.0.0.0、127.0.0.1 或 ::1。'; return 1 ;; esac
    case "$KNS_PROTOCOL:$KNS_SECURITY:$KNS_NETWORK" in
      vless:reality:tcp) ;;
      hysteria2::udp) ;;
      tuic::udp|anytls::tcp|trojan::tcp|vmess::tcp|shadowsocks::tcp+udp) ;;
      tsubasa::udp|tsubasa:quic:udp|tsubasa:none:udp) ;;
      *) kns_emit_error unsupported_protocol '协议、传输类型不受支持或不匹配。'; return 1 ;;
    esac
    case "$KNS_PROTOCOL" in vless|hysteria2|tuic|anytls|shadowsocks|trojan|vmess|tsubasa) ;; *) kns_emit_error unsupported_protocol '不支持该协议。'; return 1 ;; esac
    case "$KNS_PROTOCOL" in
      vless)
        if [ -z "$KNS_SNI" ]; then
            resolve_reality_sni KNS_SNI || { kns_emit_error sni_selection_failed 'OneBox 无法自动优选 Reality SNI。'; return 1; }
        fi
        valid_host "$KNS_SNI" || { kns_emit_error invalid_request 'Reality SNI 必须是有效域名。'; return 1; } ;;
      hysteria2|tuic|anytls|trojan|vmess)
        if [ -z "$KNS_SNI" ]; then
            resolve_reality_sni KNS_SNI || { kns_emit_error sni_selection_failed 'OneBox 无法自动优选 TLS SNI。'; return 1; }
        fi
        valid_host "$KNS_SNI" || { kns_emit_error invalid_request 'TLS SNI 必须是有效域名。'; return 1; } ;;
      tsubasa)
        case "$KNS_LISTEN_ADDR" in '::'|'0.0.0.0') ;; *) kns_emit_error invalid_request 'Tsubasa 必须监听 :: 或 0.0.0.0。'; return 1 ;; esac
        case "$KNS_TSUBASA_TRANSPORT" in udp|auto) ;; *) kns_emit_error invalid_request 'Tsubasa transport 只支持 udp 或 auto。'; return 1 ;; esac
        case "$KNS_TSUBASA_LOOK" in quic|off) ;; *) kns_emit_error invalid_request 'Tsubasa look 只支持 quic 或 off。'; return 1 ;; esac
        if [ "$KNS_TSUBASA_LOOK" = off ]; then
            [ -z "$KNS_SNI" ] || { kns_emit_error invalid_request 'Tsubasa look=off 时不使用 SNI。'; return 1; }
            [ "$KNS_SECURITY" != quic ] || { kns_emit_error invalid_request 'Tsubasa look=off 不接受 quic security。'; return 1; }
        else
            [ "$KNS_SECURITY" != none ] || { kns_emit_error invalid_request 'Tsubasa look=quic 需要 quic security。'; return 1; }
            if [ -z "$KNS_SNI" ]; then
                local tsubasa_try
                for tsubasa_try in 1 2 3; do
                    resolve_reality_sni KNS_SNI || { kns_emit_error sni_selection_failed 'OneBox 无法自动优选 Tsubasa SNI。'; return 1; }
                    tsubasa_sni_allowed_host "$KNS_SNI" && break
                    KNS_SNI=""
                done
            fi
            tsubasa_sni_allowed_host "$KNS_SNI" || { kns_emit_error invalid_request 'Tsubasa 需要有效的 QUIC SNI，且禁止 cloudflare.com。'; return 1; }
        fi
        valid_tsubasa_ports "$KNS_LISTEN_PORT" "$KNS_TSUBASA_END_PORT" || { kns_emit_error invalid_request 'Tsubasa 端口范围最多 64 个连续端口。'; return 1; }
        valid_tun_addr "$KNS_TUN_ADDR" || { kns_emit_error invalid_request 'Tsubasa TUN CIDR 无效。'; return 1; }
        tsubasa_version_supported "$KNS_TSUBASA_VERSION" || { kns_emit_error invalid_request 'Tsubasa 版本须为 310.34 或更新版本。'; return 1; } ;;
    esac
    if [ "$KNS_PROTOCOL" != tsubasa ]; then
        if jq -e '.instance.options | has("endPort") or has("transport") or has("look") or has("tunAddr") or has("tsubasaVersion")' "$KNS_REQUEST_FILE" >/dev/null 2>&1; then
            kns_emit_error invalid_request 'Tsubasa 专属选项不能用于其他协议。'; return 1
        fi
    fi
    if [ "$KNS_PROTOCOL" = shadowsocks ]; then
        case "$KNS_METHOD" in aes-128-gcm|aes-256-gcm|chacha20-ietf-poly1305|2022-blake3-aes-128-gcm|2022-blake3-aes-256-gcm|2022-blake3-chacha20-poly1305) ;; *) kns_emit_error invalid_request 'Shadowsocks method 不受支持。'; return 1 ;; esac
    fi
    if [ -n "$KNS_ALPN_JSON" ]; then
        printf '%s' "$KNS_ALPN_JSON" | jq -e 'type == "array" and length <= 8 and all(.[]; type == "string" and test("^[A-Za-z0-9._/-]{1,32}$"))' >/dev/null 2>&1 || { kns_emit_error invalid_request 'alpn 必须是 1–8 个合法字符串。'; return 1; }
    fi
    case "$KNS_ALLOW_INSECURE" in ''|true|false) ;; *) kns_emit_error invalid_request 'allowInsecure 必须是布尔值。'; return 1 ;; esac
    case "$KNS_FLOW" in ''|xtls-rprx-vision) ;; *) kns_emit_error invalid_request 'flow 只支持 xtls-rprx-vision 或留空。'; return 1 ;; esac
    case "$KNS_FINGERPRINT" in chrome|firefox|safari|ios|android|edge|360|qq|random) ;; *) kns_emit_error invalid_request 'fingerprint 不受支持。'; return 1 ;; esac
    if [ -n "$KNS_SPIDER_X" ] && [ "${#KNS_SPIDER_X}" -gt 256 ]; then kns_emit_error invalid_request 'spiderX 过长。'; return 1; fi
    if [ -n "$KNS_HANDSHAKE_SERVER" ]; then valid_host "$KNS_HANDSHAKE_SERVER" || { kns_emit_error invalid_request 'handshakeServer 必须是有效域名或 IP。'; return 1; }; fi
    case "$KNS_HANDSHAKE_PORT" in ''|*[!0-9]*) kns_emit_error invalid_request 'handshakePort 必须是 1–65535 的整数。'; return 1 ;; esac
    [ "$KNS_HANDSHAKE_PORT" -ge 1 ] && [ "$KNS_HANDSHAKE_PORT" -le 65535 ] || { kns_emit_error invalid_request 'handshakePort 必须是 1–65535 的整数。'; return 1; }
    case "$KNS_UP_MBPS" in ''|*[!0-9]*) kns_emit_error invalid_request 'upMbps 必须是非负整数。'; return 1 ;; esac
    case "$KNS_DOWN_MBPS" in ''|*[!0-9]*) kns_emit_error invalid_request 'downMbps 必须是非负整数。'; return 1 ;; esac
    case "$KNS_OBFS" in ''|salamander) ;; *) kns_emit_error invalid_request 'obfs 只支持 salamander 或留空。'; return 1 ;; esac
    if [ "$KNS_OBFS" = salamander ] && [ -z "$KNS_OBFS_PASSWORD" ]; then kns_emit_error invalid_request 'obfs=salamander 需要 obfsPassword。'; return 1; fi
    if [ -n "$KNS_OBFS_PASSWORD" ] && [ "${#KNS_OBFS_PASSWORD}" -gt 256 ]; then kns_emit_error invalid_request 'obfsPassword 过长。'; return 1; fi
    case "$KNS_ALTER_ID" in ''|*[!0-9]*) kns_emit_error invalid_request 'alterId 必须是非负整数。'; return 1 ;; esac
    case "$KNS_VMESS_SECURITY" in auto|aes-128-gcm|chacha20-poly1305|zero|none) ;; *) kns_emit_error invalid_request 'VMess cipher 不受支持。'; return 1 ;; esac
    case "$KNS_CONGESTION" in bbr|cubic|new_reno) ;; *) kns_emit_error invalid_request 'congestionControl 不受支持。'; return 1 ;; esac
    case "$KNS_UDP_RELAY" in native|quic) ;; *) kns_emit_error invalid_request 'udpRelayMode 不受支持。'; return 1 ;; esac
    return 0
}

kns_prepare_certificate() {
    case "$KNS_PROTOCOL" in vless|shadowsocks) KNS_CERT_SECURE=true; return 0 ;; esac
    command -v openssl >/dev/null 2>&1 || return 1
    if [ -s "$CERT_DIR/real.cer" ] && [ -s "$CERT_DIR/real.key" ] &&
       [ ! -L "$CERT_DIR/real.cer" ] && [ ! -L "$CERT_DIR/real.key" ] &&
       openssl x509 -in "$CERT_DIR/real.cer" -noout -checkend 0 >/dev/null 2>&1 &&
       openssl x509 -in "$CERT_DIR/real.cer" -noout -checkhost "$KNS_SNI" >/dev/null 2>&1; then
        KNS_CERT="$CERT_DIR/real.cer"; KNS_KEY="$CERT_DIR/real.key"; KNS_CERT_SECURE=true
        return 0
    fi
    mkdir -p "$KNS_CERTS_DIR" && chmod 700 "$KNS_STATE_DIR" "$KNS_CERTS_DIR" || return 1
    KNS_CERT="$KNS_CERTS_DIR/${KNS_INSTANCE_ID}.cer"
    KNS_KEY="$KNS_CERTS_DIR/${KNS_INSTANCE_ID}.key"
    local stage
    stage=$(mktemp -d "$KNS_CERTS_DIR/.${KNS_INSTANCE_ID}.XXXXXX") || return 1
    if ! openssl req -x509 -nodes -days 3650 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 \
        -keyout "$stage/key" -out "$stage/cert" -subj "/CN=${KNS_SNI}" \
        -addext "subjectAltName=DNS:${KNS_SNI}" >/dev/null 2>&1 ||
        ! openssl x509 -in "$stage/cert" -noout -checkhost "$KNS_SNI" >/dev/null 2>&1 ||
        ! openssl pkey -in "$stage/key" -check -noout >/dev/null 2>&1; then
        rm -rf "$stage"; return 1
    fi
    chmod 644 "$stage/cert" && chmod 600 "$stage/key" &&
        mv -f "$stage/cert" "$KNS_CERT" && mv -f "$stage/key" "$KNS_KEY" || { rm -rf "$stage"; return 1; }
    rmdir "$stage" 2>/dev/null || :
    KNS_CERT_SECURE=false
    return 0
}

kns_previous_value() {
    local protocol="$1" expression="$2"
    [ -f "$KNS_INSTANCE_FILE" ] && [ ! -L "$KNS_INSTANCE_FILE" ] || return 1
    [ "$(jq -r '.protocol // empty' "$KNS_INSTANCE_FILE" 2>/dev/null)" = "$protocol" ] || return 1
    jq -er "$expression | strings | select(length > 0)" "$KNS_INSTANCE_FILE" 2>/dev/null
}

kns_generate_node() {
    local uuid password keys private_key public_key short_id tag="$KNS_TAG" port="$KNS_LISTEN_PORT"
    KNS_CERT_SECURE=true
    kns_prepare_certificate || return 1
    if [ -n "$KNS_ALLOW_INSECURE" ]; then KNS_CLIENT_INSECURE="$KNS_ALLOW_INSECURE"; else [ "$KNS_CERT_SECURE" = true ] && KNS_CLIENT_INSECURE=false || KNS_CLIENT_INSECURE=true; fi
    KNS_ALPN_EFFECTIVE="$KNS_ALPN_JSON"
    if [ -z "$KNS_ALPN_EFFECTIVE" ]; then
        case "$KNS_PROTOCOL" in
            hysteria2|tuic) KNS_ALPN_EFFECTIVE='["h3"]' ;;
            *) KNS_ALPN_EFFECTIVE='["h2","http/1.1"]' ;;
        esac
    fi
    case "$KNS_PROTOCOL" in
      vless)
        uuid=$(kns_previous_value vless '.client.credential.value') || uuid=$(/usr/local/lib/onebox/sing-box generate uuid 2>/dev/null) || return 1
        private_key=$(kns_previous_value vless '.inbound.tls.reality.private_key' || :)
        public_key=$(kns_previous_value vless '.client.tls.publicKey' || :)
        short_id=$(kns_previous_value vless '.client.tls.shortId' || :)
        if [ -z "$private_key" ] || [ -z "$public_key" ] || [ -z "$short_id" ]; then
            keys=$(/usr/local/lib/onebox/sing-box generate reality-keypair 2>/dev/null) || return 1
            private_key=$(printf '%s\n' "$keys" | awk -F': ' '$1=="PrivateKey" {print $2}')
            public_key=$(printf '%s\n' "$keys" | awk -F': ' '$1=="PublicKey" {print $2}')
            short_id=$(/usr/local/lib/onebox/sing-box generate rand --hex 4 2>/dev/null) || return 1
        fi
        [ -n "$private_key" ] && [ -n "$public_key" ] && [ -n "$short_id" ] || return 1
        KNS_INBOUND=$(jq -cn --arg tag "$tag" --arg addr "$KNS_LISTEN_ADDR" --arg uuid "$uuid" --arg sni "$KNS_SNI" --arg pk "$private_key" --arg sid "$short_id" --arg flow "$KNS_FLOW" --argjson alpn "$KNS_ALPN_EFFECTIVE" --arg hs "$KNS_HANDSHAKE_SERVER" --argjson hp "$KNS_HANDSHAKE_PORT" --argjson p "$port" '{type:"vless",tag:$tag,listen:$addr,listen_port:$p,users:[{uuid:$uuid,flow:$flow}],tls:{enabled:true,server_name:$sni,alpn:$alpn,reality:{enabled:true,handshake:{server:(if $hs == "" then $sni else $hs end),server_port:$hp},private_key:$pk,short_id:[$sid]}}}') || return 1
        KNS_CLIENT=$(jq -cn --arg uuid "$uuid" --arg sni "$KNS_SNI" --arg pub "$public_key" --arg sid "$short_id" --arg flow "$KNS_FLOW" --argjson alpn "$KNS_ALPN_EFFECTIVE" '{credentials:{uuid:$uuid,flow:$flow},tls:{enabled:true,security:"reality",server_name:$sni,public_key:$pub,short_id:$sid,alpn:$alpn}}') || return 1
        ;;
      hysteria2)
        password=$(kns_previous_value hysteria2 '.client.credential.value') || password=$(/usr/local/lib/onebox/sing-box generate rand --hex 16 2>/dev/null) || return 1
        KNS_INBOUND=$(jq -cn --arg tag "$tag" --arg addr "$KNS_LISTEN_ADDR" --arg pass "$password" --arg cert "$KNS_CERT" --arg key "$KNS_KEY" --argjson p "$port" --argjson up "$KNS_UP_MBPS" --argjson down "$KNS_DOWN_MBPS" --arg obfs "$KNS_OBFS" --arg obfsPass "$KNS_OBFS_PASSWORD" --argjson alpn "$KNS_ALPN_EFFECTIVE" '({type:"hysteria2",tag:$tag,listen:$addr,listen_port:$p,users:[{password:$pass}],up_mbps:$up,down_mbps:$down,tls:{enabled:true,alpn:$alpn,certificate_path:$cert,key_path:$key}} + (if $obfs == "salamander" then {obfs:{type:"salamander",password:$obfsPass}} else {} end))') || return 1
        KNS_CLIENT=$(jq -cn --arg pass "$password" --arg sni "$KNS_SNI" --argjson insecure "$KNS_CLIENT_INSECURE" --argjson alpn "$KNS_ALPN_EFFECTIVE" '{credentials:{password:$pass},tls:{enabled:true,server_name:$sni,alpn:$alpn,allow_insecure:$insecure}}') || return 1
        ;;
      tuic)
        uuid=$(kns_previous_value tuic '.client.credential.uuid') || uuid=$(/usr/local/lib/onebox/sing-box generate uuid 2>/dev/null) || return 1
        password=$(kns_previous_value tuic '.client.credential.password') || password=$(/usr/local/lib/onebox/sing-box generate rand --hex 16 2>/dev/null) || return 1
        KNS_INBOUND=$(jq -cn --arg tag "$tag" --arg addr "$KNS_LISTEN_ADDR" --arg uuid "$uuid" --arg pass "$password" --arg cert "$KNS_CERT" --arg key "$KNS_KEY" --argjson p "$port" --arg cc "$KNS_CONGESTION" --argjson alpn "$KNS_ALPN_EFFECTIVE" '{type:"tuic",tag:$tag,listen:$addr,listen_port:$p,users:[{uuid:$uuid,password:$pass}],congestion_control:$cc,tls:{enabled:true,alpn:$alpn,certificate_path:$cert,key_path:$key}}') || return 1
        KNS_CLIENT=$(jq -cn --arg uuid "$uuid" --arg pass "$password" --arg sni "$KNS_SNI" --argjson insecure "$KNS_CLIENT_INSECURE" --argjson alpn "$KNS_ALPN_EFFECTIVE" '{credentials:{uuid:$uuid,password:$pass},tls:{enabled:true,server_name:$sni,alpn:$alpn,allow_insecure:$insecure}}') || return 1
        ;;
      anytls|trojan|vmess)
        if [ "$KNS_PROTOCOL" = vmess ]; then
            uuid=$(kns_previous_value vmess '.client.credential.value') || uuid=$(/usr/local/lib/onebox/sing-box generate uuid 2>/dev/null) || return 1
        else
            password=$(kns_previous_value "$KNS_PROTOCOL" '.client.credential.value') || password=$(/usr/local/lib/onebox/sing-box generate rand --hex 16 2>/dev/null) || return 1
        fi
        case "$KNS_PROTOCOL" in
          anytls) KNS_INBOUND=$(jq -cn --arg tag "$tag" --arg addr "$KNS_LISTEN_ADDR" --arg pass "$password" --arg cert "$KNS_CERT" --arg key "$KNS_KEY" --argjson p "$port" --argjson alpn "$KNS_ALPN_EFFECTIVE" '{type:"anytls",tag:$tag,listen:$addr,listen_port:$p,users:[{password:$pass}],tls:{enabled:true,alpn:$alpn,certificate_path:$cert,key_path:$key}}') || return 1 ;;
          trojan) KNS_INBOUND=$(jq -cn --arg tag "$tag" --arg addr "$KNS_LISTEN_ADDR" --arg pass "$password" --arg cert "$KNS_CERT" --arg key "$KNS_KEY" --argjson p "$port" --argjson alpn "$KNS_ALPN_EFFECTIVE" '{type:"trojan",tag:$tag,listen:$addr,listen_port:$p,users:[{name:"kns",password:$pass}],tls:{enabled:true,alpn:$alpn,certificate_path:$cert,key_path:$key}}') || return 1 ;;
          vmess) KNS_INBOUND=$(jq -cn --arg tag "$tag" --arg addr "$KNS_LISTEN_ADDR" --arg uuid "$uuid" --arg cert "$KNS_CERT" --arg key "$KNS_KEY" --argjson p "$port" --arg alter "$KNS_ALTER_ID" --arg vmesssec "$KNS_VMESS_SECURITY" --argjson alpn "$KNS_ALPN_EFFECTIVE" '{type:"vmess",tag:$tag,listen:$addr,listen_port:$p,users:[{name:"kns",uuid:$uuid,alter_id:($alter|tonumber),security:$vmesssec}],tls:{enabled:true,alpn:$alpn,certificate_path:$cert,key_path:$key}}') || return 1 ;;
        esac
        if [ "$KNS_PROTOCOL" = vmess ]; then
            KNS_CLIENT=$(jq -cn --arg uuid "$uuid" --arg sni "$KNS_SNI" --arg alter "$KNS_ALTER_ID" --arg vmesssec "$KNS_VMESS_SECURITY" --argjson insecure "$KNS_CLIENT_INSECURE" --argjson alpn "$KNS_ALPN_EFFECTIVE" '{credentials:{uuid:$uuid,alter_id:($alter|tonumber),security:$vmesssec},tls:{enabled:true,server_name:$sni,alpn:$alpn,allow_insecure:$insecure}}') || return 1
        elif [ "$KNS_PROTOCOL" = trojan ]; then
            KNS_CLIENT=$(jq -cn --arg pass "$password" --arg sni "$KNS_SNI" --argjson insecure "$KNS_CLIENT_INSECURE" --argjson alpn "$KNS_ALPN_EFFECTIVE" '{credentials:{password:$pass},tls:{enabled:true,server_name:$sni,alpn:$alpn,allow_insecure:$insecure}}') || return 1
        else
            KNS_CLIENT=$(jq -cn --arg pass "$password" --arg sni "$KNS_SNI" --argjson insecure "$KNS_CLIENT_INSECURE" --argjson alpn "$KNS_ALPN_EFFECTIVE" '{credentials:{password:$pass},tls:{enabled:true,server_name:$sni,alpn:$alpn,allow_insecure:$insecure}}') || return 1
        fi
        ;;
      shadowsocks)
        if [ "$(jq -r '.client.credential.method // empty' "$KNS_INSTANCE_FILE" 2>/dev/null)" = "$KNS_METHOD" ]; then
            password=$(kns_previous_value shadowsocks '.client.credential.value' || :)
        else password=""; fi
        [ -n "$password" ] || password=$(get_ss_password "$KNS_METHOD") || return 1
        get_ss_pass_valid "$KNS_METHOD" "$password" >/dev/null 2>&1 || return 1
        KNS_INBOUND=$(jq -cn --arg tag "$tag" --arg addr "$KNS_LISTEN_ADDR" --arg method "$KNS_METHOD" --arg pass "$password" --argjson p "$port" '{type:"shadowsocks",tag:$tag,listen:$addr,listen_port:$p,method:$method,password:$pass}') || return 1
        KNS_CLIENT=$(jq -cn --arg method "$KNS_METHOD" --arg pass "$password" '{credentials:{method:$method,password:$pass}}') || return 1
        ;;
    esac
    local output_protocol="$KNS_PROTOCOL"
    KNS_CLIENT_PROTOCOL="$output_protocol"
    KNS_CLIENT=$(jq -cn --argjson source "$KNS_CLIENT" --arg id "$KNS_INSTANCE_ID" --arg protocol "$output_protocol" \
        --arg transport "$KNS_NETWORK" --argjson port "$KNS_LISTEN_PORT" '
        {id:$id,protocol:$protocol,
         listen:{port:$port,transport:$transport},
         tls:(if $source.tls.enabled then {security:($source.tls.security // "tls"),sni:$source.tls.server_name,publicKey:$source.tls.public_key,shortId:$source.tls.short_id,allowInsecure:$source.tls.allow_insecure,alpn:$source.tls.alpn} else null end),
         credential:(if ($source.credentials.uuid? != null and $source.credentials.password? != null) then {type:"uuid_password",uuid:$source.credentials.uuid,password:$source.credentials.password}
                     elif ($source.credentials.uuid? != null) then {type:"uuid",value:$source.credentials.uuid,flow:$source.credentials.flow,alterId:$source.credentials.alter_id,security:$source.credentials.security}
                     elif ($source.credentials.password? != null and $source.credentials.method? != null) then {type:"shadowsocks",method:$source.credentials.method,value:$source.credentials.password}
                     elif ($source.credentials.password? != null) then {type:"password",value:$source.credentials.password}
                     else null end),
         resources:[{type:"configFragment",id:$id,owned:true,shared:false}]}
        | .credential |= (with_entries(select(.value != null)))
        | if .tls == null then del(.tls) else .tls |= (with_entries(select(.value != null))) end'
    ) || return 1
    return 0
}

kns_callback() {
    local payload conf response http_code engine
    engine=$(kns_runtime_engine "$KNS_CLIENT_PROTOCOL") || return 1
    payload=$(mktemp "$KNS_REQUEST_DIR/.callback.XXXXXX") || return 1; SB_OWNED_TEMP_FILES+=("$payload"); chmod 600 "$payload" || return 1
    conf=$(mktemp "$KNS_REQUEST_DIR/.curl.XXXXXX") || return 1; SB_OWNED_TEMP_FILES+=("$conf"); chmod 600 "$conf" || return 1
    response=$(mktemp "$KNS_REQUEST_DIR/.ack.XXXXXX") || return 1; SB_OWNED_TEMP_FILES+=("$response"); chmod 600 "$response" || return 1
    jq -cn --arg job "$KNS_JOB_ID" --arg machine "$KNS_MACHINE_UUID" --arg runtime "$KNS_RUNTIME_ID" --arg command "$KNS_COMMAND" \
        --arg engine "$engine" --arg version "$KNS_ADAPTER_VERSION" --argjson node "${KNS_CLIENT:-null}" --argjson operation "${KNS_OPERATION_RESULT:-null}" \
        '{schema:1,jobId:$job,machineUuid:$machine,status:"succeeded",runtime:{id:$runtime,engine:$engine},instances:(if ($command == "uninstall" or $command == "update-script" or $command == "update-kernel") then [] else [$node] end),operationResult:$operation,artifactVersion:$version}' > "$payload" || return 1
    printf 'header = "Authorization: Bearer %s"\nheader = "Content-Type: application/json"\n' "$KNS_CALLBACK_TOKEN" > "$conf" || return 1
    http_code=$(curl --config "$conf" --proto '=https' --max-redirs 0 --fail --silent --show-error --connect-timeout 5 --max-time 15 \
        --request POST --data-binary "@$payload" --output "$response" --write-out '%{http_code}' "$KNS_CALLBACK_URL" 2>/dev/null) || return 1
    [[ "$http_code" =~ ^2[0-9][0-9]$ ]] || return 1
    return 0
}

kns_require_no_hopping() {
    local tag
    hopping_load || { kns_emit_error invalid_state '无法读取端口跳跃记录。'; return 1; }
    for tag in "$@"; do
        if jq -e --arg tag "$tag" 'has($tag)' <<< "$HOPPING_STATE" >/dev/null; then
            kns_emit_error unsupported_port_hopping '此节点启用了端口跳跃，当前仅支持由 OneBox 管理；请先在 OneBox 关闭跳跃再导入或接管。'
            return 1
        fi
    done
}

kns_claim_legacy_from_manifest() {
    local tag legacy inbound matches_request port transport
    tag=$(jq -er '.tag | strings' "$KNS_INSTANCE_FILE") || { kns_emit_error invalid_state '接管实例登记文件无效。'; return 1; }
    kns_require_no_hopping "$tag" "$KNS_LEGACY_TAG" || return 1
    legacy=$(jq -er '.client.legacyTag | strings' "$KNS_INSTANCE_FILE") || { kns_emit_error invalid_state '接管实例缺少原始节点标识。'; return 1; }
    [ "$tag" = "kns-${KNS_INSTANCE_ID}" ] && [ "$legacy" = "$KNS_LEGACY_TAG" ] && [ "$(jq -r '.machineUuid' "$KNS_INSTANCE_FILE")" = "$KNS_MACHINE_UUID" ] || { kns_emit_error instance_conflict '该 KNS 实例与接管请求不匹配。'; return 1; }
    matches_request=$(jq -e --arg id "$KNS_INSTANCE_ID" --arg protocol "$KNS_PROTOCOL" --argjson port "$KNS_LISTEN_PORT" --arg address "$KNS_LISTEN_ADDR" --arg transport "$KNS_NETWORK" --arg security "$KNS_SECURITY" --arg sni "$KNS_SNI" --arg method "$KNS_METHOD" '
      .id == $id and .protocol == $protocol and .listen.port == $port and .listen.host == $address and .listen.transport == $transport and
      (if $protocol == "vless" then .client.tls.security == $security and .client.tls.sni == $sni
       elif $protocol == "shadowsocks" then .client.credential.method == $method
       else .client.tls.sni == $sni end)
    ' "$KNS_INSTANCE_FILE" 2>/dev/null) || { kns_emit_error instance_conflict '重复接管请求与已登记节点参数不匹配。'; return 1; }
    inbound=$(jq -c '.inbound' "$KNS_INSTANCE_FILE") || return 1
    jq -e --arg tag "$tag" --argjson expected "$inbound" '.inbounds[]? | select(.tag == $tag) | . == $expected' "$CONFIG_FILE" >/dev/null 2>&1 || { kns_emit_error instance_conflict '接管实例清单与当前 OneBox 配置不匹配。'; return 1; }
    KNS_CLIENT=$(jq -c '.client' "$KNS_INSTANCE_FILE") || return 1
    KNS_CLIENT_PROTOCOL=$(jq -r '.protocol' "$KNS_INSTANCE_FILE") || return 1
    kns_callback || { kns_emit_error callback_failed '接管结果回调失败；现有 KNS 配置未修改。'; return 1; }
    port=$(jq -r '.listen.port' "$KNS_INSTANCE_FILE") || return 1
    transport=$(jq -r '.listen.transport' "$KNS_INSTANCE_FILE") || return 1
    kns_open_instance_firewall "$port" "$transport" || printf '[警告] 已接管实例，但无法确认监听端口 %s/%s 的防火墙规则。\n' "$port" "$transport" >&2
    kns_emit_result claim "$KNS_INSTANCE_ID" false true installed L0
}

kns_claim_legacy_config() {
    local matches old_count actual_address actual_port actual_transport listen_json inbound_json request_hash manifest tmp file
    local legacy_tag="$KNS_LEGACY_TAG" tag="kns-${KNS_INSTANCE_ID}"
    [ "$legacy_tag" != "$tag" ] || { kns_emit_error instance_conflict '旧节点 tag 与新的 KNS tag 冲突。'; return 1; }
    [ ! -e "$KNS_INSTANCE_FILE" ] && [ ! -L "$KNS_INSTANCE_FILE" ] || { kns_emit_error instance_conflict 'KNS 实例清单已存在，不能再次接管。'; return 1; }
    matches=$(jq -c --arg tag "$legacy_tag" '[.inbounds[]? | select(.tag == $tag)]' "$CONFIG_FILE") || return 1
    [ "$(jq 'length' <<< "$matches")" = 1 ] || { kns_emit_error legacy_node_not_found '指定旧节点不存在或 tag 重复，未修改配置。'; return 1; }
    old_count=$(jq -r --arg tag "$tag" '[.inbounds[]? | select(.tag == $tag)] | length' "$CONFIG_FILE") || return 1
    [ "$old_count" = 0 ] || { kns_emit_error instance_conflict '目标 KNS tag 已存在，未修改配置。'; return 1; }
    inbound_json=$(jq -c --arg old "$legacy_tag" --arg tag "$tag" '.inbounds[]? | select(.tag == $old) | .tag = $tag' "$CONFIG_FILE") || return 1
    KNS_CLIENT=$(jq -c --arg id "$KNS_INSTANCE_ID" --arg old "$legacy_tag" --arg tag "$tag" '.id=$id | .tag=$tag | .legacyTag=$old | .resources=[{type:"oneboxInbound",id:$tag,owned:true,shared:false}]' <<< "$KNS_CLIENT") || return 1
    KNS_CLIENT_PROTOCOL=$(jq -r '.protocol' <<< "$KNS_CLIENT") || return 1
    actual_address=$(jq -r '.listen // "::"' <<< "$inbound_json") || return 1
    actual_port=$(jq -r '.listen_port' <<< "$inbound_json") || return 1
    actual_transport="$KNS_NETWORK"
    listen_json=$(jq -cn --arg host "$actual_address" --arg transport "$actual_transport" --argjson port "$actual_port" '{host:$host,port:$port,transport:$transport}') || return 1
    request_hash=$(jq -cS '{machineUuid,runtime,instance}' "$KNS_REQUEST_FILE" | sha256sum | awk '{print $1}') || { kns_emit_error invalid_request '无法计算接管请求摘要。'; return 1; }
    backup_config || { kns_emit_error transaction_failed '无法创建接管事务备份；OneBox 配置未修改。'; return 1; }
    apply_jq_config '.inbounds = ([.inbounds[]? | select(.tag != $old and .tag != $tag)] + [$inbound])' --arg old "$legacy_tag" --arg tag "$tag" --argjson inbound "$inbound_json" || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error config_invalid '迁移旧节点配置失败，已尝试回滚。'; return 1; }
    if ! check_kernel_config "$CONFIG_FILE" >/dev/null 2>&1 || ! restart_service >/dev/null 2>&1; then
        restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1
        kns_emit_error service_reload_failed '接管后配置校验或共享服务重载失败，已尝试回滚。'; return 1
    fi
    mkdir -p "$KNS_INSTANCES_DIR" "$KNS_CERTS_DIR" && chmod 700 "$KNS_STATE_DIR" "$KNS_INSTANCES_DIR" "$KNS_CERTS_DIR" || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error state_write_failed '无法创建接管实例目录。'; return 1; }
    manifest=$(jq -cn --arg id "$KNS_INSTANCE_ID" --arg machine "$KNS_MACHINE_UUID" --arg runtime "$KNS_RUNTIME_ID" --arg protocol "$KNS_CLIENT_PROTOCOL" --arg tag "$tag" --arg hash "$request_hash" --arg key "$KNS_IDEMPOTENCY_KEY" --arg timestamp "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" --argjson listen "$listen_json" --argjson inbound "$inbound_json" --argjson client "$KNS_CLIENT" '{schema:1,id:$id,machineUuid:$machine,runtimeId:$runtime,protocol:$protocol,tag:$tag,requestHash:$hash,idempotencyKey:$key,lastAction:"claim",listen:$listen,inbound:$inbound,client:$client,enabled:true,updatedAt:$timestamp}') || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error state_write_failed '无法生成接管实例清单。'; return 1; }
    tmp=$(mktemp "$KNS_INSTANCES_DIR/.${KNS_INSTANCE_ID}.XXXXXX") || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error state_write_failed '无法写入接管实例清单。'; return 1; }
    if ! printf '%s\n' "$manifest" > "$tmp" || ! chmod 600 "$tmp" || ! mv -f "$tmp" "$KNS_INSTANCE_FILE"; then rm -f "$tmp"; restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error state_write_failed '无法原子提交接管实例清单。'; return 1; fi
    if ! kns_callback; then restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error callback_failed '接管结果回调失败；配置与实例清单已尝试回滚。'; return 1; fi
    kns_commit_after_callback
    kns_open_instance_firewall "$actual_port" "$actual_transport" || printf '[警告] 接管已完成，但无法确认监听端口 %s/%s 的防火墙规则。\n' "$actual_port" "$actual_transport" >&2
    kns_emit_result claim "$KNS_INSTANCE_ID" true true installed L0
}

kns_claim_tsubasa_from_manifest() {
    local file="$KNS_INSTANCE_FILE" tag legacy state port end_port
    [ -f "$file" ] && [ ! -L "$file" ] || { kns_emit_error invalid_state 'Tsubasa 接管实例清单不存在。'; return 1; }
    tag=$(jq -er '.tag | strings' "$file") || { kns_emit_error invalid_state 'Tsubasa 接管实例清单无效。'; return 1; }
    legacy=$(jq -er '.client.legacyTag | strings' "$file") || { kns_emit_error invalid_state 'Tsubasa 接管实例缺少原始节点标识。'; return 1; }
    [ "$tag" = "kns-${KNS_INSTANCE_ID}" ] && [ "$legacy" = "$KNS_LEGACY_TAG" ] && [ "$(jq -r '.machineUuid' "$file")" = "$KNS_MACHINE_UUID" ] || {
        kns_emit_error instance_conflict '该 Tsubasa KNS 实例与接管请求不匹配。'; return 1
    }
    tsubasa_load_state || { kns_emit_error invalid_state '无法读取 Tsubasa 状态。'; return 1; }
    [ "$(tsubasa_state_tag 2>/dev/null || :)" = "$tag" ] || { kns_emit_error instance_conflict 'Tsubasa 状态中的 tag 与实例清单不一致。'; return 1; }
    state=$(jq -cn --argjson full "$TSUBASA_STATE" '.node as $n | {schema:1,node:{tag:$n.tag,port:$n.port,end_port:$n.end_port,transport:$n.transport,look:$n.look,sni:($n.sni // null),tun_addr:$n.tun_addr,version:$n.version}}') || return 1
    port=$(jq -r '.node.port' <<< "$state") || return 1
    end_port=$(jq -r '.node.end_port' <<< "$state") || return 1
    [ "$port" = "$KNS_LISTEN_PORT" ] && [ "$end_port" = "$KNS_TSUBASA_END_PORT" ] && [ "$(jq -r '.node.transport' <<< "$state")" = "$KNS_TSUBASA_TRANSPORT" ] && [ "$(jq -r '.node.look' <<< "$state")" = "$KNS_TSUBASA_LOOK" ] && [ "$(jq -r '.node.sni // ""' <<< "$state")" = "$KNS_SNI" ] || {
        kns_emit_error instance_conflict '重复接管请求与已登记 Tsubasa 参数不匹配。'; return 1
    }
    KNS_CLIENT=$(jq -c '.client' "$file") || return 1
    KNS_CLIENT_PROTOCOL=tsubasa
    kns_callback || { kns_emit_error callback_failed 'Tsubasa 接管结果回调失败；现有配置未修改。'; return 1; }
    kns_open_tsubasa_firewall "$port" "$end_port" || printf '[警告] 已接管 Tsubasa，但无法确认 UDP %s-%s 的防火墙规则。\n' "$port" "$end_port" >&2
    kns_emit_result claim "$KNS_INSTANCE_ID" false true installed L0
}

kns_import_tsubasa_legacy() {
    local state old_tag tag port end_port transport look sni tun_addr version security request_hash manifest tmp
    tag="kns-${KNS_INSTANCE_ID}"
    if [ "$KNS_COMMAND" = claim ] && [ -f "$KNS_INSTANCE_FILE" ] && [ ! -L "$KNS_INSTANCE_FILE" ]; then
        kns_claim_tsubasa_from_manifest; return $?
    fi
    tsubasa_load_state || { kns_emit_error invalid_state '无法读取 Tsubasa 状态。'; return 1; }
    tsubasa_state_present || { kns_emit_error legacy_node_not_found '指定的旧 Tsubasa 节点不存在。'; return 1; }
    old_tag=$(tsubasa_state_tag 2>/dev/null || :) || return 1
    [ "$old_tag" = "$KNS_LEGACY_TAG" ] || { kns_emit_error legacy_node_not_found '指定 tag 不存在对应的 Tsubasa 节点。'; return 1; }
    [ "$old_tag" != "$tag" ] || { kns_emit_error instance_conflict '旧 Tsubasa tag 与新的 KNS tag 冲突。'; return 1; }
    [ ! -e "$KNS_INSTANCE_FILE" ] && [ ! -L "$KNS_INSTANCE_FILE" ] || { kns_emit_error instance_conflict 'KNS 实例清单已存在，不能再次接管。'; return 1; }
    [ -s "$TSUBASA_CONFIG_FILE" ] && [ ! -L "$TSUBASA_CONFIG_FILE" ] || { kns_emit_error legacy_node_not_found '旧 Tsubasa 配置不存在。'; return 1; }
    load_secrets || { kns_emit_error secrets_unreadable '无法读取 Tsubasa 本地密钥。'; return 1; }
    [ -n "${TSUBASA_PASSWORD:-}" ] || { kns_emit_error invalid_legacy_node '旧 Tsubasa 密码缺失。'; return 1; }
    state=$(jq -c '.node as $n | {schema:1,node:{tag:$n.tag,port:$n.port,end_port:$n.end_port,transport:$n.transport,look:$n.look,sni:($n.sni // null),tun_addr:$n.tun_addr,version:$n.version}}' <<< "$TSUBASA_STATE") || return 1
    port=$(jq -r '.node.port' <<< "$state") || return 1
    end_port=$(jq -r '.node.end_port' <<< "$state") || return 1
    transport=$(jq -r '.node.transport' <<< "$state") || return 1
    look=$(jq -r '.node.look' <<< "$state") || return 1
    sni=$(jq -r '.node.sni // ""' <<< "$state") || return 1
    tun_addr=$(jq -r '.node.tun_addr' <<< "$state") || return 1
    version=$(jq -r '.node.version' <<< "$state") || return 1
    security=$(if [ "$look" = quic ]; then printf quic; else printf none; fi)
    [ "$KNS_PROTOCOL" = tsubasa ] && [ "$KNS_LISTEN_PORT" = "$port" ] && [ "$KNS_TSUBASA_END_PORT" = "$end_port" ] && [ "$KNS_TSUBASA_TRANSPORT" = "$transport" ] && [ "$KNS_TSUBASA_LOOK" = "$look" ] && [ "$KNS_TUN_ADDR" = "$tun_addr" ] && [ "$KNS_TSUBASA_VERSION" = "$version" ] && [ "$KNS_SNI" = "$sni" ] && { [ -z "$KNS_SECURITY" ] || [ "$KNS_SECURITY" = "$security" ]; } || {
        kns_emit_error legacy_node_changed 'Tsubasa 节点配置与最近一次发现结果不一致，请重新扫描。'; return 1
    }
    backup_config || { kns_emit_error transaction_failed '无法创建 Tsubasa 接管事务备份。'; return 1; }
    CONFIG_TX_TSUBASA_CHANGED=1
    state=$(jq --arg tag "$tag" '.node.tag=$tag' <<< "$state") || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; return 1; }
    tsubasa_render_config "$TSUBASA_CONFIG_FILE" "$state" "$TSUBASA_PASSWORD" || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error node_generation_failed '无法生成 Tsubasa 配置。'; return 1; }
    tsubasa_validate_config "$TSUBASA_CONFIG_FILE" 127.0.0.1 || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error config_invalid 'Tsubasa 配置校验失败。'; return 1; }
    tsubasa_write_state "$state" && tsubasa_restart_service || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error service_reload_failed 'Tsubasa 接管后启动失败，已尝试回滚。'; return 1; }
    KNS_CLIENT=$(kns_tsubasa_client_json "$KNS_INSTANCE_ID" "$state" "$TSUBASA_PASSWORD" "$tag" "$old_tag") || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; return 1; }
    KNS_CLIENT_PROTOCOL=tsubasa
    request_hash=$(jq -cS '{machineUuid,runtime,instance}' "$KNS_REQUEST_FILE" | sha256sum | awk '{print $1}') || return 1
    mkdir -p "$KNS_INSTANCES_DIR" && chmod 700 "$KNS_STATE_DIR" "$KNS_INSTANCES_DIR" || return 1
    manifest=$(jq -cn --arg id "$KNS_INSTANCE_ID" --arg machine "$KNS_MACHINE_UUID" --arg runtime "$KNS_RUNTIME_ID" \
        --arg tag "$tag" --arg legacy "$old_tag" --arg hash "$request_hash" --arg key "$KNS_IDEMPOTENCY_KEY" \
        --arg timestamp "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" --argjson listen "$(kns_tsubasa_listen_json "$port" "$end_port")" \
        --argjson state "$state" --argjson client "$KNS_CLIENT" '
        {schema:1,id:$id,machineUuid:$machine,runtimeId:$runtime,protocol:"tsubasa",tag:$tag,
         requestHash:$hash,idempotencyKey:$key,lastAction:"claim",listen:$listen,tsubasa:$state,client:$client,enabled:true,updatedAt:$timestamp}') || return 1
    tmp=$(mktemp "$KNS_INSTANCES_DIR/.${KNS_INSTANCE_ID}.XXXXXX") || return 1
    if ! printf '%s\n' "$manifest" > "$tmp" || ! chmod 600 "$tmp" || ! mv -f "$tmp" "$KNS_INSTANCE_FILE"; then rm -f "$tmp"; restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error state_write_failed '无法提交 Tsubasa 接管实例清单。'; return 1; fi
    if ! kns_callback; then restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error callback_failed 'Tsubasa 接管回调失败，已尝试回滚。'; return 1; fi
    kns_commit_after_callback
    kns_open_tsubasa_firewall "$port" "$end_port" || printf '[警告] Tsubasa 已接管，但无法确认 UDP %s-%s 的防火墙规则。\n' "$port" "$end_port" >&2
    kns_emit_result claim "$KNS_INSTANCE_ID" true true installed L0
}

kns_import_legacy() {
    local matches inbound type port transport security sni cert_path method uuid password flow short_id public_key allow_insecure=false
    local pub_var user_count
    if [ "$KNS_PROTOCOL" = tsubasa ]; then kns_import_tsubasa_legacy; return $?; fi
    [ -n "$KNS_LEGACY_TAG" ] || { kns_emit_error invalid_request '旧节点操作必须指定 tag。'; return 1; }
    kns_require_no_hopping "$KNS_LEGACY_TAG" "kns-${KNS_INSTANCE_ID}" || return 1
    if [ "$KNS_COMMAND" = claim ] && [ -f "$KNS_INSTANCE_FILE" ] && [ ! -L "$KNS_INSTANCE_FILE" ]; then
        kns_claim_legacy_from_manifest; return $?
    fi
    if [ "$KNS_COMMAND" = claim ]; then require_config || { kns_emit_error onebox_not_installed 'OneBox 配置不存在。'; return 1; }
    else require_config readonly || { kns_emit_error onebox_not_installed 'OneBox 配置不存在或不可读。'; return 1; }; fi
    load_secrets || { kns_emit_error secrets_unreadable '无法读取 OneBox 本地密钥文件。'; return 1; }
    matches=$(jq -c --arg tag "$KNS_LEGACY_TAG" '[.inbounds[]? | select(.tag == $tag)]' "$CONFIG_FILE") || return 1
    [ "$(jq 'length' <<< "$matches")" = 1 ] || { kns_emit_error legacy_node_not_found '指定 tag 不存在或重复，未导入。'; return 1; }
    inbound=$(jq -c '.[0]' <<< "$matches") || return 1
    type=$(jq -r '.type // ""' <<< "$inbound")
    port=$(jq -r '.listen_port // 0' <<< "$inbound")
    cert_path=$(jq -r '.tls.certificate_path // ""' <<< "$inbound")
    user_count=$(jq -r '(.users // []) | length' <<< "$inbound")
    transport=tcp; security=; sni=$(jq -r '[.tls.server_name, .tls.reality.handshake.server] | map(select(type == "string" and length > 0)) | .[0] // empty' <<< "$inbound")
    case "$type" in
      vless)
        [ "$(jq -r '.tls.reality.enabled // false' <<< "$inbound")" = true ] && [ "$(jq -r '.transport.type // "tcp"' <<< "$inbound")" != ws ] || { kns_emit_error unsupported_legacy_node '仅支持导入 VLESS Reality，不支持 WS/Argo。'; return 1; }
        transport=tcp; security=reality ;;
      hysteria2) transport=udp ;;
      tuic) transport=udp ;;
      anytls) transport=tcp ;;
      shadowsocks) transport=tcp+udp ;;
      *) kns_emit_error unsupported_legacy_node '该历史节点协议不受 KNS 导入支持。'; return 1 ;;
    esac
    [[ "$port" =~ ^[0-9]+$ ]] && [ "$port" -ge 1 ] && [ "$port" -le 65535 ] || { kns_emit_error invalid_legacy_node '历史节点监听端口无效。'; return 1; }
    if [ "$type" != shadowsocks ] && [ "$type" != vless ] && [ -z "$sni" ]; then
        case "$cert_path" in
          */real.cer)
            sni=${REAL_DOMAIN:-}
            if [ -z "$sni" ] && [ -s "$cert_path" ]; then
                onebox_certificate_domain "$cert_path" && sni="$KNS_CERT_COMMON_NAME"
            fi ;;
          */self.cer)
            sni=${SELF_DOMAIN:-}
            if [ -z "$sni" ] && [ -s "$cert_path" ] &&
               certificate_common_name "$cert_path"; then
                sni="$CERT_COMMON_NAME"
            fi
            [ -n "$sni" ] || sni="$DEFAULT_SELF_SNI"
            allow_insecure=true ;;
        esac
    fi
    case "$cert_path" in */self.cer) allow_insecure=true ;; esac
    [ "$type" = shadowsocks ] || { valid_host "$sni" || { kns_emit_error invalid_legacy_node '历史节点缺少有效 TLS SNI。'; return 1; }; }
    [ "$KNS_PROTOCOL" = "$type" ] && [ "$KNS_LISTEN_PORT" = "$port" ] && [ "$KNS_NETWORK" = "$transport" ] && [ "$KNS_SECURITY" = "$security" ] && [ "$KNS_SNI" = "$sni" ] || { kns_emit_error legacy_node_changed '节点配置与最近一次发现结果不一致，请重新扫描。'; return 1; }
    if [ "$type" != shadowsocks ] && [ "$user_count" != 1 ]; then kns_emit_error unsupported_legacy_node '只支持导入包含一个用户的历史节点。'; return 1; fi
    method=$(jq -r '.method // empty' <<< "$inbound")
    uuid=$(jq -r '.users[0].uuid // empty' <<< "$inbound")
    password=$(jq -r 'if .type == "shadowsocks" then (.password // "") else (.users[0].password // "") end' <<< "$inbound")
    flow=$(jq -r '.users[0].flow // ""' <<< "$inbound")
    short_id=$(jq -r '.tls.reality.short_id[0] // ""' <<< "$inbound")
    local alpn_json
    alpn_json=$(jq -c '.tls.alpn // []' <<< "$inbound") || return 1
    case "$type" in
      vless)
        [[ "$uuid" =~ ^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$ ]] || { kns_emit_error invalid_legacy_node '历史 VLESS UUID 无效。'; return 1; }
        [ -n "$short_id" ] || { kns_emit_error invalid_legacy_node '历史 Reality Short ID 缺失。'; return 1; }
        pub_var="REALITY_PUB_${port}"; public_key=${!pub_var:-}
        [ -n "$public_key" ] || { kns_emit_error invalid_legacy_node '历史 Reality 公钥未保存在 OneBox secrets 文件。'; return 1; }
        KNS_CLIENT=$(jq -cn --arg id "$KNS_INSTANCE_ID" --arg tag "$KNS_LEGACY_TAG" --arg uuid "$uuid" --arg flow "${flow:-xtls-rprx-vision}" --arg sni "$sni" --arg pub "$public_key" --arg sid "$short_id" --argjson port "$port" --argjson alpn "$alpn_json" --arg transport "$transport" '{id:$id,legacyTag:$tag,protocol:"vless",listen:{port:$port,transport:$transport},tls:{security:"reality",sni:$sni,publicKey:$pub,shortId:$sid,alpn:$alpn},credential:{type:"uuid",value:$uuid,flow:$flow},resources:[{type:"legacyConfigFragment",id:$tag,owned:false,shared:true}]}') || return 1 ;;
      tuic)
        [[ "$uuid" =~ ^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$ ]] && [ -n "$password" ] || { kns_emit_error invalid_legacy_node '历史 TUIC 凭据缺失或无效。'; return 1; }
        KNS_CLIENT=$(jq -cn --arg id "$KNS_INSTANCE_ID" --arg tag "$KNS_LEGACY_TAG" --arg uuid "$uuid" --arg password "$password" --arg sni "$sni" --argjson port "$port" --argjson alpn "$alpn_json" --argjson insecure "$allow_insecure" --arg transport "$transport" '{id:$id,legacyTag:$tag,protocol:"tuic",listen:{port:$port,transport:$transport},tls:{security:"tls",sni:$sni,alpn:$alpn,allowInsecure:$insecure},credential:{type:"uuid_password",uuid:$uuid,password:$password},resources:[{type:"legacyConfigFragment",id:$tag,owned:false,shared:true}]}') || return 1 ;;
      shadowsocks)
        case "$method" in aes-128-gcm|aes-256-gcm|chacha20-ietf-poly1305|2022-blake3-aes-128-gcm|2022-blake3-aes-256-gcm|2022-blake3-chacha20-poly1305) ;; *) kns_emit_error invalid_legacy_node '历史 Shadowsocks 加密方法不受支持。'; return 1 ;; esac
        [ -n "$password" ] || { kns_emit_error invalid_legacy_node '历史 Shadowsocks 密码缺失。'; return 1; }
        KNS_CLIENT=$(jq -cn --arg id "$KNS_INSTANCE_ID" --arg tag "$KNS_LEGACY_TAG" --arg method "$method" --arg password "$password" --argjson port "$port" --arg transport "$transport" '{id:$id,legacyTag:$tag,protocol:"shadowsocks",listen:{port:$port,transport:$transport},credential:{type:"shadowsocks",method:$method,value:$password},resources:[{type:"legacyConfigFragment",id:$tag,owned:false,shared:true}]}') || return 1 ;;
      hysteria2|anytls)
        [ -n "$password" ] || { kns_emit_error invalid_legacy_node '历史节点密码缺失。'; return 1; }
        KNS_CLIENT=$(jq -cn --arg id "$KNS_INSTANCE_ID" --arg tag "$KNS_LEGACY_TAG" --arg protocol "$type" --arg password "$password" --arg sni "$sni" --argjson port "$port" --argjson alpn "$alpn_json" --argjson insecure "$allow_insecure" --arg transport "$transport" '{id:$id,legacyTag:$tag,protocol:$protocol,listen:{port:$port,transport:$transport},tls:{security:"tls",sni:$sni,alpn:$alpn,allowInsecure:$insecure},credential:{type:"password",value:$password},resources:[{type:"legacyConfigFragment",id:$tag,owned:false,shared:true}]}') || return 1 ;;
    esac
    if [ "$KNS_COMMAND" = claim ]; then
        kns_claim_legacy_config; return $?
    fi
    kns_callback || { kns_emit_error callback_failed '历史节点导入回调失败；OneBox 配置未修改。'; return 1; }
    printf 'KNS_IMPORT={"schema":1,"legacyTag":%s,"imported":true,"configChanged":false}\n' "$(jq -Rn --arg tag "$KNS_LEGACY_TAG" '$tag')"
}

kns_open_instance_firewall() {
    local port="$1" network="$2" proto
    case "$network" in
      tcp|udp) open_fw_port "$port" "$network" ;;
      tcp+udp) open_fw_port "$port" both ;;
      *) return 1 ;;
    esac
}

kns_open_tsubasa_firewall() {
    local start="$1" end="$2" p failed=0
    for ((p=start; p<=end; p++)); do
        open_fw_port "$p" udp || failed=1
    done
    return "$failed"
}

kns_close_tsubasa_firewall() {
    local start="$1" end="$2" p failed=0
    for ((p=start; p<=end; p++)); do
        if kns_config_transport_references "$p" udp >/dev/null 2>&1; then
            if close_fw_port "$p" udp && remove_fw_record "$p" udp; then :; else failed=1; fi
        fi
    done
    return "$failed"
}

kns_close_instance_firewall() {
    local port="$1" network="$2" proto failed=0
    case "$network" in tcp|udp) set -- "$network" ;; tcp+udp) set -- tcp udp ;; *) return 1 ;; esac
    for proto in "$@"; do
        if close_fw_port "$port" "$proto" && remove_fw_record "$port" "$proto"; then :; else failed=1; fi
    done
    return "$failed"
}

kns_enable_conflicts() {
    local tag="$1" port="$2" address="$3" network="$4" conflict=false
    if [ "$network" != tcp ] && hopping_port_reserved "$port"; then return 0; fi
    case "$network" in
      tcp) conflict=$(jq -r --arg tag "$tag" --arg addr "$address" --argjson port "$port" '[.inbounds[]? | select(.tag != $tag and .listen_port == $port and (.type != "hysteria2" and .type != "tuic") and (((.listen // "") as $a | $a == "" or $a == "::" or $a == "0.0.0.0" or $addr == "::" or $addr == "0.0.0.0" or $a == $addr)))] | length > 0' "$CONFIG_FILE") || return 2 ;;
      udp) conflict=$(jq -r --arg tag "$tag" --arg addr "$address" --argjson port "$port" '[.inbounds[]? | select(.tag != $tag and .listen_port == $port and (.type == "hysteria2" or .type == "tuic" or .type == "shadowsocks") and (((.listen // "") as $a | $a == "" or $a == "::" or $a == "0.0.0.0" or $addr == "::" or $addr == "0.0.0.0" or $a == $addr)))] | length > 0' "$CONFIG_FILE") || return 2 ;;
      tcp+udp) conflict=$(jq -r --arg tag "$tag" --arg addr "$address" --argjson port "$port" '[.inbounds[]? | select(.tag != $tag and .listen_port == $port and (((.listen // "") as $a | $a == "" or $a == "::" or $a == "0.0.0.0" or $addr == "::" or $addr == "0.0.0.0" or $a == $addr)))] | length > 0' "$CONFIG_FILE") || return 2 ;;
      *) return 2 ;;
    esac
    [ "$conflict" = true ]
}

kns_commit_after_callback() {
    local backup="${CONFIG_TX_DIR:-}"
    [ -z "$backup" ] && return 0
    if commit_config; then return 0; fi
    printf '[警告] 回调已确认成功且本机配置已生效，但事务备份清理失败；保留备份供检查：%s\n' "$backup" >&2
    CONFIG_TX_DIR=""
    return 0
}

kns_tsubasa_manifest_json() {
    local id="$1" machine="$2" runtime="$3" tag="$4" state="$5" password="$6" hash="$7" key="$8" action="$9" enabled="${10}" legacy="${11:-}"
    local port end_port listen_json client
    port=$(jq -r '.node.port' <<< "$state") || return 1
    end_port=$(jq -r '.node.end_port' <<< "$state") || return 1
    listen_json=$(kns_tsubasa_listen_json "$port" "$end_port") || return 1
    client=$(kns_tsubasa_client_json "$id" "$state" "$password" "$tag" "$legacy") || return 1
    jq -cn --arg id "$id" --arg machine "$machine" --arg runtime "$runtime" --arg tag "$tag" \
        --arg hash "$hash" --arg key "$key" --arg action "$action" --arg timestamp "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" \
        --argjson listen "$listen_json" --argjson state "$state" --argjson client "$client" --argjson enabled "$enabled" '
      {schema:1,id:$id,machineUuid:$machine,runtimeId:$runtime,protocol:"tsubasa",tag:$tag,
       requestHash:$hash,idempotencyKey:$key,lastAction:$action,listen:$listen,tsubasa:$state,client:$client,
       enabled:$enabled,updatedAt:$timestamp}'
}

kns_tsubasa_apply() {
    KNS_INSTANCE_FILE=$(kns_instance_file "$KNS_INSTANCE_ID")
    local tag="kns-${KNS_INSTANCE_ID}" file="$KNS_INSTANCE_FILE" request_hash old_hash old_tag old_action
    local old_port=0 old_end=0 old_enabled=true existing_manifest=false
    local port="$KNS_LISTEN_PORT" end_port="$KNS_TSUBASA_END_PORT" transport="$KNS_TSUBASA_TRANSPORT"
    local look="$KNS_TSUBASA_LOOK" sni="$KNS_SNI" tun_addr="$KNS_TUN_ADDR" wanted="$KNS_TSUBASA_VERSION"
    local pass="" current_pass="" installed_version state candidate manifest tmp desired_enabled=true
    local current_active=false try p conflict
    tsubasa_load_state || { kns_emit_error invalid_state '无法读取现有 Tsubasa 状态。'; return 1; }
    request_hash=$(jq -cS '{machineUuid,runtime,instance}' "$KNS_REQUEST_FILE" | sha256sum | awk '{print $1}') || { kns_emit_error invalid_request '无法计算请求摘要。'; return 1; }
    if [ -f "$file" ] && [ ! -L "$file" ]; then
        existing_manifest=true
        old_tag=$(jq -er '.tag | strings' "$file") || { kns_emit_error invalid_state 'Tsubasa 实例登记文件无效。'; return 1; }
        [ "$(jq -r '.machineUuid' "$file")" = "$KNS_MACHINE_UUID" ] || { kns_emit_error instance_conflict 'instance id 已绑定到另一台机器。'; return 1; }
        [ "$old_tag" = "$tag" ] || { kns_emit_error instance_conflict '实例 tag 与确定性 KNS tag 不一致。'; return 1; }
        old_hash=$(jq -r '.requestHash // empty' "$file") || return 1
        old_action=$(jq -r '.lastAction // empty' "$file") || return 1
        old_port=$(jq -r '.listen.port // 0' "$file") || return 1
        old_end=$(jq -r '.listen.endPort // .listen.port // 0' "$file") || return 1
        old_enabled=$(jq -r 'if has("enabled") then (.enabled|tostring) else "true" end' "$file") || return 1
        if [ "$(jq -r '.idempotencyKey // empty' "$file")" = "$KNS_IDEMPOTENCY_KEY" ] && { [ "$request_hash" != "$old_hash" ] || [ "$old_action" != "$KNS_COMMAND" ]; }; then
            kns_emit_error idempotency_conflict '相同 idempotencyKey 不能用于不同的 Tsubasa 配置。'; return 1
        fi
        if [ "$KNS_COMMAND" = install ] && [ "$request_hash" != "$old_hash" ]; then
            kns_emit_error instance_conflict 'Tsubasa 实例已存在且配置不同；请使用 reconfigure。'; return 1
        fi
        if [ "$KNS_COMMAND" = reconfigure ]; then desired_enabled="$old_enabled"; fi
        current_pass=$(jq -r '.client.credential.value // empty' "$file" 2>/dev/null || :)
        if [ "$KNS_COMMAND" = install ] && [ "$request_hash" = "$old_hash" ] && [ "$(tsubasa_state_tag 2>/dev/null || :)" = "$tag" ] &&
           [ -s "$TSUBASA_CONFIG_FILE" ] && [ "$(managed_service_state "$TSUBASA_SERVICE" 2>/dev/null || printf unknown)" = active ]; then
            KNS_CLIENT=$(jq -c '.client' "$file") || return 1
            KNS_CLIENT_PROTOCOL=tsubasa
            kns_callback || { kns_emit_error callback_failed 'Tsubasa 幂等结果回调失败。'; return 1; }
            kns_emit_result install "$KNS_INSTANCE_ID" false true installed L0; return 0
        fi
    elif tsubasa_state_present; then
        kns_emit_error instance_conflict '当前主机已存在一个不由该 KNS 实例管理的 Tsubasa 节点；请先扫描并接管，或先在 OneBox 中删除。'; return 1
    fi
    if [ "$existing_manifest" = true ]; then
        current_active=false
        [ "$(managed_service_state "$TSUBASA_SERVICE" 2>/dev/null || printf unknown)" = active ] && current_active=true
        if [ -z "$current_pass" ]; then current_pass="${TSUBASA_PASSWORD:-}"; fi
        [ -n "$current_pass" ] || { kns_emit_error invalid_state '缺少现有 Tsubasa 密码，无法安全更新。'; return 1; }
        pass="$current_pass"
    else
        pass=$(/usr/local/lib/onebox/sing-box generate rand --hex 16 2>/dev/null) || pass=$(openssl rand -hex 16 2>/dev/null) || {
            kns_emit_error dependency_missing '无法生成 Tsubasa 密码。'; return 1
        }
    fi
    [[ "$pass" != *$'\n'* && "$pass" != *$'\r'* && "$pass" != *"'"* && "$pass" =~ [^[:space:]] ]] || { kns_emit_error invalid_request 'Tsubasa 密码无效。'; return 1; }
    case "$transport" in udp|auto) ;; *) kns_emit_error invalid_request 'Tsubasa transport 只支持 udp 或 auto。'; return 1 ;; esac
    case "$look" in quic|off) ;; *) kns_emit_error invalid_request 'Tsubasa look 只支持 quic 或 off。'; return 1 ;; esac
    valid_tsubasa_ports "$port" "$end_port" || { kns_emit_error invalid_request 'Tsubasa 端口范围最多 64 个连续端口。'; return 1; }
    valid_tun_addr "$tun_addr" || { kns_emit_error invalid_request 'Tsubasa TUN 地址无效。'; return 1; }
    tsubasa_version_supported "$wanted" || { kns_emit_error invalid_request 'Tsubasa 版本须为 310.34 或更新版本。'; return 1; }
    if [ "$look" = off ]; then sni=""; else
        if [ -z "$sni" ]; then
            for try in 1 2 3; do
                resolve_reality_sni sni || { kns_emit_error sni_selection_failed 'OneBox 无法自动优选 Tsubasa SNI。'; return 1; }
                tsubasa_sni_allowed_host "$sni" && break
                sni=""
            done
        fi
        tsubasa_sni_allowed_host "$sni" || { kns_emit_error invalid_request 'Tsubasa 需要有效的 QUIC SNI，且禁止 cloudflare.com。'; return 1; }
    fi
    for ((p=port; p<=end_port; p++)); do
        conflict=$(kns_config_transport_references "$p" udp) || { kns_emit_error config_invalid '无法核对 Tsubasa UDP 端口冲突。'; return 1; }
        [ "$conflict" = 0 ] || { kns_emit_error port_in_use "Tsubasa UDP 端口 $p 与现有 sing-box 节点冲突。"; return 1; }
    done
    if [ "$existing_manifest" = false ]; then
        tsubasa_check_port_range "$port" "$end_port" || { kns_emit_error port_in_use 'Tsubasa UDP 端口已被占用或保留。'; return 1; }
        tsubasa_install_dependencies || { kns_emit_error dependency_missing 'Tsubasa 依赖安装失败。'; return 1; }
        tsubasa_preflight "$tun_addr" || { kns_emit_error environment_unsupported '当前环境不支持 Tsubasa TUN 网关。'; return 1; }
    else
        if [ "$port" != "$old_port" ] || [ "$end_port" != "$old_end" ]; then
            tsubasa_check_edited_port_range "$port" "$end_port" "$old_port" "$old_end" "$tag" || { kns_emit_error port_in_use 'Tsubasa 新端口已被占用。'; return 1; }
        fi
        tsubasa_install_dependencies || { kns_emit_error dependency_missing 'Tsubasa 依赖安装失败。'; return 1; }
        if [ "$current_active" = false ] && [ "$desired_enabled" = true ]; then
            tsubasa_preflight "$tun_addr" || { kns_emit_error environment_unsupported '当前环境不支持 Tsubasa TUN 网关。'; return 1; }
        fi
    fi
    installed_version=$(tsubasa_install_binary "$wanted") || { kns_emit_error tsubasa_install_failed 'Tsubasa 二进制安装或校验失败。'; return 1; }
    state=$(tsubasa_build_state "$tag" "$port" "$end_port" "$transport" "$look" "$sni" "$tun_addr" "$installed_version") || return 1
    tsubasa_validate_state_json "$state" || { kns_emit_error invalid_request 'Tsubasa 节点参数无效。'; return 1; }
    candidate=$(mktemp "$CONFIG_DIR/.tsubasa-config.XXXXXX") || { kns_emit_error state_write_failed '无法创建 Tsubasa 配置临时文件。'; return 1; }
    SB_OWNED_TEMP_FILES+=("$candidate")
    tsubasa_render_config "$candidate" "$state" "$pass" || { rm -f "$candidate"; return 1; }
    tsubasa_validate_config "$candidate" 127.0.0.1 || { rm -f "$candidate"; kns_emit_error config_invalid 'Tsubasa 配置校验失败。'; return 1; }
    backup_config || { rm -f "$candidate"; kns_emit_error transaction_failed '无法创建 Tsubasa 事务备份。'; return 1; }
    CONFIG_TX_TSUBASA_CHANGED=1
    load_secrets || { rm -f "$candidate"; restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error secrets_unreadable '无法读取 OneBox 本地密钥。'; return 1; }
    if [ "${TSUBASA_PASSWORD:-}" != "$pass" ] && ! save_secret TSUBASA_PASSWORD "$pass"; then
        rm -f "$candidate"; restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1
        kns_emit_error state_write_failed '无法保存 Tsubasa 密码。'; return 1
    fi
    if ! tsubasa_write_state "$state" || ! mv -f "$candidate" "$TSUBASA_CONFIG_FILE" || ! chmod 600 "$TSUBASA_CONFIG_FILE"; then
        rm -f "$candidate"; restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1
        kns_emit_error state_write_failed '无法写入 Tsubasa 状态或配置。'; return 1
    fi
    if [ "$desired_enabled" = true ]; then
        if ! tsubasa_restart_service; then
            restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1
            kns_emit_error service_reload_failed 'Tsubasa 服务启动失败，已尝试回滚。'; return 1
        fi
    else
        tsubasa_write_service "$tag" || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; return 1; }
        tsubasa_stop_runtime || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; return 1; }
    fi
    manifest=$(kns_tsubasa_manifest_json "$KNS_INSTANCE_ID" "$KNS_MACHINE_UUID" "$KNS_RUNTIME_ID" "$tag" "$state" "$pass" "$request_hash" "$KNS_IDEMPOTENCY_KEY" "$KNS_COMMAND" "$desired_enabled") || {
        restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; return 1
    }
    mkdir -p "$KNS_INSTANCES_DIR" && chmod 700 "$KNS_STATE_DIR" "$KNS_INSTANCES_DIR" || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; return 1; }
    tmp=$(mktemp "$KNS_INSTANCES_DIR/.${KNS_INSTANCE_ID}.XXXXXX") || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; return 1; }
    if ! printf '%s\n' "$manifest" > "$tmp" || ! chmod 600 "$tmp" || ! mv -f "$tmp" "$file"; then
        rm -f "$tmp"; restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1
        kns_emit_error state_write_failed '无法原子提交 Tsubasa 实例清单。'; return 1
    fi
    KNS_CLIENT=$(jq -c '.client' <<< "$manifest") || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; return 1; }
    KNS_CLIENT_PROTOCOL=tsubasa
    if ! kns_callback; then
        restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1
        kns_emit_error callback_failed 'Tsubasa 节点数据回调失败；安装事务已尝试回滚。'; return 1
    fi
    kns_commit_after_callback
    if [ "$existing_manifest" = true ] && { [ "$old_port" != "$port" ] || [ "$old_end" != "$end_port" ]; }; then
        kns_close_tsubasa_firewall "$old_port" "$old_end" || printf '[警告] 旧 Tsubasa UDP 端口防火墙规则未能全部清理。\n' >&2
    fi
    if [ "$desired_enabled" = true ]; then
        kns_open_tsubasa_firewall "$port" "$end_port" || printf '[警告] 未能自动放行 Tsubasa UDP %s-%s；请检查系统防火墙与云安全组。\n' "$port" "$end_port" >&2
    fi
    kns_emit_result "$KNS_COMMAND" "$KNS_INSTANCE_ID" true true "$([ "$desired_enabled" = true ] && printf installed || printf disabled)" L0
}

kns_apply() {
    local request_hash old_hash old_tag old_action old_port old_network tmp manifest listen_json inbound_json conflict installed=false changed=true reuse_existing=0
    if [ "$KNS_PROTOCOL" = tsubasa ]; then kns_tsubasa_apply; return $?; fi
    KNS_TAG="kns-${KNS_INSTANCE_ID}"; KNS_INSTANCE_FILE=$(kns_instance_file "$KNS_INSTANCE_ID")
    kns_require_no_hopping "$KNS_TAG" || return 1
    if [ "$KNS_NETWORK" != tcp ] && hopping_port_reserved "$KNS_LISTEN_PORT"; then
        kns_emit_error port_in_use '监听端口位于 OneBox 已保留的 UDP 跳跃范围内。'; return 1
    fi
    request_hash=$(jq -cS '{machineUuid,runtime,instance}' "$KNS_REQUEST_FILE" | sha256sum | awk '{print $1}') || { kns_emit_error invalid_request '无法计算请求摘要。'; return 1; }
    if [ -f "$KNS_INSTANCE_FILE" ]; then
        old_tag=$(jq -er '.tag' "$KNS_INSTANCE_FILE") || { kns_emit_error invalid_state '实例登记文件无效。'; return 1; }
        [ "$(jq -r '.machineUuid' "$KNS_INSTANCE_FILE")" = "$KNS_MACHINE_UUID" ] || { kns_emit_error instance_conflict 'instance id 已绑定到另一台机器。'; return 1; }
        [ "$old_tag" = "$KNS_TAG" ] || { kns_emit_error instance_conflict '实例 tag 与确定性 KNS tag 不一致。'; return 1; }
        old_hash=$(jq -r '.requestHash' "$KNS_INSTANCE_FILE") || return 1
        old_action=$(jq -r '.lastAction // empty' "$KNS_INSTANCE_FILE")
        old_port=$(jq -r '.listen.port // empty' "$KNS_INSTANCE_FILE")
        old_network=$(jq -r '.listen.transport // empty' "$KNS_INSTANCE_FILE")
        if [ "$(jq -r '.idempotencyKey // empty' "$KNS_INSTANCE_FILE")" = "$KNS_IDEMPOTENCY_KEY" ] && { [ "$request_hash" != "$old_hash" ] || [ "$old_action" != "$KNS_COMMAND" ]; }; then
            kns_emit_error idempotency_conflict '相同 idempotencyKey 不能用于不同的实例配置。'; return 1
        fi
        if { [ "$KNS_COMMAND" = install ] || [ "$KNS_COMMAND" = reinstall ]; } && [ "$request_hash" != "$old_hash" ]; then
            kns_emit_error instance_conflict '实例已存在且配置不同；请使用 reconfigure。'; return 1
        fi
        if [ "$KNS_COMMAND" = reinstall ]; then
            KNS_CLIENT=$(jq -c '.client' "$KNS_INSTANCE_FILE") || return 1
            KNS_INBOUND=$(jq -c '.inbound' "$KNS_INSTANCE_FILE") || return 1
            KNS_CLIENT_PROTOCOL=$(jq -r '.protocol' "$KNS_INSTANCE_FILE") || return 1
            [ "$KNS_INBOUND" != null ] || { kns_emit_error invalid_state '实例清单缺少可重装的配置片段。'; return 1; }
            reuse_existing=1
        elif [ "$request_hash" = "$old_hash" ]; then
            KNS_CLIENT=$(jq -c '.client' "$KNS_INSTANCE_FILE") || return 1
            KNS_INBOUND=$(jq -c '.inbound' "$KNS_INSTANCE_FILE") || return 1
            KNS_CLIENT_PROTOCOL=$(jq -r '.protocol' "$KNS_INSTANCE_FILE") || return 1
            if [ "$KNS_INBOUND" = null ]; then kns_emit_error invalid_state '实例清单缺少配置片段。'; return 1; fi
            if jq -e --arg tag "$KNS_TAG" --argjson expected "$KNS_INBOUND" '.inbounds[]? | select(.tag == $tag) | . == $expected' "$CONFIG_FILE" >/dev/null 2>&1; then
                KNS_CHANGED=false; installed=true; changed=false
            else
                reuse_existing=1
            fi
        fi
    elif jq -e --arg tag "$KNS_TAG" '.inbounds[]? | select(.tag == $tag)' "$CONFIG_FILE" >/dev/null 2>&1; then
        kns_emit_error instance_conflict '配置中已存在同名 tag，但没有 KNS 所有权清单。'; return 1
    fi
    if [ "$changed" = true ]; then
        case "$KNS_NETWORK" in
          tcp) conflict=$(jq -r --arg tag "$KNS_TAG" --arg addr "$KNS_LISTEN_ADDR" --argjson port "$KNS_LISTEN_PORT" '[.inbounds[]? | select(.tag != $tag and .listen_port == $port and (.type != "hysteria2" and .type != "tuic") and (((.listen // "") as $a | $a == "" or $a == "::" or $a == "0.0.0.0" or $addr == "::" or $addr == "0.0.0.0" or $a == $addr)))] | length > 0' "$CONFIG_FILE") ;;
          udp) conflict=$(jq -r --arg tag "$KNS_TAG" --arg addr "$KNS_LISTEN_ADDR" --argjson port "$KNS_LISTEN_PORT" '[.inbounds[]? | select(.tag != $tag and .listen_port == $port and (.type == "hysteria2" or .type == "tuic" or .type == "shadowsocks") and (((.listen // "") as $a | $a == "" or $a == "::" or $a == "0.0.0.0" or $addr == "::" or $addr == "0.0.0.0" or $a == $addr)))] | length > 0' "$CONFIG_FILE") ;;
          tcp+udp) conflict=$(jq -r --arg tag "$KNS_TAG" --arg addr "$KNS_LISTEN_ADDR" --argjson port "$KNS_LISTEN_PORT" '[.inbounds[]? | select(.tag != $tag and .listen_port == $port and (((.listen // "") as $a | $a == "" or $a == "::" or $a == "0.0.0.0" or $addr == "::" or $addr == "0.0.0.0" or $a == $addr)))] | length > 0' "$CONFIG_FILE") ;;
        esac
        [ "$conflict" != true ] || { kns_emit_error port_in_use '监听端口与现有 OneBox 节点的传输协议冲突。'; return 1; }
        backup_config || { kns_emit_error transaction_failed '无法创建配置和实例状态备份。'; return 1; }
        if [ "$reuse_existing" != 1 ]; then
            kns_generate_node || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error node_generation_failed '无法生成协议配置或客户端凭据。'; return 1; }
            if [ "$KNS_CERT" != "$KNS_CERTS_DIR/${KNS_INSTANCE_ID}.cer" ]; then
                rm -f -- "$KNS_CERTS_DIR/${KNS_INSTANCE_ID}.cer" "$KNS_CERTS_DIR/${KNS_INSTANCE_ID}.key" || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error state_write_failed '无法清理旧实例证书。'; return 1; }
            fi
        fi
        apply_jq_config '.inbounds = ([.inbounds[] | select(.tag != $tag)] + [$inbound])' --arg tag "$KNS_TAG" --argjson inbound "$KNS_INBOUND" || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error config_invalid '生成或写入 sing-box 配置失败，已尝试回滚。'; return 1; }
        if ! check_kernel_config "$CONFIG_FILE" >/dev/null 2>&1 || ! restart_service >/dev/null 2>&1; then
            restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1
            kns_emit_error service_reload_failed '配置校验或共享服务重载失败，已尝试回滚。'; return 1
        fi
        mkdir -p "$KNS_INSTANCES_DIR" "$KNS_CERTS_DIR" && chmod 700 "$KNS_STATE_DIR" "$KNS_INSTANCES_DIR" "$KNS_CERTS_DIR" || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error state_write_failed '无法创建实例登记目录。'; return 1; }
        listen_json=$(jq -cn --arg host "$KNS_LISTEN_ADDR" --arg transport "$KNS_NETWORK" --argjson port "$KNS_LISTEN_PORT" '{host:$host,port:$port,transport:$transport}')
        inbound_json=$(jq -c --arg tag "$KNS_TAG" '.inbounds[] | select(.tag == $tag)' "$CONFIG_FILE") || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error state_write_failed '无法读取已应用的节点配置。'; return 1; }
        manifest=$(jq -cn --arg id "$KNS_INSTANCE_ID" --arg machine "$KNS_MACHINE_UUID" --arg runtime "$KNS_RUNTIME_ID" --arg protocol "$KNS_CLIENT_PROTOCOL" --arg tag "$KNS_TAG" --arg hash "$request_hash" --arg key "$KNS_IDEMPOTENCY_KEY" --arg action "$KNS_COMMAND" --arg updated "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" --argjson listen "$listen_json" --argjson inbound "$inbound_json" --argjson client "$KNS_CLIENT" '{schema:1,id:$id,machineUuid:$machine,runtimeId:$runtime,protocol:$protocol,tag:$tag,requestHash:$hash,idempotencyKey:$key,lastAction:$action,listen:$listen,inbound:$inbound,client:$client,updatedAt:$updated}') || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error state_write_failed '无法生成实例登记文件。'; return 1; }
        tmp=$(mktemp "$KNS_INSTANCES_DIR/.${KNS_INSTANCE_ID}.XXXXXX") || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error state_write_failed '无法写入实例登记文件。'; return 1; }
        if ! printf '%s\n' "$manifest" > "$tmp" || ! chmod 600 "$tmp" || ! mv -f "$tmp" "$KNS_INSTANCE_FILE"; then rm -f "$tmp"; restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error state_write_failed '无法原子提交实例登记文件。'; return 1; fi
        KNS_CHANGED=true
    else
        KNS_CHANGED=false
    fi
    if ! kns_callback; then
        if [ -n "$CONFIG_TX_DIR" ]; then restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; fi
        kns_emit_error callback_failed '节点数据回调失败；安装事务已尝试回滚。'; return 1
    fi
    kns_commit_after_callback
    if [ -n "$old_port" ] && { [ "$old_port" != "$KNS_LISTEN_PORT" ] || [ "$old_network" != "$KNS_NETWORK" ]; }; then
        kns_close_instance_firewall "$old_port" "$old_network" || printf '[警告] 旧监听端口 %s/%s 的防火墙规则未能全部清理。\n' "$old_port" "$old_network" >&2
    fi
    kns_open_instance_firewall "$KNS_LISTEN_PORT" "$KNS_NETWORK" || printf '[警告] 未能自动放行新监听端口 %s/%s；请检查系统防火墙与云安全组。\n' "$KNS_LISTEN_PORT" "$KNS_NETWORK" >&2
    kns_emit_result "$KNS_COMMAND" "$KNS_INSTANCE_ID" "$KNS_CHANGED" true installed L0
}

kns_tsubasa_uninstall() {
    local file="$KNS_INSTANCE_FILE" tag port end_port prepared=false
    KNS_CLIENT_PROTOCOL=tsubasa
    if [ ! -f "$file" ] || [ -L "$file" ]; then
        KNS_CLIENT=null
        kns_callback || { kns_emit_error callback_failed '卸载结果回调失败。'; return 1; }
        kns_emit_result uninstall "$KNS_INSTANCE_ID" false false not_installed unknown; return 0
    fi
    tag=$(jq -er '.tag | strings' "$file") || { kns_emit_error invalid_state 'Tsubasa 实例登记文件无效。'; return 1; }
    [ "$tag" = "kns-${KNS_INSTANCE_ID}" ] || { kns_emit_error instance_conflict '拒绝删除 tag 与 instance_id 不匹配的实例。'; return 1; }
    [ "$(jq -r '.machineUuid' "$file")" = "$KNS_MACHINE_UUID" ] || { kns_emit_error instance_conflict 'instance id 已绑定到另一台机器。'; return 1; }
    port=$(jq -er '.listen.port | numbers' "$file") || { kns_emit_error invalid_state 'Tsubasa 监听端口无效。'; return 1; }
    end_port=$(jq -r 'if .protocol == "tsubasa" then (.listen.endPort // .listen.port) else empty end' "$file") || return 1
    [ -n "$end_port" ] || { kns_emit_error invalid_state 'Tsubasa 监听端口范围无效。'; return 1; }
    tsubasa_load_state || { kns_emit_error invalid_state '无法读取 Tsubasa 状态。'; return 1; }
    backup_config || { kns_emit_error transaction_failed '无法创建 Tsubasa 卸载事务备份。'; return 1; }
    CONFIG_TX_TSUBASA_CHANGED=1
    if ! tsubasa_remove_service; then
        restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1
        kns_emit_error service_reload_failed 'Tsubasa 服务停止或移除失败，已尝试回滚。'; return 1
    fi
    if ! rm -f -- "$TSUBASA_STATE_FILE" "$TSUBASA_CONFIG_FILE" || ! remove_secret TSUBASA_PASSWORD || ! rm -f -- "$file"; then
        restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1
        kns_emit_error state_write_failed '无法完整移除 Tsubasa 状态与清单，已尝试回滚。'; return 1
    fi
    KNS_CLIENT=null
    if ! kns_callback; then
        restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1
        kns_emit_error callback_failed 'Tsubasa 卸载回调失败；安装事务已尝试回滚。'; return 1
    fi
    kns_commit_after_callback
    kns_close_tsubasa_firewall "$port" "$end_port" || printf '[警告] Tsubasa 已卸载，但 UDP %s-%s 防火墙规则未能全部清理；请检查 OneBox 端口记录。\n' "$port" "$end_port" >&2
    kns_emit_result uninstall "$KNS_INSTANCE_ID" true false not_installed unknown
}

kns_tsubasa_toggle() {
    local file="$KNS_INSTANCE_FILE" tag port end_port enabled_now=false manifest_enabled=false service active_now=false
    local state version conflict p tmp client
    [ -f "$file" ] && [ ! -L "$file" ] || { kns_emit_error not_found 'Tsubasa 实例登记文件不存在。'; return 1; }
    tag=$(jq -er '.tag | strings' "$file") || { kns_emit_error invalid_state 'Tsubasa 实例登记文件无效。'; return 1; }
    [ "$tag" = "kns-${KNS_INSTANCE_ID}" ] || { kns_emit_error instance_conflict '拒绝修改 tag 与 instance_id 不匹配的实例。'; return 1; }
    [ "$(jq -r '.machineUuid' "$file")" = "$KNS_MACHINE_UUID" ] || { kns_emit_error instance_conflict 'instance id 已绑定到另一台机器。'; return 1; }
    port=$(jq -er '.listen.port | numbers' "$file") || { kns_emit_error invalid_state 'Tsubasa 监听端口无效。'; return 1; }
    end_port=$(jq -r '.listen.endPort // .listen.port' "$file") || return 1
    manifest_enabled=$(jq -r 'if has("enabled") then (.enabled|tostring) else "true" end' "$file") || return 1
    service=$(managed_service_state "$TSUBASA_SERVICE" 2>/dev/null || printf 'unknown')
    [ "$service" = active ] && active_now=true
    if [ "$KNS_COMMAND" = enable ] && [ "$manifest_enabled" = true ] && [ "$active_now" = true ]; then
        KNS_CLIENT=$(jq -c '.client' "$file") || return 1; KNS_CLIENT_PROTOCOL=tsubasa
        kns_open_tsubasa_firewall "$port" "$end_port" || printf '[警告] 无法为已启用 Tsubasa 实例放行 UDP 端口。\n' >&2
        kns_callback || { kns_emit_error callback_failed '启用状态回调失败。'; return 1; }
        kns_emit_result enable "$KNS_INSTANCE_ID" false true installed L0; return 0
    fi
    if [ "$KNS_COMMAND" = disable ] && [ "$manifest_enabled" = false ] && [ "$active_now" = false ]; then
        KNS_CLIENT=$(jq -c '.client' "$file") || return 1; KNS_CLIENT_PROTOCOL=tsubasa
        kns_callback || { kns_emit_error callback_failed '停用状态回调失败。'; return 1; }
        kns_emit_result disable "$KNS_INSTANCE_ID" false true disabled L0; return 0
    fi
    tsubasa_load_state || { kns_emit_error invalid_state '无法读取 Tsubasa 状态。'; return 1; }
    [ "$(tsubasa_state_tag 2>/dev/null || :)" = "$tag" ] || { kns_emit_error invalid_state 'Tsubasa 状态与实例清单不匹配。'; return 1; }
    [ -s "$TSUBASA_CONFIG_FILE" ] && [ ! -L "$TSUBASA_CONFIG_FILE" ] || { kns_emit_error invalid_state 'Tsubasa 配置不存在。'; return 1; }
    tsubasa_validate_config "$TSUBASA_CONFIG_FILE" 127.0.0.1 || { kns_emit_error config_invalid 'Tsubasa 配置校验失败。'; return 1; }
    if [ "$KNS_COMMAND" = enable ]; then
        for ((p=port; p<=end_port; p++)); do
            conflict=$(kns_config_transport_references "$p" udp) || { kns_emit_error config_invalid '无法核对 Tsubasa UDP 端口冲突。'; return 1; }
            [ "$conflict" = 0 ] || { kns_emit_error port_in_use "Tsubasa UDP 端口 $p 与现有 sing-box 节点冲突。"; return 1; }
        done
        if [ "$active_now" = false ]; then
            tsubasa_install_dependencies || { kns_emit_error dependency_missing 'Tsubasa 依赖安装失败。'; return 1; }
            tsubasa_preflight "$(jq -r '.node.tun_addr' <<< "$TSUBASA_STATE")" || { kns_emit_error environment_unsupported '当前环境不支持 Tsubasa TUN 网关。'; return 1; }
        fi
        version=$(jq -r '.node.version' <<< "$TSUBASA_STATE") || return 1
        tsubasa_install_binary "$version" >/dev/null || { kns_emit_error tsubasa_install_failed 'Tsubasa 二进制不可用。'; return 1; }
    fi
    backup_config || { kns_emit_error transaction_failed '无法创建 Tsubasa 事务备份。'; return 1; }
    CONFIG_TX_TSUBASA_CHANGED=1
    if [ "$KNS_COMMAND" = enable ]; then
        tsubasa_restart_service || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error service_reload_failed 'Tsubasa 启用失败，已尝试回滚。'; return 1; }
    else
        tsubasa_stop_runtime || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error service_reload_failed 'Tsubasa 停用失败，已尝试回滚。'; return 1; }
    fi
    tmp=$(mktemp "$KNS_INSTANCES_DIR/.${KNS_INSTANCE_ID}.XXXXXX") || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; return 1; }
    if ! jq --argjson enabled "$([ "$KNS_COMMAND" = enable ] && printf true || printf false)" --arg action "$KNS_COMMAND" --arg timestamp "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" '.enabled=$enabled | .lastAction=$action | .updatedAt=$timestamp' "$file" > "$tmp" || ! chmod 600 "$tmp" || ! mv -f "$tmp" "$file"; then
        rm -f "$tmp"; restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1
        kns_emit_error state_write_failed '无法提交 Tsubasa 启停状态。'; return 1
    fi
    KNS_CLIENT=$(jq -c '.client' "$file") || return 1; KNS_CLIENT_PROTOCOL=tsubasa
    if ! kns_callback; then restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error callback_failed 'Tsubasa 启停回调失败，已尝试回滚。'; return 1; fi
    kns_commit_after_callback
    if [ "$KNS_COMMAND" = enable ]; then
        kns_open_tsubasa_firewall "$port" "$end_port" || printf '[警告] 无法为已启用 Tsubasa 放行 UDP 端口。\n' >&2
    else
        kns_close_tsubasa_firewall "$port" "$end_port" || printf '[警告] 无法核对 Tsubasa 防火墙规则。\n' >&2
    fi
    kns_emit_result "$KNS_COMMAND" "$KNS_INSTANCE_ID" true true "$([ "$KNS_COMMAND" = enable ] && printf installed || printf disabled)" L0
}

kns_uninstall() {
    local tag type port network file manifest_enabled=false
    if [ "$KNS_PROTOCOL" = tsubasa ]; then kns_tsubasa_uninstall; return $?; fi
    file=$(kns_instance_file "$KNS_INSTANCE_ID")
    if [ ! -f "$file" ] || [ -L "$file" ]; then
        KNS_CLIENT=null
        kns_callback || { kns_emit_error callback_failed '卸载结果回调失败。'; return 1; }
        kns_emit_result uninstall "$KNS_INSTANCE_ID" false false not_installed unknown; return 0
    fi
    tag=$(jq -er '.tag' "$file") || { kns_emit_error invalid_state '实例登记文件无效。'; return 1; }
    [ "$tag" = "kns-${KNS_INSTANCE_ID}" ] || { kns_emit_error instance_conflict '拒绝删除 tag 与 instance_id 不匹配的实例。'; return 1; }
    kns_require_no_hopping "$tag" || return 1
    [ "$(jq -r '.machineUuid' "$file")" = "$KNS_MACHINE_UUID" ] || { kns_emit_error instance_conflict 'instance id 已绑定到另一台机器。'; return 1; }
    port=$(jq -r '.listen.port' "$file")
    network=$(jq -r '.listen.transport' "$file")
    type=$(jq -r --arg tag "$tag" '.inbounds[]? | select(.tag == $tag) | .type' "$CONFIG_FILE")
    if [ -z "$type" ]; then
        manifest_enabled=$(jq -r 'if has("enabled") then (.enabled | tostring) else "true" end' "$file") || return 1
        [ "$manifest_enabled" = false ] || { kns_emit_error not_found '实例清单存在，但共享配置中找不到对应节点。'; return 1; }
        type=$(jq -r '.protocol' "$file")
    fi
    [ -n "$type" ] && [ "$port" != null ] && [ -n "$network" ] || { kns_emit_error not_found '实例清单存在，但缺少有效的监听信息。'; return 1; }
    backup_config || { kns_emit_error transaction_failed '无法创建卸载事务备份。'; return 1; }
    apply_jq_config 'del(.inbounds[] | select(.tag == $tag))' --arg tag "$tag" || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error config_invalid '移除目标节点配置失败，已尝试回滚。'; return 1; }
    rm -f -- "$file" || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error state_write_failed '移除实例登记文件失败，已尝试回滚。'; return 1; }
    rm -f -- "$KNS_CERTS_DIR/${KNS_INSTANCE_ID}.cer" "$KNS_CERTS_DIR/${KNS_INSTANCE_ID}.key" || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error state_write_failed '移除实例证书失败，已尝试回滚。'; return 1; }
    if ! check_kernel_config "$CONFIG_FILE" >/dev/null 2>&1 || ! restart_service >/dev/null 2>&1; then
        restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1
        kns_emit_error service_reload_failed '卸载后配置校验或服务重载失败，已尝试回滚。'; return 1
    fi
    KNS_CLIENT=null
    if ! kns_callback; then
        restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1
        kns_emit_error callback_failed '卸载结果回调失败；安装事务已尝试回滚。'; return 1
    fi
    kns_commit_after_callback
    kns_close_unused_firewall "$port" "$network" || printf '[警告] 节点已卸载，但无法安全核对共享防火墙规则；请检查 OneBox 端口记录。\n' >&2
    kns_emit_result uninstall "$KNS_INSTANCE_ID" true false not_installed unknown
}

kns_toggle() {
    local file="$KNS_INSTANCE_FILE" tag enabled_now inbound tmp updated manifest_enabled port network address conflict
    if [ -f "$file" ] && [ "$(jq -r '.protocol // empty' "$file" 2>/dev/null)" = tsubasa ]; then
        kns_tsubasa_toggle; return $?
    fi
    [ -f "$file" ] && [ ! -L "$file" ] || { kns_emit_error not_found '实例登记文件不存在。'; return 1; }
    tag=$(jq -er '.tag | strings' "$file") || { kns_emit_error invalid_state '实例登记文件无效。'; return 1; }
    [ "$tag" = "kns-${KNS_INSTANCE_ID}" ] || { kns_emit_error instance_conflict '拒绝修改 tag 与 instance_id 不匹配的实例。'; return 1; }
    kns_require_no_hopping "$tag" || return 1
    [ "$(jq -r '.machineUuid' "$file")" = "$KNS_MACHINE_UUID" ] || { kns_emit_error instance_conflict 'instance id 已绑定到另一台机器。'; return 1; }
    inbound=$(jq -c '.inbound' "$file") || return 1
    [ "$inbound" != null ] || { kns_emit_error invalid_state '实例登记文件缺少配置片段。'; return 1; }
    port=$(jq -r '.listen.port' "$file"); network=$(jq -r '.listen.transport' "$file")
    if jq -e --arg tag "$tag" '.inbounds[]? | select(.tag == $tag)' "$CONFIG_FILE" >/dev/null 2>&1; then enabled_now=true; else enabled_now=false; fi
    manifest_enabled=$(jq -r 'if has("enabled") then (.enabled | tostring) else "true" end' "$file") || return 1
    if [ "$KNS_COMMAND" = enable ] && [ "$enabled_now" = true ] && [ "$manifest_enabled" = true ]; then
        KNS_CLIENT=$(jq -c '.client' "$file") || return 1; KNS_CLIENT_PROTOCOL=$(jq -r '.protocol' "$file") || return 1
        kns_open_instance_firewall "$port" "$network" || printf '[警告] 无法为已启用实例放行监听端口 %s/%s。\n' "$port" "$network" >&2
        kns_callback || { kns_emit_error callback_failed '启用状态回调失败。'; return 1; }
        kns_emit_result enable "$KNS_INSTANCE_ID" false true installed L0; return 0
    fi
    if [ "$KNS_COMMAND" = disable ] && [ "$enabled_now" = false ] && [ "$manifest_enabled" = false ]; then
        KNS_CLIENT=$(jq -c '.client' "$file") || return 1; KNS_CLIENT_PROTOCOL=$(jq -r '.protocol' "$file") || return 1
        kns_close_instance_firewall "$port" "$network" || printf '[警告] 无法清理已停用实例的防火墙规则。\n' >&2
        kns_callback || { kns_emit_error callback_failed '停用状态回调失败。'; return 1; }
        kns_emit_result disable "$KNS_INSTANCE_ID" false true disabled L0; return 0
    fi
    if [ "$KNS_COMMAND" = enable ]; then
        address=$(jq -r '.listen // "::"' <<< "$inbound") || return 1
        if kns_enable_conflicts "$tag" "$port" "$address" "$network"; then
            kns_emit_error port_in_use '监听端口与现有 OneBox 节点的传输协议冲突。'; return 1
        else
            conflict=$?
            [ "$conflict" -eq 1 ] || { kns_emit_error config_invalid '无法核对启用节点的端口冲突。'; return 1; }
        fi
    fi
    backup_config || { kns_emit_error transaction_failed '无法创建配置和实例状态备份。'; return 1; }
    if [ "$KNS_COMMAND" = disable ]; then
        apply_jq_config 'del(.inbounds[] | select(.tag == $tag))' --arg tag "$tag" || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error config_invalid '停用目标实例失败，已尝试回滚。'; return 1; }
        updated=false
    else
        apply_jq_config '.inbounds = ([.inbounds[]? | select(.tag != $tag)] + [$inbound])' --arg tag "$tag" --argjson inbound "$inbound" || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error config_invalid '启用目标实例失败，已尝试回滚。'; return 1; }
        updated=true
    fi
    if ! check_kernel_config "$CONFIG_FILE" >/dev/null 2>&1 || ! restart_service >/dev/null 2>&1; then
        restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1
        kns_emit_error service_reload_failed '实例状态变更后配置校验或共享服务重载失败，已尝试回滚。'; return 1
    fi
    tmp=$(mktemp "$KNS_INSTANCES_DIR/.${KNS_INSTANCE_ID}.XXXXXX") || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error state_write_failed '无法更新实例登记文件。'; return 1; }
    if ! jq --argjson enabled "$updated" --arg action "$KNS_COMMAND" --arg timestamp "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" '.enabled=$enabled | .lastAction=$action | .updatedAt=$timestamp' "$file" > "$tmp" || ! chmod 600 "$tmp" || ! mv -f "$tmp" "$file"; then
        rm -f "$tmp"; restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error state_write_failed '无法提交实例启停状态。'; return 1
    fi
    KNS_CLIENT=$(jq -c '.client' "$file") || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; return 1; }
    KNS_CLIENT_PROTOCOL=$(jq -r '.protocol' "$file") || { restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; return 1; }
    if ! kns_callback; then restore_config_and_service >/dev/null 2>&1 || CONFIG_TX_BLOCKED=1; kns_emit_error callback_failed '实例状态回调失败，配置变更已尝试回滚。'; return 1; fi
    kns_commit_after_callback
    if [ "$KNS_COMMAND" = enable ]; then
        kns_open_instance_firewall "$port" "$network" || printf '[警告] 无法为已启用实例放行监听端口 %s/%s。\n' "$port" "$network" >&2
    else
        kns_close_unused_firewall "$port" "$network" || printf '[警告] 无法核对共享防火墙规则，已保留现有规则供人工检查。\n' >&2
    fi
    kns_emit_result "$KNS_COMMAND" "$KNS_INSTANCE_ID" true true "$([ "$updated" = true ] && printf installed || printf disabled)" L0
}

kns_secure_state_dirs() {
    local dir
    mkdir -p "$KNS_STATE_DIR" "$KNS_INSTANCES_DIR" "$KNS_CERTS_DIR" || return 1
    for dir in "$KNS_STATE_DIR" "$KNS_INSTANCES_DIR" "$KNS_CERTS_DIR"; do
        [ -d "$dir" ] && [ ! -L "$dir" ] && [ "$(stat -c '%u' "$dir" 2>/dev/null)" = 0 ] || return 1
        chmod 700 "$dir" || return 1
    done
}

kns_dispatch() {
    case "$KNS_COMMAND" in
      schema) kns_schema ;;
      discover)
        if ! command -v jq >/dev/null 2>&1; then printf '{"schema":1,"adapterVersion":"%s","error":{"code":"missing_dependency"}}\n' "$KNS_ADAPTER_VERSION"; return 1; fi
        kns_discover ;;
      list)
        if ! command -v jq >/dev/null 2>&1; then printf '{"schema":1,"adapterVersion":"%s","error":{"code":"missing_dependency"}}\n' "$KNS_ADAPTER_VERSION"; return 1; fi
        kns_list ;;
      status)
        KNS_INSTANCE_FILE=$(kns_instance_file "$KNS_INSTANCE_ID")
        if ! command -v jq >/dev/null 2>&1; then printf '{"schema":1,"adapterVersion":"%s","error":{"code":"missing_dependency"}}\n' "$KNS_ADAPTER_VERSION"; return 1; fi
        kns_status ;;
      runtime-status)
        if ! command -v jq >/dev/null 2>&1 || ! command -v sha256sum >/dev/null 2>&1; then printf '{"schema":1,"adapterVersion":"%s","error":{"code":"missing_dependency"}}\n' "$KNS_ADAPTER_VERSION"; return 1; fi
        kns_runtime_status ;;
      update-script)
        ensure_deps jq curl sha256sum || { kns_emit_error missing_dependency 'OneBox 脚本升级需要 jq、curl 和 sha256sum。'; return 1; }
        kns_request_validate || return 1
        require_config readonly || { kns_emit_error onebox_not_installed 'OneBox 配置不存在或不可读。'; return 1; }
        kns_update_script ;;
      update-kernel)
        ensure_deps jq curl wget tar gzip sha256sum || { kns_emit_error missing_dependency 'sing-box 内核升级需要 jq、curl/wget、tar、gzip 和 sha256sum。'; return 1; }
        kns_request_validate || return 1
        require_config || { kns_emit_error onebox_not_installed 'OneBox 配置不存在。'; return 1; }
        kns_update_kernel ;;
      uninstall)
        ensure_deps jq curl || { kns_emit_error missing_dependency 'OneBox 需要 jq 和 curl。'; return 1; }
        kns_request_validate || return 1
        require_config || { kns_emit_error onebox_not_installed 'OneBox 配置不存在。'; return 1; }
        kns_uninstall ;;
      import)
        command -v jq >/dev/null 2>&1 && command -v curl >/dev/null 2>&1 || { kns_emit_error missing_dependency '旧节点导入需要 jq 和 curl；未安装依赖，也未修改 OneBox 配置。'; return 1; }
        kns_request_validate || return 1
        require_config readonly || { kns_emit_error onebox_not_installed 'OneBox 配置不存在或不可读。'; return 1; }
        kns_import_legacy ;;
      claim)
        ensure_deps jq curl sha256sum || { kns_emit_error missing_dependency '接管旧节点需要 jq、curl 和 sha256sum。'; return 1; }
        kns_request_validate || return 1
        require_config || { kns_emit_error onebox_not_installed 'OneBox 配置不存在。'; return 1; }
        kns_import_legacy ;;
      enable|disable)
        ensure_deps jq curl || { kns_emit_error missing_dependency 'OneBox 需要 jq 和 curl。'; return 1; }
        kns_request_validate || return 1
        require_config || { kns_emit_error onebox_not_installed 'OneBox 配置不存在。'; return 1; }
        KNS_INSTANCE_FILE=$(kns_instance_file "$KNS_INSTANCE_ID")
        kns_toggle ;;
      install|reconfigure|reinstall)
        ensure_deps jq curl sha256sum || { kns_emit_error missing_dependency 'OneBox 需要 jq、curl 和 sha256sum。'; return 1; }
        kns_request_validate || return 1
        require_config || { kns_emit_error onebox_not_installed '请先执行 onebox install。'; return 1; }
        kns_apply ;;
    esac
}

kns_main() {
    local command="${1:-}" option
    shift || :
    KNS_COMMAND="$command" KNS_REQUEST_FILE="" KNS_INSTANCE_ID="" KNS_YES=0
    local -a forwarded=("$@")
    case "$KNS_COMMAND" in schema|list|discover|runtime-status) [ "$#" = 0 ] || { printf '{"success":false,"error":{"code":"invalid_arguments"}}\n'; return 2; } ;;
      status|uninstall|install|reconfigure|reinstall|enable|disable|import|claim|update-script|update-kernel) ;;
      *) printf '{"success":false,"error":{"code":"invalid_command"}}\n'; return 2 ;;
    esac
    while [ "$#" -gt 0 ]; do
        option="$1"; shift
        case "$option" in
          --request-file) [ "$#" -gt 0 ] && [ -z "$KNS_REQUEST_FILE" ] || { printf '{"success":false,"error":{"code":"invalid_arguments"}}\n'; return 2; }; KNS_REQUEST_FILE="$1"; shift ;;
          --instance-id) [ "$#" -gt 0 ] && [ -z "$KNS_INSTANCE_ID" ] || { printf '{"success":false,"error":{"code":"invalid_arguments"}}\n'; return 2; }; KNS_INSTANCE_ID="$1"; shift ;;
          --yes) KNS_YES=1 ;;
          *) printf '{"success":false,"error":{"code":"invalid_arguments"}}\n'; return 2 ;;
        esac
    done
    NON_INTERACTIVE=1
    case "$KNS_COMMAND" in
      install|reconfigure|reinstall|enable|disable|uninstall|import|claim|update-script|update-kernel) [ -n "$KNS_REQUEST_FILE" ] && [ -z "$KNS_INSTANCE_ID" ] || { printf '{"success":false,"error":{"code":"invalid_arguments"}}\n'; return 2; } ;;
      status) [ -z "$KNS_REQUEST_FILE" ] && [[ "$KNS_INSTANCE_ID" =~ ^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$ ]] || { printf '{"success":false,"error":{"code":"invalid_arguments"}}\n'; return 2; } ;;
    esac
    detect_environment || return $?
    if [ "$KNS_COMMAND" = schema ]; then kns_schema; return $?; fi
    case "$KNS_COMMAND" in
      discover|list)
        onebox_require_pid_headroom 3 "KNS $KNS_COMMAND" || { printf '{"schema":1,"adapterVersion":"%s","error":{"code":"low_pid_headroom"}}\n' "$KNS_ADAPTER_VERSION"; return 1; } ;;
      import)
        onebox_require_pid_headroom 5 'KNS 旧节点导入' || { printf '{"schema":1,"adapterVersion":"%s","error":{"code":"low_pid_headroom"}}\n' "$KNS_ADAPTER_VERSION"; return 1; } ;;
      update-kernel)
        onebox_require_pid_headroom 8 "KNS $KNS_COMMAND" || { printf '{"schema":1,"adapterVersion":"%s","error":{"code":"low_pid_headroom"}}\n' "$KNS_ADAPTER_VERSION"; return 1; } ;;
      install|reconfigure|reinstall|enable|disable|uninstall|claim|update-script)
        onebox_require_pid_headroom 8 "KNS $KNS_COMMAND" || { printf '{"schema":1,"adapterVersion":"%s","error":{"code":"low_pid_headroom"}}\n' "$KNS_ADAPTER_VERSION"; return 1; } ;;
    esac
    if [ "$KNS_COMMAND" = status ] || [ "$KNS_COMMAND" = list ] || [ "$KNS_COMMAND" = discover ] || [ "$KNS_COMMAND" = runtime-status ]; then kns_dispatch; return $?; fi
    trap cleanup_on_exit EXIT
    trap cleanup_on_interrupt INT
    trap 'exit 143' TERM
    prepare_script_path "${BASH_SOURCE[0]}" || return 1
    if [ "${ONEBOX_LOCKED:-0}" != 1 ]; then
        if [ "$KNS_COMMAND" = import ]; then
            command -v flock >/dev/null 2>&1 && flock --help 2>&1 | grep -q -- '--close' || { kns_emit_error missing_dependency '旧节点导入需要支持 --close 的 flock；未安装依赖，也未修改 OneBox 配置。'; return 1; }
        else
            ensure_deps flock || { kns_emit_error missing_dependency '缺少 flock。'; return 1; }
        fi
        if ! flock --help 2>&1 | grep -q -- '--close'; then
            if [ "$PACKAGE_MANAGER" = apk ]; then install_packages flock || return 1
            else install_packages util-linux || return 1; fi
            hash -r
        fi
        mkdir -p /run/lock || return 1
        env ONEBOX_LOCKED=1 flock -n -E 75 -o /run/lock/onebox.lock bash "$ONEBOX_SELF" kns "$KNS_COMMAND" "${forwarded[@]}"
        local rc=$?
        [ "$rc" != 75 ] || kns_emit_error operation_locked '另一个 OneBox 操作正在运行。'
        return "$rc"
    fi
    mkdir -p "$KNS_REQUEST_DIR" && chmod 700 "$KNS_REQUEST_DIR" || { kns_emit_error state_write_failed '无法准备 KNS 请求目录。'; return 1; }
    [ ! -L /run/onebox ] && [ ! -L /run/onebox/kns ] && [ ! -L "$KNS_REQUEST_DIR" ] && [ "$(stat -c '%u' "$KNS_REQUEST_DIR" 2>/dev/null)" = 0 ] && [ "$(stat -c '%a' "$KNS_REQUEST_DIR" 2>/dev/null)" = 700 ] || { kns_emit_error state_write_failed 'KNS 请求目录必须由 root 拥有、权限为 0700 且不能是符号链接。'; return 1; }
    if [ "$KNS_COMMAND" != import ]; then kns_secure_state_dirs || { kns_emit_error state_write_failed 'KNS 状态目录必须由 root 拥有、权限为 0700 且不能是符号链接。'; return 1; }; fi
    KNS_REQUEST_FILE="${KNS_REQUEST_FILE:-}"
    kns_dispatch
}

prepare_operation_lock() {
    if ! command -v flock >/dev/null 2>&1; then
        onebox_require_pid_headroom 8 'flock 依赖安装' || return 1
    fi
    ensure_deps flock || return 1
    if ! flock --help 2>&1 | grep -q -- '--close'; then
        onebox_require_pid_headroom 8 'flock 依赖更新' || return 1
        if [ "$PACKAGE_MANAGER" = apk ]; then install_packages flock || return 1
        else install_packages util-linux || return 1; fi
        hash -r
    fi
    mkdir -p /run/lock
}

MENU_ACTION_SUPERVISOR_PID=""
MENU_ACTION_PENDING_SIGNAL=""

menu_action_forward_signal() {
    local signal="$1" status=1
    case "$signal" in HUP) status=129 ;; INT) status=130 ;; TERM) status=143 ;; esac
    if [[ ! "${MENU_ACTION_SUPERVISOR_PID:-}" =~ ^[0-9]+$ ]]; then
        MENU_ACTION_PENDING_SIGNAL="$signal"
        return 0
    fi
    trap '' HUP INT TERM
    kill -s "$signal" "$MENU_ACTION_SUPERVISOR_PID" 2>/dev/null || :
    wait "$MENU_ACTION_SUPERVISOR_PID" 2>/dev/null || :
    exit "$status"
}

menu_action_supervisor_signal() {
    local signal="$1" status=1
    case "$signal" in HUP) status=129 ;; INT) status=130 ;; TERM) status=143 ;; esac
    trap '' HUP INT TERM
    if [[ "${MENU_ACTION_WORKER_PID:-}" =~ ^[0-9]+$ ]]; then
        kill -s "$signal" "$MENU_ACTION_WORKER_PID" 2>/dev/null || :
        wait "$MENU_ACTION_WORKER_PID" 2>/dev/null || :
    fi
    exit "$status"
}

menu_action() {
    local rc=0
    onebox_require_pid_headroom 8 "OneBox 菜单操作 $1" || return 1
    prepare_operation_lock || return 1
    # A supervisor owns the lock while the interactive worker rolls back.
    # The parent can forward signals even if the worker is waiting for input.
    MENU_ACTION_SUPERVISOR_PID=""
    MENU_ACTION_PENDING_SIGNAL=""
    trap 'menu_action_forward_signal HUP' HUP
    trap 'menu_action_forward_signal INT' INT
    trap 'menu_action_forward_signal TERM' TERM
    (
        trap 'menu_action_supervisor_signal HUP' HUP
        trap 'menu_action_supervisor_signal INT' INT
        trap 'menu_action_supervisor_signal TERM' TERM
        flock -n -E 75 9 || exit "$?"
        (
            ONEBOX_LOCKED=1
            SB_OWNED_TEMP_FILES=() SB_OWNED_TEMP_DIRS=()
            trap menu_action_cleanup EXIT
            trap 'exit 129' HUP
            trap 'exit 130' INT
            trap 'exit 143' TERM
            menu_action_dispatch "$@"
        ) </dev/tty 9>&- &
        MENU_ACTION_WORKER_PID=$!
        wait "$MENU_ACTION_WORKER_PID"
    ) 9>> /run/lock/onebox.lock &
    MENU_ACTION_SUPERVISOR_PID=$!
    if [ -n "$MENU_ACTION_PENDING_SIGNAL" ]; then
        menu_action_forward_signal "$MENU_ACTION_PENDING_SIGNAL"
    fi
    wait "$MENU_ACTION_SUPERVISOR_PID" || rc=$?
    MENU_ACTION_SUPERVISOR_PID=""
    trap 'exit 129' HUP
    trap cleanup_on_interrupt INT
    trap 'exit 143' TERM
    case "$rc" in
        75) printf '[提示] 另一个 OneBox 操作正在运行，请稍后重试。\n' >&2 ;;
        "$MENU_RECOVERY_FAILED")
            printf '[错误] 配置事务未能恢复，退出管理面板。请保留备份并人工检查。\n' >&2
            exit 1 ;;
        129|130|143) exit "$rc" ;;
    esac
    return "$rc"
}

menu_action_cleanup() {
    local rc=$?
    trap '' HUP INT TERM
    cleanup_on_exit
    if [ "${CONFIG_TX_BLOCKED:-0}" = 1 ] || [ -n "${CONFIG_TX_DIR:-}" ]; then
        exit "$MENU_RECOVERY_FAILED"
    fi
    exit "$rc"
}

menu_action_dispatch() {
    case "$1" in
        add)
            if [ "$2" = 5 ] && [ -z "$CF_ARCH" ]; then echo '[错误] 此架构暂不支持 cloudflared。' >&2; return 3; fi
            init_base || return 1
            if [ ! -x /usr/local/bin/onebox ]; then
                prepare_script_path "${BASH_SOURCE[0]}" && fetch_script "$ONEBOX_SELF" || return 1
            fi
            add_config "$2" ;;
        edit) require_config && menu_check_node_snapshot "$2" "$3" && modify_config "$2" "$3" "$4" ;;
        delete) require_config && menu_check_node_snapshot "$2" "$3" && del_config "$2" ;;
        cert)
            mkdir -p "$CONFIG_DIR" "$CERT_DIR" && chmod 700 "$CONFIG_DIR" "$CERT_DIR" || return 1
            if [ "$2" = self ]; then generate_self_cert; else apply_real_cert; fi ;;
        service) menu_service_control "$2" ;;
        update-kernel) menu_update_kernel "$2" ;;
        update-script)
            printf '[信息] 正在下载最新管理脚本…\n'
            if fetch_script; then
                printf '[完成] 管理脚本已更新，请重新运行 onebox。\n'
            else
                printf '[错误] 下载或校验管理脚本失败。\n' >&2
                return 1
            fi ;;
        bbr) ensure_deps sysctl modprobe && enable_bbr ;;
        outbound)
            CLI_STRATEGY="$2" CLI_DNS_SERVER="${3:-}"
            require_config && cli_outbound ;;
        uninstall) uninstall_all confirmed ;;
        *) return 2 ;;
    esac
}

cli_dispatch() {
    local version tag ip tags rc=0
    case "$CLI_COMMAND" in
        menu) menu ;;
        install)
            printf '%s\n' '免责声明：仅供学习与技术研究，请遵守适用法律法规，在获得授权的环境中使用；使用风险由使用者承担。'
            init_base || return 1
            fetch_script "$ONEBOX_SELF" || return 1
            printf '[完成] 已安装：/usr/local/bin/onebox；配置：/etc/onebox。\n' ;;
        add)
            printf '%s\n' '免责声明：仅供学习与技术研究，请遵守适用法律法规，在获得授权的环境中使用；使用风险由使用者承担。'
            if [ "$CLI_PROTOCOL_INDEX" = 5 ] && [ -z "$CF_ARCH" ]; then echo '[错误] 此架构暂不支持 cloudflared。' >&2; return 3; fi
            init_base || return 1
            fetch_script "$ONEBOX_SELF" || return 1
            add_config ;;
        status) cli_status ;;
        doctor) cli_doctor ;;
        logs) cli_logs ;;
        uninstall) uninstall_all ;;
        update-script) fetch_script && printf '[完成] 管理脚本已更新。\n' ;;
        bbr) ensure_deps sysctl modprobe || return 1; enable_bbr ;;
        cert)
            ensure_deps openssl || return 1
            mkdir -p "$CONFIG_DIR" "$CERT_DIR" && chmod 700 "$CONFIG_DIR" "$CERT_DIR" || return 1
            if [ "$CLI_CERT" = self ]; then generate_self_cert; else apply_real_cert; fi ;;
        *)
            require_config || return 1
            case "$CLI_COMMAND" in
                list)
                    local matched=0 ts_port="" ts_end="" ts_tag=""
                    if [ -n "$CLI_TAG" ]; then
                        if jq -e --arg tag "$CLI_TAG" '.inbounds[] | select(.tag == $tag)' "$CONFIG_FILE" >/dev/null; then matched=1; fi
                        if tsubasa_is_tag "$CLI_TAG"; then matched=1; fi
                        [ "$matched" = 1 ] || return 1
                    fi
                    jq -r --arg tag "$CLI_TAG" '.inbounds[] | select($tag == "" or .tag == $tag) | [.tag,.type,(.listen_port|tostring)] | @tsv' "$CONFIG_FILE"
                    if tsubasa_state_present; then
                        tsubasa_load_state || return 1
                        if [ -z "$CLI_TAG" ] || tsubasa_is_tag "$CLI_TAG"; then
                            ts_port=$(jq -r '.node.port' <<< "$TSUBASA_STATE") || return 1
                            ts_end=$(jq -r '.node.end_port' <<< "$TSUBASA_STATE") || return 1
                            ts_tag=$(jq -r '.node.tag' <<< "$TSUBASA_STATE") || return 1
                            [ "$ts_port" = "$ts_end" ] || ts_port="$ts_port-$ts_end"
                            printf '%s\ttsubasa\t%s\n' "$ts_tag" "$ts_port"
                        fi
                    fi ;;
                links)
                    local matched=0
                    if [ -n "$CLI_TAG" ]; then
                        if jq -e --arg tag "$CLI_TAG" '.inbounds[] | select(.tag == $tag)' "$CONFIG_FILE" >/dev/null; then matched=1; fi
                        if tsubasa_is_tag "$CLI_TAG"; then matched=1; fi
                        [ "$matched" = 1 ] || return 1
                    fi
                    ip=""
                    IP_LOOKUP_SKIPPED=0
                    if [ -z "$CLI_ADDRESS" ] && nodes_need_public_ip "$CLI_TAG"; then get_ip || :; ip=$GLOBAL_IP; fi
                    if [ "$IP_LOOKUP_SKIPPED" = 1 ]; then
                        printf '[提示] 进程额度不足，已跳过链接生成；请稍后重试，或用 --address 指定地址。\n' >&2
                        return 1
                    fi
                    tags=$(jq -r --arg tag "$CLI_TAG" '.inbounds[] | select($tag == "" or .tag == $tag) | .tag' "$CONFIG_FILE") || return 1
                    if tsubasa_state_present; then
                        if [ -z "$CLI_TAG" ] || tsubasa_is_tag "$CLI_TAG"; then
                            tags="${tags:+${tags}$'\n'}${CLI_TAG:-$(tsubasa_state_tag)}"
                        fi
                    fi
                    if [ -n "$tags" ]; then
                        while IFS= read -r tag; do
                            if [ "$CLI_LINK_FORMAT" = uri ]; then
                                if tsubasa_is_tag "$tag"; then build_tsubasa_link "$tag" "${CLI_ADDRESS:-$ip}" || rc=1
                                else build_share_url "$tag" "$ip" || rc=1; fi
                            elif tsubasa_is_tag "$tag"; then
                                printf '[错误] Tsubasa 仅支持 tsubasa:// URI；请用 yamabiko 导入。\n' >&2
                                rc=1
                            else build_hy2_client_config "$tag" "$ip" "$CLI_LINK_FORMAT" || rc=1; fi
                        done <<< "$tags"
                    fi
                    return "$rc" ;;
                delete) del_config ;;
                hopping) ensure_deps ss || return 1; hopping_configure "$CLI_TAG" "$CLI_HOP_PORTS" "$CLI_HOP_INTERVAL" ;;
                check)
                    check_kernel_config "$CONFIG_FILE" || rc=1
                    if tsubasa_state_present; then
                        tsubasa_load_state || rc=1
                        if [ "$rc" = 0 ]; then tsubasa_validate_config "$TSUBASA_CONFIG_FILE" 127.0.0.1 || rc=1; fi
                    fi
                    return "$rc" ;;
                start) start_all_services ;;
                restart) restart_all_services ;;
                stop) stop_all_services ;;
                update)
                    ensure_deps curl wget tar gzip sha256sum || return 1
                    version="$CLI_VERSION"
                    [ "$version" != latest ] || version=$(get_latest_version)
                    [ -n "$version" ] || { echo '[错误] 无法取得最新版本；请指定 --version。' >&2; return 1; }
                    install_kernel "$version" restart ;;
                outbound) cli_outbound ;;
            esac ;;
    esac
}

main() {
    if [ "${1:-}" = kns ]; then
        shift
        kns_main "$@"
        return $?
    fi
    parse_cli "$@"
    if [ "$CLI_COMMAND" = help ]; then cli_help; return 0; fi
    detect_environment
    # Read-only inspection also works from a streamed script without fetching
    # another copy, creating a lock or bootstrapping missing dependencies.
    case "$CLI_COMMAND" in
        status|doctor|logs) cli_dispatch; return $? ;;
    esac
    case "$CLI_COMMAND" in
        install|add|hopping|delete|update|uninstall|cert|outbound|bbr|start|stop|restart|update-script)
            onebox_require_pid_headroom 8 "OneBox $CLI_COMMAND" || return 1 ;;
    esac
    trap cleanup_on_exit EXIT
    trap cleanup_on_interrupt INT
    trap 'exit 143' TERM
    if [ "$CLI_COMMAND" = menu ]; then
        trap 'exit 129' HUP
        cli_dispatch
        return $?
    fi
    prepare_script_path "${BASH_SOURCE[0]}" || return 1
    # util-linux flock closes its lock fd before exec so daemons cannot inherit it.
    if [ "${ONEBOX_LOCKED:-0}" != 1 ]; then
        prepare_operation_lock || return 1
        env ONEBOX_LOCKED=1 flock -n -E 75 -o /run/lock/onebox.lock bash "$ONEBOX_SELF" "$@"
        local rc=$?
        [ "$rc" != 75 ] || printf '[错误] 另一个 onebox 操作正在运行。\n' >&2
        return "$rc"
    fi
    cli_dispatch
}

# ONEBOX_ENTRYPOINT
if [ "${BASH_SOURCE[0]}" = "$0" ]; then main "$@"; fi
