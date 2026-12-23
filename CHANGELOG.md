# Changelog

本文件记录 OneBox 的正式版本变更。

## [1.0.16] - 2026-12-23

- Extend the KNS adapter to schema 1 adapter `1.9.0` with a dedicated `tsubasa-tun` runtime and id `onebox-tsubasa`, including deployment, discovery, takeover, reconfigure/reinstall, enable/disable, status preview, uninstall and rollback.
- Report Tsubasa metadata without credentials during KNS discovery and return structured `tsubasa://` subscription fields plus owned resources on callbacks.
- Allow Hysteria2 and other TLS KNS nodes to omit SNI and resolve it through OneBox's bounded preference scan. Tsubasa QUIC SNI uses the same scan and rejects Cloudflare domains.
- Keep the existing shared sing-box runtime and add the independent Tsubasa service only for Tsubasa instances; no additional resident process is introduced beyond the selected Tsubasa server.

## [1.0.15] - 2026-12-23

- Select the Tsubasa QUIC camouflage SNI through OneBox's existing SNI preference scan instead of a fixed `www.cloudflare.com` default, reusing region/category/custom-host filters and resource-aware concurrency.
- Reject `cloudflare.com` and its subdomains for Tsubasa SNI values and candidates; explicit `--sni` still skips the scan, and `--look off` uses no SNI.
- Re-run the preference scan when changing the camouflage mode or SNI of an existing Tsubasa node, including nodes that stored the previous Cloudflare default.

## [1.0.14] - 2026-12-23

- Add managed Tsubasa server nodes for yamabiko clients through `onebox add --protocol tsubasa` and menu option 7, with `tsubasa://` link export, list/edit/delete, status/doctor, firewall and uninstall integration.
- Ship defaults for UDP 15300, multi-client TUN gateway, TCP streams, FEC and QUIC look; allow custom SNI, look mode, UDP/fake-TCP transport, native multi-port discovery (up to 64 ports), TUN CIDR and pinned release version.
- Download the official `tsubasa-tun` 310.34+ Linux amd64/arm64 release with SHA-256 verification, validate generated configuration with the upstream binary, and include Tsubasa state/config/service files in OneBox transaction rollback.
- Support Alpine OpenRC and capability-enabled LXC environments, with preflight checks for TUN, network administration, forwarding and NAT dependencies. Document upstream PolyForm Noncommercial licensing and standalone KNS boundaries.

## [1.0.13] - 2026-12-12

