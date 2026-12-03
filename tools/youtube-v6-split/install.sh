#!/usr/bin/env bash
set -Eeuo pipefail

# YouTube destinations prefer IPv6; all other IPv6 egress is blocked so apps
# fall back to IPv4. Requires root, dnsmasq+nftset, and network-admin rights
# inside this container. DNS over HTTPS/QUIC bypasses the DNS address sets.

readonly NAME="youtube-v6-split"
readonly TABLE="yt_v6_split"
readonly CONF_DIR="/etc/dnsmasq.d"
readonly DNS_CONF="${CONF_DIR}/${NAME}.conf"
readonly NFT_CONF="/etc/${NAME}.nft"
readonly RESOLV="/etc/resolv.conf"
readonly RESOLV_BACKUP="/etc/resolv.conf.${NAME}.bak"
readonly UNIT="/etc/systemd/system/${NAME}.service"
readonly OPENRC="/etc/init.d/${NAME}"

info() { printf '[%s] %s\n' "$NAME" "$*"; }
die() { printf '[%s] ERROR: %s\n' "$NAME" "$*" >&2; exit 1; }

require_root() { [[ ${EUID:-$(id -u)} -eq 0 ]] || die 'Run as root.'; }

check_os() {
  [[ -r /etc/os-release ]] || die 'Cannot identify the Linux distribution.'
  # shellcheck disable=SC1091
  . /etc/os-release
  case "${ID:-}" in
    debian|ubuntu) OS_FAMILY=debian ;;
    alpine) OS_FAMILY=alpine ;;
    *) die "Supported systems: Debian, Ubuntu, Alpine. Found: ${ID:-unknown}." ;;
  esac
}

check_ipv6() {
  command -v curl >/dev/null 2>&1 || die 'curl is required for the IPv4/IPv6 preflight.'
  curl -4fsS --connect-timeout 5 --max-time 8 https://api.ipify.org >/dev/null || die 'IPv4 egress is unavailable.'
  curl -6fsS --connect-timeout 5 --max-time 8 https://api64.ipify.org >/dev/null || die 'IPv6 egress is unavailable from this LXC.'
}

check_net_admin() {
  command -v nft >/dev/null 2>&1 || die 'nft is missing.'
  local probe="${TABLE}_probe"
  nft delete table inet "$probe" >/dev/null 2>&1 || true
  if ! nft -f - >/dev/null 2>&1 <<EOF
 table inet ${probe} {
   chain output {
     type filter hook output priority filter; policy accept;
   }
 }
EOF
  then
    die 'This LXC cannot create nftables output rules (network-admin capability is unavailable). Ask the provider to enable it for this LXC.'
  fi
  nft delete table inet "$probe" >/dev/null 2>&1 || die 'Could not remove the temporary nftables capability probe.'
}

install_packages() {
  case "$OS_FAMILY" in
    debian)
      export DEBIAN_FRONTEND=noninteractive
      apt-get update
      apt-get install -y dnsmasq nftables curl
      ;;
    alpine)
      apk add --no-cache dnsmasq nftables curl
      ;;
  esac
}

write_dns_config() {
  install -d -m 0755 "$CONF_DIR"
  cat >"$DNS_CONF" <<EOF
# Managed by ${NAME}. DNS upstreams use IPv4; YouTube DNS answers populate nftables sets.
port=53
listen-address=127.0.0.1
bind-interfaces
no-resolv
server=1.1.1.1
server=8.8.8.8
cache-size=1000
nftset=/youtube.com/4#inet#${TABLE}#yt4,6#inet#${TABLE}#yt6
nftset=/youtube-nocookie.com/4#inet#${TABLE}#yt4,6#inet#${TABLE}#yt6
nftset=/youtu.be/4#inet#${TABLE}#yt4,6#inet#${TABLE}#yt6
nftset=/ytimg.com/4#inet#${TABLE}#yt4,6#inet#${TABLE}#yt6
nftset=/googlevideo.com/4#inet#${TABLE}#yt4,6#inet#${TABLE}#yt6
nftset=/youtube.googleapis.com/4#inet#${TABLE}#yt4,6#inet#${TABLE}#yt6
nftset=/youtubei.googleapis.com/4#inet#${TABLE}#yt4,6#inet#${TABLE}#yt6
nftset=/youtubeembeddedplayer.googleapis.com/4#inet#${TABLE}#yt4,6#inet#${TABLE}#yt6
EOF
}

write_nft_config() {
  cat >"$NFT_CONF" <<EOF
table inet ${TABLE} {
  set yt4 {
    type ipv4_addr
    flags timeout
    timeout 6h
  }
  set yt6 {
    type ipv6_addr
    flags timeout
    timeout 6h
  }
  chain output {
    type filter hook output priority filter; policy accept;
    oifname "lo" accept
    ip6 daddr fe80::/10 accept
    ip6 daddr @yt6 accept
    meta l4proto ipv6-icmp accept
    meta nfproto ipv6 reject
    ip daddr @yt4 reject
  }
}
EOF
}

