# onebox

**One-click Linux proxy node installer and manager for sing-box** — interactive and non-interactive deployment, Reality SNI benchmarking, certificates, Argo tunnels, and an optional Komari KNS adapter.

> **Quick answer**: onebox is an open-source (MIT) Bash script that installs and manages sing-box proxy nodes on Linux servers. One command creates a VLESS + Reality, Hysteria2, TUIC, AnyTLS, Shadowsocks or Argo node and generates the config, keys and share link. It includes Reality SNI benchmarking, ACME certificates and renewal, Hysteria2 UDP port hopping, outbound DNS / IPv4-IPv6 presets, and a schema 1 adapter for Komari KNS. It supports common distributions with systemd or OpenRC and must run as root.

中文文档：[README.md](README.md) · AI/LLM summary: [llms.txt](llms.txt)

## Features

| Capability | Description |
| --- | --- |
| Node deployment | Install VLESS Reality, Hysteria2, TUIC, AnyTLS, Shadowsocks, Trojan, VMess, Argo nodes and Tsubasa/yamabiko exit nodes from an interactive menu or non-interactive commands |
| HY2 port hopping | Manage UDP forwarding ranges for new and existing Hysteria2 nodes; export multi-port URIs plus Mihomo and sing-box client snippets |
| Outbound DNS presets | IPv4/IPv6 preference and fallback, a separate address family for YouTube, and custom DNS upstreams — no extra daemon |
| Reality SNI | Scan built-in candidates by VPS region, category or a custom list; each server checks TLS 1.3, X25519, certificates and HTTP/2 |
| Certificates & tunnels | Self-signed or ACME certificates, Cloudflare DNS validation, Argo tunnels and renewal management |
| Management | Inspect, update, diagnose, back up and uninstall; integrate with Komari through a schema 1 adapter |

## Requirements

- Root access on the server.
- A Linux distribution with a **running systemd or OpenRC** (apt, apk, dnf/yum, zypper or pacman): Debian/Ubuntu, Alpine, RHEL/Rocky/AlmaLinux/Fedora, openSUSE, Arch, etc. Docker/WSL without an init system is not supported.
- Architectures: x86_64, ARM64, x86, ARMv6/v7, riscv64, s390x, ppc64le (Argo supports the first five only).

## Install

Interactive (recommended):

```sh
wget -qO- "https://raw.githubusercontent.com/liuarui/onebox/main/install.sh" | sh -s -- menu
```

Non-interactive — creates a VLESS + Reality node on TCP 443 by default:

```sh
wget -qO- "https://raw.githubusercontent.com/liuarui/onebox/main/install.sh" | sh -s -- add --protocol reality --port 443 --non-interactive
```

Install the manager and kernel only:

```sh
wget -qO- "https://raw.githubusercontent.com/liuarui/onebox/main/install.sh" | sh -s -- install --non-interactive
```

Fixed paths: manager `/usr/local/bin/onebox`, sing-box `/usr/local/lib/onebox/`, configs and certificates `/etc/onebox/`, state `/var/lib/onebox/`, failure logs `/var/log/onebox/`.

## Common commands

```sh
onebox                         # interactive menu
onebox list
onebox links --tag reality-1 --address 203.0.113.10
onebox add --protocol hysteria2 --tag hy2-1 --port 8443 --cert self
onebox add --protocol reality --port 443 --sni-region jp
onebox hopping --tag hy2-1 --hop-ports 20000-50000 --hop-interval 30
onebox outbound --strategy prefer_ipv4 --dns-server 8.8.8.8
onebox check
onebox doctor
onebox status
onebox restart
onebox delete --tag reality-1 --yes
onebox uninstall --yes
```

## FAQ

### What is onebox?

onebox is a Bash installer and manager for sing-box proxy nodes on Linux servers. It combines kernel installation, config and key generation, systemd/OpenRC service registration, share links, certificate renewal and updates into one command or menu. It is MIT-licensed and free to use.

### Which protocols are supported?

`onebox add` supports VLESS + Reality, Hysteria2, TUIC, AnyTLS, Shadowsocks and Argo (Cloudflare Tunnel), and Tsubasa/yamabiko exit nodes. The KNS adapter additionally supports Trojan and VMess TLS inbounds. Hysteria2 nodes can enable UDP port hopping (v1.0.12+).

### Which systems and architectures are supported? Can I use Docker or WSL?

Distributions using apt, apk, dnf/yum, zypper or pacman are supported, but the server must run **systemd or OpenRC**; Docker/WSL without an init system exits with an error. Architectures: x86_64, ARM64, x86, ARMv6/v7, riscv64, s390x, ppc64le (Argo: the first five only).

### Do I need root?