- Add five outbound presets: default, prefer IPv4, prefer IPv6, IPv4 with YouTube over IPv6, and the reverse split; retain the existing IPv4-only and IPv6-only choices.
- Configure a system DNS resolver or a custom UDP/53 IPv4/IPv6 upstream from the menu and `onebox outbound --dns-server` (Issue #4).
- Generate version-aware sing-box configuration, validate candidates before replacing the live file, and restore the original resolver settings when returning to default.
- Preserve existing routing precedence and use a built-in YouTube domain list with no additional daemon, firewall rules, or remote rule-set downloads. Document domain-target and network-family limits.

## [1.0.12] - 2026-11-20

- Add Hysteria2 UDP port hopping for new and existing standalone nodes through the menu and `onebox hopping` command (Issue #2).
- Own a dedicated nftables redirect table, reserve configured UDP ranges, and restore or clear rules with systemd/OpenRC service lifecycle. Preserve hopping settings through configuration rollback, port changes, renames, deletion, and uninstall.
- Export official multi-port share URIs and Mihomo/sing-box client configuration fragments with hopping intervals; retain existing single-port behavior when hopping is disabled.
- Explicitly reject KNS import/takeover of hopping nodes until its client and subscription schema can represent their ranges.

## [1.0.11] - 2026-11-20

- Open the interactive menu without taking the operation lock, so an idle menu cannot block KNS or ACME renewal.
- Lock each selected mutation until it completes or its configuration transaction rolls back. Report contention in the menu and leave inspection available.
- Recheck the selected node under the lock before editing or deleting it. Preserve the shared lock file during uninstall.

## [1.0.10] - 2026-11-18

- Replace the Microsoft `bing.com` default for self-signed TLS certificates with `www.python.org`, a non-Microsoft open-source endpoint that supports TLS 1.3, HTTP/2, and QUIC.
- Apply the shared self-signed SNI consistently to Hysteria2, TUIC, AnyTLS, share links, and KNS legacy discovery/import.
- Read the certificate CN when `SELF_DOMAIN` is missing instead of falling back to a guessed domain.
- Keep the Reality SNI catalog and KNS adapter schema unchanged.

## [1.0.9] - 2026-11-14

- Add Netnod and NLnet Labs as European infrastructure candidates, expanding the default SNI catalog from 27 to 29 hosts.
- Restrict this addition to independent civilian organizations; leave government, state research, public-university, and registry candidates out of the new batch.
- Reuse the existing European region filter and ranking; keep adapter schema 1 and version `1.8.0`.
- Review organization identity and DNS/IPv4 ASN snapshots only; leave TLS, HTTP/2, and Reality suitability to each VPS.

## [1.0.8] - 2026-11-14

- Rank selected-region candidates ahead of global fallback endpoints within the same certificate-chain tier.
- Keep global endpoints as lower-priority fallback candidates instead of competing with regional institutions by latency.
- Keep the 27-domain SNI catalog unchanged; no domains were added or restored.

## [1.0.7] - 2026-11-14

- Correct the affiliation-region labels for Waikato, NCKU, and NCU.
- Prioritize a selected region's institutional candidates within the same certificate-chain tier; keep global endpoints as lower-priority fallback.
- Add an explicit Taiwan region for NCKU and NCU instead of grouping Taiwan under Southeast Asia/Singapore.
- Keep the 27-domain catalog unchanged; no domains were added or restored.

## [1.0.6] - 2026-11-14

- Replace high-profile corporate SNI defaults with open-source, research-network, RIR/NIR, and regional university endpoints.
- Remove built-in candidates hosted by Cloudflare and prune finance, commerce, gaming, media, airline, automotive, and other high-association categories.
- Diversify fallback presets across Fastly, Bunny, and research or numbering-authority networks; every VPS still verifies TLS 1.3, X25519, certificate trust, and HTTP/2 at runtime.
- Document that DNS, CDN, and ASN observations are snapshots and are not permanent domain metadata.
- Clarify that less-associated domains reduce visible network overlap but cannot guarantee resistance to blocking or active probing; VPS IP reputation and traffic behavior still matter.
- Refresh the README with compact badges, navigation, a feature overview, and a deployment diagram.

## [1.0.5] - 2026-11-11

- Remove fixed RAM/swap preflight thresholds from maintenance, node, and dependency operations; report failures from the actual command.
- Keep PID headroom checks and RAM-based SNI concurrency adjustment.

## [1.0.4] - 2026-11-11

- Include available swap in maintenance preflight, constrained by visible cgroup v2 swap or cgroup v1 memory+swap limits.
- Lower ordinary OneBox node commands to a 32 MiB RAM+swap gate; keep 64 MiB for kernel upgrades and first-time dependency setup.
- Keep SNI worker sizing RAM-only so swap does not increase scan concurrency.

## [1.0.3] - 2026-11-11

- Lower KNS memory preflight thresholds for read-only discovery and routine node changes so small-memory LXC probes are less likely to be blocked.
- Keep a separate 64 MiB reserve for sing-box kernel upgrades and first-time dependency initialization.
- Include measured available memory and the operation threshold in KNS resource errors.

## [1.0.2] - 2026-11-11

- 默认根据 OneBox 当前公网出口 IP 所在地区优选 Reality SNI 候选。
- 同证书链等级内优先地区匹配项，再按连接耗时排序；全球通用候选作为备选。
- 交互菜单默认使用地区自动识别；可通过 `--sni-region` 或 `--sni` 手动指定。
- 地区查询不可用时回退扫描全部地区候选，不阻断安装。
- 在 README 中说明地区识别方式、回退行为及公网出口 IP 查询。