write_service() {
  if command -v systemctl >/dev/null 2>&1; then
    cat >"$UNIT" <<EOF
[Unit]
Description=YouTube IPv6 egress policy
After=network-online.target dnsmasq.service
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/sh -c 'nft list table inet ${TABLE} >/dev/null 2>&1 && nft delete table inet ${TABLE} || true; nft -f ${NFT_CONF}'
ExecStop=/bin/sh -c 'nft delete table inet ${TABLE} >/dev/null 2>&1 || true'

[Install]
WantedBy=multi-user.target
EOF
    systemctl daemon-reload
    systemctl enable --now "$NAME.service"
  elif command -v rc-update >/dev/null 2>&1; then
    cat >"$OPENRC" <<EOF
#!/sbin/openrc-run
description="YouTube IPv6 egress policy"
start() {
  ebegin "Loading YouTube IPv6 egress policy"
  nft list table inet ${TABLE} >/dev/null 2>&1 && nft delete table inet ${TABLE} || true
  nft -f ${NFT_CONF}
  eend \$?
}
stop() {
  ebegin "Removing YouTube IPv6 egress policy"
  nft delete table inet ${TABLE} >/dev/null 2>&1 || true
  eend 0
}
EOF
    chmod 0755 "$OPENRC"
    rc-update add "$NAME" default
    rc-service "$NAME" start
  else
    die 'No supported service manager found (systemd or OpenRC).'
  fi
}

start_dnsmasq() {
  if command -v systemctl >/dev/null 2>&1; then
    systemctl enable --now dnsmasq.service || die 'dnsmasq failed to start; port 53 may already be in use.'
  elif command -v rc-update >/dev/null 2>&1; then
    rc-update add dnsmasq default
    rc-service dnsmasq restart || die 'dnsmasq failed to start; port 53 may already be in use.'
  fi
}

install_policy() {
  require_root
  check_os
  install_packages
  check_ipv6
  check_net_admin
  [[ ! -L "$RESOLV" ]] || die "$RESOLV is a symlink managed by another resolver; refusing to replace it."
  [[ ! -e "$RESOLV_BACKUP" ]] || die "Backup already exists at $RESOLV_BACKUP; inspect or uninstall the existing setup first."
  command -v dnsmasq >/dev/null 2>&1 || die 'dnsmasq installation failed.'
  dnsmasq --version | grep -q 'nftset' || die 'This dnsmasq build lacks nftset support.'
  write_dns_config
  dnsmasq --test || die 'dnsmasq configuration check failed.'
  write_nft_config
  cp -a "$RESOLV" "$RESOLV_BACKUP"
  write_service
  start_dnsmasq
  printf 'nameserver 127.0.0.1\noptions timeout:2 attempts:2\n' >"$RESOLV"
  info 'Installed. Checking DNS and both egress families...'
  if command -v dig >/dev/null 2>&1; then
    dig +time=3 +tries=1 @127.0.0.1 youtube.com AAAA >/dev/null || die 'Local DNS check failed.'
  fi
  curl -4fsS --connect-timeout 5 --max-time 8 https://api.ipify.org >/dev/null || die 'IPv4 verification failed.'
  curl -6fsS --connect-timeout 5 --max-time 8 https://api64.ipify.org >/dev/null || die 'IPv6 verification failed.'
  info 'Active. YouTube IPv6 answers are allowed over IPv6; other IPv6 egress and known YouTube IPv4 destinations are rejected so applications fall back to IPv4.'
  info 'Applications using DoH/DoQ or hard-coded IPs can bypass the DNS domain sets.'
}

remove_policy() {
  require_root
  check_os
  if command -v systemctl >/dev/null 2>&1; then
    systemctl disable --now "$NAME.service" >/dev/null 2>&1 || true
    rm -f "$UNIT"
    systemctl daemon-reload
  elif command -v rc-update >/dev/null 2>&1; then
    rc-service "$NAME" stop >/dev/null 2>&1 || true
    rc-update del "$NAME" default >/dev/null 2>&1 || true
    rm -f "$OPENRC"
  fi
  command -v nft >/dev/null 2>&1 && nft delete table inet "$TABLE" >/dev/null 2>&1 || true
  rm -f "$DNS_CONF" "$NFT_CONF"
  if [[ -f "$RESOLV_BACKUP" ]]; then
    if [[ -f "$RESOLV" ]] && grep -qx 'nameserver 127.0.0.1' "$RESOLV"; then
      cp -a "$RESOLV_BACKUP" "$RESOLV"
      rm -f "$RESOLV_BACKUP"
    else
      info "Resolver changed since installation; preserved backup at $RESOLV_BACKUP for manual restore."
    fi
  fi
  if command -v systemctl >/dev/null 2>&1; then
    systemctl restart dnsmasq.service >/dev/null 2>&1 || true
  elif command -v rc-service >/dev/null 2>&1; then
    rc-service dnsmasq restart >/dev/null 2>&1 || true
  fi
  info 'Removed the policy. Installed packages were left in place.'
}

status_policy() {
  command -v nft >/dev/null 2>&1 && nft list table inet "$TABLE" || die 'Policy is not installed.'
}

case "${1:-install}" in
  install) install_policy ;;
  uninstall) remove_policy ;;
  status) status_policy ;;
  *) printf 'Usage: %s [install|uninstall|status]\n' "$0" >&2; exit 2 ;;
esac