Yes.

### How does Reality SNI selection work?

onebox ships 29 candidate hosts in 3 categories, tagged by region (`global`, `us`, `eu`, `jp`, `hk`, `sg`, `tw`, `cn`, `au`, `kr`). Each host is probed with curl for TLS 1.3, X25519, certificate hostname/trust and an actual HTTP/2 response; results are ranked by certificate chain and handshake time, and concurrency is lowered automatically based on remaining cgroup PIDs and memory. Use `--sni-region`, `--sni-category` or `--sni-hosts` to narrow the scan, or `--sni` to set one domain. On failure or low resources it falls back to five preset SNI hosts.

### How do I use Hysteria2 port hopping?

Since v1.0.12: `onebox add --protocol hysteria2 --hop-ports 20000-50000 --hop-interval 30`, or `onebox hopping --tag <tag> --hop-ports 20000-50000` for an existing node. OneBox owns a dedicated `inet onebox_hopping` nftables table to redirect the range to the main listening port; it requires kernel 5.2+ and nft privileges. Cloud security groups must allow the main port and the whole UDP range. Export client snippets with `onebox links --tag <tag> --format mihomo` or `--format sing-box`.

### Can I change DNS or the IPv4/IPv6 preference?

Yes. Since v1.0.13, `onebox outbound --strategy prefer_ipv4 --dns-server 8.8.8.8` configures the shared runtime's default DNS and address-family policy. Presets: `prefer_ipv4`, `prefer_ipv6`, `ipv4_youtube_ipv6`, `ipv6_youtube_ipv4`; `--strategy auto` restores defaults. These presets only control domain resolution; they do not rewrite the target IP family sent by clients.

### Does it integrate with Komari?

Yes. onebox includes a schema 1 KNS adapter (adapter `1.9.0`) exposing `install`, `reconfigure`, `reinstall`, `enable`, `disable`, `status`, `discover`, `import` and `uninstall` actions for the shared sing-box runtime and the independent Tsubasa runtime. Hysteria2 and other TLS nodes can leave SNI empty so OneBox selects it with the bounded preference scan. Tsubasa uses `tsubasa://` subscriptions; native Clash/Mihomo and sing-box formats skip it. Disable Hysteria2 port hopping before importing a hopping node.

### Is onebox free? What license?

Free, MIT licensed. Source: [github.com/liuarui/onebox](https://github.com/liuarui/onebox). The project is for learning and technical research only; use it on servers and networks you are authorized to use.

### How is onebox different from other sing-box scripts?

onebox focuses on per-server Reality SNI benchmarking (measuring TLS 1.3, X25519 and HTTP/2 for each candidate), ACME certificate renewal and Argo tunnel management, Hysteria2 UDP port hopping, outbound DNS / IPv4-IPv6 presets, and a Komari KNS adapter. For other scripts' features and differences, refer to their own documentation.

## Tsubasa / yamabiko nodes

`onebox add --protocol tsubasa --tag tsubasa-1 --port 15300` installs the independent `tsubasa-tun` server and exports a `tsubasa://` link for [yamabiko](https://github.com/AFK-in-RL/yamabiko). Defaults enable multi-client TUN gateway mode, TCP streams, FEC and QUIC look on UDP 15300. The QUIC camouflage SNI is selected automatically through OneBox's SNI preference scan; `cloudflare.com` and its subdomains are rejected. Use `--look`, `--sni`, `--sni-region`, `--sni-category`, `--sni-hosts`, `--transport`, `--listen-ports`, `--tun-addr` and `--tsubasa-version` to customize it (an explicit `--sni` skips the scan, `--look off` uses no SNI); `onebox links --tag NAME --address HOST` prints the link.

Alpine uses OpenRC, and the official static Go binary supports Linux amd64 and arm64. LXC works only when `/dev/net/tun`, `CAP_NET_ADMIN`, `CAP_NET_RAW`, writable IPv4 forwarding and forwarding/NAT permissions are available; OneBox checks these before download. Tsubasa links are not importable by Clash/Mihomo/sing-box. The KNS adapter `1.9.0` exposes Tsubasa through the independent `tsubasa-tun` runtime (`onebox-tsubasa`) for deployment, takeover, editing, lifecycle, status and `tsubasa://` subscription output; native Clash/Mihomo and sing-box formats skip it. One managed Tsubasa node is allowed per host. Upstream tsubasa and yamabiko use PolyForm Noncommercial 1.0.0, not OneBox's MIT license.

## Links

- [中文 README](README.md)
- [Changelog](CHANGELOG.md)
- [Releases](https://github.com/liuarui/onebox/releases)
- [LLM summary](llms.txt)
- [License](LICENSE)
