# onebox

**基于 sing-box 的 Linux 节点安装与管理脚本**，提供交互式和无交互部署、Reality SNI 自动筛选、证书与隧道管理，并可接入 Komari KNS。

> **速答**：onebox 是运行在 Linux VPS 上的 **sing-box 一键脚本**（MIT，免费）。一条命令部署 VLESS Reality、Hysteria2、TUIC、AnyTLS、Shadowsocks 或 Argo 节点，自动生成配置、密钥与分享链接；内置 Reality SNI 自动测速、ACME 证书与续期、Hysteria2 UDP 端口跳跃、出站 DNS / IPv4-IPv6 预设，并可通过 schema 1 适配器接入 Komari KNS。支持 systemd 与 OpenRC 的常见发行版，需要 root 运行。更多见 [常见问题](#faq)。

<div align="center">

<a href="https://github.com/liuarui/onebox/releases"><img alt="最新 Release" src="https://img.shields.io/github/v/release/liuarui/onebox?display_name=tag&sort=semver&style=flat-square"></a>
<a href="#notice"><img alt="Bash 4 及以上" src="https://img.shields.io/badge/Bash-4%2B-4EAA25?style=flat-square&logo=gnubash&logoColor=white"></a>
<a href="#notice"><img alt="Linux，systemd 或 OpenRC" src="https://img.shields.io/badge/Linux-systemd%20%7C%20OpenRC-333?style=flat-square&logo=linux&logoColor=white"></a>
<a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/License-MIT-0d9488?style=flat-square&logo=opensourceinitiative&logoColor=white"></a>
<a href="#kns-adapter"><img alt="KNS Adapter 1.9.0" src="https://img.shields.io/badge/KNS%20Adapter-1.9.0-6f42c1?style=flat-square"></a>

[🚀 安装](#quick-install) · [➕ 节点](#add-node) · [🧭 SNI](#reality-sni) · [🔐 证书](#certificates) · [☁️ Argo](#argo) · [🔌 KNS](#kns-adapter) · [🧰 管理](#management) · [❓ FAQ](#faq) · [🧹 卸载](#uninstall)

English: [README.en.md](README.en.md) · AI / LLM 摘要: [llms.txt](llms.txt)

</div>

## ✨ 功能概览

| 能力 | 说明 |
| --- | --- |
| 节点部署 | 交互式菜单或无交互命令安装 VLESS Reality、Hysteria2、TUIC、AnyTLS、Shadowsocks、Trojan、VMess、Argo 与 Tsubasa/Yamabiko 节点 |
| HY2 端口跳跃 | 为新旧 Hysteria2 节点管理 UDP 转发范围，导出多端口链接、Mihomo 和 sing-box 配置 |
| 出站分流与 DNS | IPv4/IPv6 优先回退、YouTube 独立地址族与自定义 DNS 上游，无额外常驻进程 |
| Reality SNI | 按 VPS 出口地区、分类或自定义列表扫描；每台机器独立验证 TLS 1.3、X25519、证书与 HTTP/2 |
| 证书与隧道 | 自签或 ACME 证书、Cloudflare DNS 验证、Argo 隧道及续期管理 |
| 集中管理 | 查看、更新、诊断、备份与卸载；通过 schema 1 适配器接入 KNS |

```mermaid
flowchart LR
  A[install.sh / onebox] --> B[Linux 与服务管理器]
  B --> C[安装 sing-box 与依赖]
  C --> D[生成节点配置]
  D --> E[systemd / OpenRC]
  E --> F[onebox 管理命令]
  D -. 可选 .-> G[KNS schema 1]
```

<a id="notice"></a>
## ⚖️ 免责声明与运行要求

本项目仅供学习与技术研究，请在获得授权的服务器和网络环境中使用。使用者应遵守所在地适用的法律法规，不得用于违法或未经授权的活动，并自行评估和承担使用产生的风险。本项目按 [LICENSE](LICENSE) 原样提供，不提供任何明示或默示担保；作者及贡献者在适用法律允许的范围内不对使用本项目造成的损失承担责任。

以 root 运行。指定命令后自动进入无交互模式，也可附加 `--non-interactive`（`-n`）。安装脚本会自动安装 Bash 和执行安装操作所需的依赖。`status`、`doctor`、`logs` 为只读查看，缺少所需工具时会提示，不会安装依赖。

支持使用 apt、apk、dnf/yum、zypper、pacman 的 Debian/Ubuntu、Alpine、RHEL/Rocky/AlmaLinux/Fedora、openSUSE、Arch 等常见 Linux。需要**正在运行的 systemd 或 OpenRC**；无 init 的 Docker/WSL、其他 init、未知包管理器或架构会报错退出。支持 x86_64、ARM64、x86、ARMv6/v7、riscv64、s390x、ppc64le；具体版本必须提供对应官方发行包，Argo 仅支持前五类架构。Alpine 优先使用官方 musl 包。

<a id="quick-install"></a>
## 🚀 交互式一键安装（推荐）

请用 root 登录。直接把 GitHub Raw 脚本交给 `sh` 执行：

```sh
wget -qO- "https://raw.githubusercontent.com/liuarui/onebox/main/install.sh" | sh -s -- menu
```

也可以使用 curl：

```sh
curl -fsSL "https://raw.githubusercontent.com/liuarui/onebox/main/install.sh" | sh -s -- menu
```

管道启动时，脚本会获取一份可执行的临时副本，再自动安装缺失的 Bash；交互菜单从终端读取输入。选择添加节点时才初始化程序和配置，并安装缺失的依赖和 `onebox` 管理命令。安装完成后直接执行 `onebox` 可再次打开菜单；无交互卸载使用 `onebox uninstall --yes`。

远程命令开始前必须已有能通过 HTTPS 证书校验访问 GitHub Raw 的 `wget` 或 `curl`；脚本尚未下载时无法替自己安装下载器。进入脚本后，缺少 Bash 和其他依赖会自动安装。

脚本地址：[GitHub Raw install.sh](https://raw.githubusercontent.com/liuarui/onebox/main/install.sh)。

<a id="downloaded-install"></a>
## 📦 已下载脚本的安装方式

```sh
# 打开交互安装菜单
sh install.sh menu
```

<a id="noninteractive-install"></a>
## ⚙️ 无交互安装

适合自动化部署。默认 VLESS + Reality、TCP 443，自动生成 UUID、Reality 密钥和分享链接；自动检测 SNI 时会按 OneBox 当前公网出口 IP 所在地区优先匹配候选，查询不可用时回退全部地区候选，失败时使用第一个预设：

无交互一键安装：

```sh
wget -qO- "https://raw.githubusercontent.com/liuarui/onebox/main/install.sh" | sh -s -- add --protocol reality --port 443 --non-interactive
```

443 已占用或已有同名节点时会报错退出。为兼容已有用法，省略所有参数运行 `install.sh` 仍执行上述默认无交互安装；交互安装请保留 `menu`。

```sh
# 下载后显式无交互创建节点
sh install.sh add --protocol reality --port 443 --non-interactive

# 只安装管理脚本和内核，不添加节点
sh install.sh install --non-interactive

# 指定 sing-box 版本；不指定则安装最新稳定版
sh install.sh install --version 1.14.3
```

固定位置：

| 内容 | 路径 |
| --- | --- |
| 管理命令 | `/usr/local/bin/onebox` |
| sing-box / 受管 cloudflared | `/usr/local/lib/onebox/` |
| 节点配置、证书、密钥 | `/etc/onebox/` |
| 续期工具及管理记录 | `/var/lib/onebox/` |
| 失败日志 | `/var/log/onebox/` |

安装完成后使用 `onebox <命令>`。再次直接执行 `onebox` 可进入交互菜单，其中包含卸载选项。

<a id="reality-sni"></a>
### 🧭 Reality SNI 选择与自动检测

交互式添加或修改 `VLESS-REALITY` 的 SNI 时，先进入自动优选流程。只有资源不足、缺少检测能力、网络检测失败等情况，才显示以下 5 个预设供编号选择，无需手输域名；回车选第 1 项，`0` 取消。回退选择只使用 Bash 内建命令，不测速、不创建检测进程，适合低配置机器。

| 编号 | 预设 SNI |
| --- | --- |
| 1 | `www.cesnet.cz` |
| 2 | `www.apache.org` |
| 3 | `www.surf.nl` |
| 4 | `www.php.net` |
| 5 | `www.nic.cz` |

自动优选支持快速检测、全部候选、分类多选、地区推荐或自定义域名/网址列表，也可调整次数、超时和并发。交互菜单默认使用地区自动识别；非交互模式默认通过 HTTPS 向 `ipwho.is` 查询 OneBox 当前公网出口 IP 所属国家，并匹配地区候选；同证书链等级内地区匹配项优先，全球通用站作为备选。查询不可用时扫描全部地区候选，不阻断安装。该查询会把 OneBox 出口 IP 发送给 `ipwho.is`；手动指定 SNI 时不查询。检测范围或结果菜单的 0 取消本次操作，不会触发预设回退。预设不代表已通过本机测速或 Reality 连接验证，选择后仍需确认实际连接。

内置 **29 个候选、3 类分类、8 个地区标签**。域名、分类和地区集中维护在 `install.sh` 的 `reality_sni_catalog()`，运行时无需下载或执行外部检测脚本。候选来自开源项目、科研教育网、RIR/NIR 和地区高校；已知由 Cloudflare 承载的站点不进入内置列表。DNS、CDN 和 ASN 归属会变化，列表只提供运行时探测的种子，不能保证某个域名永远属于同一网络。自定义列表和显式指定的 Reality SNI 仍排除 `apple.com`、`icloud.com`、`mzstatic.com` 及其子域名。

本次补充的欧洲候选为 `www.netnod.se` 和 `www.nlnetlabs.nl`，均归入 `cloud / eu`，直接进入默认候选列表。组织归属参考 [Netnod 官方介绍](https://www.netnod.se/about/Netnod)和 [NLnet Labs 官方介绍](https://nlnetlabs.nl/about/)。新增项按独立民间组织筛选，政府部门、国家研究机构、公立高校及注册管理机构未纳入本次补充。2026-11-14 的 DNS/IPv4 ASN 核对分别指向 Netnod AS8674 和 Hetzner AS24940；没有据本地 TLS/Reality 握手结果判定可用性，仍由各 VPS 在运行时检测。

优先选择冷门机构是为了减少域名与大厂 ASN、公共 CDN 或高关注度站点之间稳定可见的关联，并不能证明某个 SNI 不会被审查。Reality 客户端实际连接的是 VPS IP；抗主动探测效果还取决于该 IP 的信誉与历史、端口和流量形态、并发量、证书响应以及服务端 TLS/HTTP 行为。不要在多个 VPS 或公开订阅中复用同一套显眼指纹，也不要仅凭域名归属判断安全性；应在各自的 VPS 和客户端网络中验证实际连接与稳定性。

| 分类键 | 分类 | 数量 |
| --- | --- | --- |
| `cdn` | 开源 / 公共项目 | 5 |
| `cloud` | 开发者 / 科研基础设施 | 12 |
| `edu` | 大学 / 地区机构 | 12 |

快速检测取 `cdn,cloud`，共 17 个站点。地区键为 `global`（全球通用）、`us`（美国/北美）、`eu`（欧洲）、`jp`（日本）、`hk`（香港）、`sg`（东南亚/新加坡）、`tw`（台湾）、`cn`（中国大陆）、`au`（澳洲）、`kr`（韩国）。选择具体地区会同时扫描该地区机构与全球通用站；本地区候选排在最前，全球通用站排在地区机构之后作为回退。`global` 只测全球通用站，显式 `all` 不限制地区。地区标签按机构归属分类；自动识别根据 OneBox 出口 IP 国家映射候选地区，不会定位候选站点的 IP，也不保证候选站点实际落在该地区。

每站使用 curl 检查 TLS 1.3、X25519、证书主机名/信任及实际 HTTP/2（h2）响应，不再启动 `openssl s_client`。HTTP 状态码为 403 等不影响 TLS 筛选。需要 curl ≥ 7.73、OpenSSL ≥ 1.1.1 TLS 后端和 HTTP2 支持；缺失依赖会自动安装，现有 curl 功能不足则提示并回退到预设，也可通过系统软件源升级 curl 或显式指定 `--sni`。curl ≥ 7.88 时统计服务端提供的证书链长度；旧版标为链长度未知，排在已知链之后。

默认并发上限 8、单次请求超时 5 秒、每站 3 次取最小值；界面显示完成进度。脚本按当前 cgroup v1/v2 及可见父级的剩余 PID、内存额度和系统可用内存自动下调并发，显式 `--sni-jobs` 也是上限。PID 通常保留 4 个任务额度；仅剩 4–6 个额度时可串行检测，少于 4 个时停止扫描。内存预算额外保留 16 MiB，每个检测任务估算 24 MiB；不足以启动一个任务时，交互模式回到预设编号选择，无交互模式使用第一个预设并提示未经本机测速。这些是扫描预算估算，实际内存用量还受 TLS 库和其他服务影响。

每个任务由父进程独立计时，超过“次数 × 单次超时 + 3 秒”后终止整组进程，避免 TLS 客户端卡住时整批一直等待。中断扫描会清理检测任务及临时文件。其他进程仍可能同时消耗额度，容器隐藏的宿主机限制也无法完全预判。

通过检查的短链站点（不超过 3 层）优先；同证书链等级内按本地区机构、全球通用站的顺序排列，再按握手耗时排序。全球通用站作为低于本地区机构的回退候选，不会被延迟排序提前。耗时使用 `curl time_appconnect`，包含 DNS、TCP 和 TLS，不是纯 TLS 用时。自动推荐要求目标能返回 HTTP/2 响应，只有 TLS 握手成功而 HTTP 请求异常的站点不会入选。自动检测是 TLS 条件筛选，不能替代真实客户端的 Reality 连接验证；结果只代表服务器当前网络。

无交互模式省略 `SNI` 时自动检测与出口地区匹配的机构和全球通用站，并选择排名第一的站点，不等待输入；`ipwho.is` 查询失败时检测全部地区候选。检测失败或资源不足时自动使用第一个预设 `www.cesnet.cz`，并提示未经本机测速。显式指定 `SNI` 可跳过自动检测；显式指定 `--sni-region all` 可扫描全部地区。

```sh
# 日本地区站点＋全球通用站，自动选择第一名
onebox add --protocol reality --port 443 --sni-region jp

# 只测开源项目和科研基础设施；可与地区取交集
onebox add --protocol reality --port 443 --sni-category cdn,cloud --sni-region sg

# 用自定义列表替代内置候选，自动规范化网址、去重
onebox add --protocol reality --port 443 \
  --sni-hosts 'https://www.cesnet.cz/ www.sinet.ad.jp,www.ethz.ch' \
  --sni-jobs 4 --sni-samples 3 --sni-timeout 5
```

自动检测参数只适用于 `add --protocol reality`。省略 `--sni-region` 时按 OneBox 出口 IP 自动识别；显式 `--sni-region all` 扫描全部地区，其他地区键扫描该地区机构与全球通用站，并优先地区机构。`--sni-category` 默认 `all`，可与地区组合。`--sni-hosts` 支持 1–256 个域名或 HTTP(S) 网址，以空格或逗号分隔，替换内置列表，不与地区/分类筛选混用；仅探测 HTTPS 443。`--sni-jobs` 为并发上限，范围 `1–16`，`--sni-samples` 范围 `1–5`，`--sni-timeout` 范围 `1–15` 秒。显式传入 `--sni` 优先，跳过所有检测步骤。

<a id="add-node"></a>
## ➕ 添加节点

以下命令一次添加一个节点，完成后退出。`add` 也会自动安装内核、依赖和固定入口。已有同名节点或端口冲突时返回失败。

```sh
onebox add --protocol reality --tag reality-1 --port 443
onebox add --protocol hysteria2 --tag hy2-1 --port 8443 --cert self
onebox add --protocol tuic --tag tuic-1 --port 9443 --cert self
onebox add --protocol anytls --tag anytls-1 --port 10443 --cert self
onebox add --protocol shadowsocks --tag ss-1 --port 11443 --method aes-128-gcm
onebox add --protocol tsubasa --tag tsubasa-1 --port 15300
```

可选参数：

| 参数 | 用途 / 默认值 |
| --- | --- |
| `--tag NAME` | 节点名称，仅字母、数字、短横线、下划线；省略则按协议和主机名生成 |
| `--port PORT` | 监听端口；省略则随机选择空闲端口 |
| `--uuid UUID` | Reality、TUIC、Argo 的 UUID；省略则随机生成 |
| `--password-file PATH` | 从单行文件读取密码；也支持 `SB_PASSWORD` 环境变量和 `--password VALUE` |
| `--cert self\|real` | Hysteria2/TUIC/AnyTLS 使用的证书；默认 `self` |
| `--sni DOMAIN` | 指定 Reality 伪装域名或自签证书 SNI；Reality 无交互省略时检测选第一名，失败使用第一个预设；新自签证书域名默认 `www.python.org`（非微软） |
| `--address HOST_OR_IP` | 分享链接中的服务器地址；省略则查询公网 IP，IPv6 不加方括号 |
| `--firewall auto\|skip` | 默认 `auto`，使用已有 ufw/firewalld/iptables 放行；`skip` 跳过 |
| `--version VERSION` | 内核未安装时选择的版本；已有内核用 `update` 更新 |
| `--hop-ports START-END` | 仅 Hysteria2，启用连续 UDP 跳跃范围；省略则保持单端口 |
| `--hop-interval SECONDS` | 客户端跳跃间隔，默认 `30` 秒，范围 `5–3600`；配合 `--hop-ports` |

未指定密码时随机生成。密码文件建议 `chmod 600`；文件内容和环境变量不会作为 shell 代码执行。创建成功会输出节点凭据及链接，请妥善保存输出。自签证书需要客户端允许不验证证书。

Shadowsocks 支持 `aes-128-gcm`、`aes-256-gcm`、`chacha20-ietf-poly1305`、`2022-blake3-aes-128-gcm`、`2022-blake3-aes-256-gcm`、`2022-blake3-chacha20-poly1305`。2022 方法不指定密码时自动生成所需长度的 Base64 密钥。

自动放行仅处理本机已识别的防火墙，云安全组需要自行配置；裸 iptables 未配置持久化时，新增规则仅在当前运行期生效。firewalld 新规则会分别写入并核验永久与运行时状态，不会全局 reload；已有永久规则会补齐当前放行，已有临时规则则复用并提示自行持久化，卸载时保留这些已有规则。

新增规则会在变更前登记，部分放行失败时仍保留清理记录。iptables/ufw 查询异常或无法确认受管规则已消失时，清理返回失败并保留记录，处理后可重试。

### 🪶 Tsubasa / Yamabiko

`add --protocol tsubasa` 使用独立的 `tsubasa-tun` 服务端，并生成 `tsubasa://` 链接供 [Yamabiko 客户端](https://github.com/AFK-in-RL/yamabiko)导入。它不是 sing-box 协议，也不能作为 Clash、Mihomo 或 sing-box 节点导入。

默认配置适合直接开箱使用：UDP `15300`、最多 64 个客户端的共享密码、TUN 网关、TCP streams、FEC、QUIC 握手伪装域名自动优选，TUN 网段 `10.9.0.1/24`。系统只增加一个由 OneBox 管理的 `tsubasa-tun` 进程，不创建 dnsmasq 等额外常驻服务。

```sh
# 默认一键部署
onebox add --protocol tsubasa --tag tsubasa-1 --port 15300

# 自定义端口范围、伪装与传输
onebox add --protocol tsubasa --tag tsubasa-1 --port 15300 \
  --listen-ports 15300-15307 --look quic \
  --sni-region jp --transport auto \
  --tun-addr 10.9.0.1/24 --tsubasa-version 310.34

# 导入 yamabiko 的正式链接
onebox links --tag tsubasa-1 --address node.example.com

# 查看、修改和删除
onebox list
onebox delete --tag tsubasa-1 --yes
```

菜单路径为「添加节点 → 7) Tsubasa (Yamabiko)」。「更改节点」可修改连接密码、主端口、节点名、伪装模式、QUIC SNI、`udp|auto` 传输、监听端口范围和 TUN 网段；「删除节点」会同时停止并移除服务、防火墙记录和 OneBox 状态。

自定义参数：

| 参数 | 默认 | 说明 |
| --- | --- | --- |
| `--port` | `15300` | 主 UDP 端口 |
| `--listen-ports START-END` | 主端口 | 原生多端口寻路，必须以主端口为起点，最多 64 个端口；客户端自动发现，不使用 nft 重定向 |
| `--look` | `quic` | `quic` 或 `off`；关闭后使用密钥混淆 |
| `--sni` | 自动优选 | 仅 QUIC 模式使用；显式指定会跳过检测 |
| `--transport` | `udp` | `auto` 同时监听 UDP 与 fake-TCP，客户端可自动回退 |
| `--tun-addr` | `10.9.0.1/24` | IPv4 TUN 网段；可附加 IPv6 第二网段，如 `10.9.2.1/24,fd09::1/64` |
| `--tsubasa-version` | `310.34` | 最低 `310.34`，也可用 `latest` |

QUIC 伪装复用 OneBox 的 SNI 优选：省略 `--sni` 时按出口 IP 地区扫描候选，短证书链优先、同组按耗时排名，失败时回退到预设列表。可用 `--sni-region`、`--sni-category`、`--sni-hosts`、`--sni-jobs`、`--sni-samples`、`--sni-timeout` 调整，含义与 Reality 相同；`--look off` 不使用 SNI。`cloudflare.com` 及其子域名被拒绝，不使用 `www.cloudflare.com` 伪装。旧版本保存过 Cloudflare SNI 的节点，在「更改节点」中重新选择伪装域名时会自动重新优选。

默认固定 `310.34`，因为 OneBox 使用该版本起正式提供的 `tsubasa-tun -link` 生成链接。服务端监听端口范围由客户端自动寻路；不要手工添加附件旧脚本里的非标准 `hop=` 查询参数。Yamabiko 的正式流程是导入 `tsubasa://` 链接或订阅，并在启动日志中确认出现 `the exit takes streams`。

**Alpine 与 LXC 边界**

- Alpine 使用 OpenRC 路径，官方 `tsubasa-tun` Linux 发行物是静态 Go 二进制；OneBox 会按需安装 `iproute2`、`sysctl` 和 `iptables`（已有 `nft` 时也可使用）。架构仅支持 `amd64` 与 `arm64`。
- Tsubasa VPN 模式必须创建 TUN。LXC 需要把 `/dev/net/tun` 映射进容器，并允许 `CAP_NET_ADMIN`、`CAP_NET_RAW`、写入 `/proc/sys/net/ipv4/ip_forward` 以及设置转发/NAT。具备这些权限的特权或已配置 LXC 可以运行；普通无特权 LXC、只读 `/proc/sys` 或被 device cgroup 拦截的容器会在下载前失败并说明缺失项。
- `onebox doctor` 会检查 Tsubasa 二进制、配置解析、`/dev/net/tun`、服务监听和 `tsub0`。`onebox status` 只报告服务状态；容器宿主侧的安全组、上游路由和云防火墙仍需放行所选 UDP 端口/范围。
- 共享链接当前按 OneBox 多客户端模式自动分配 IPv4 TUN 地址。选择双栈服务端地址时，310.34 的共享链接仍只携带 IPv4 自动分配信息；IPv6 客户端配置需在 yamabiko 中按其上游文档配置 `tun-addr`。

> **上游许可证**：`tsubasa` 与 `yamabiko` 采用 PolyForm Noncommercial License 1.0.0，不是 OneBox 的 MIT 许可证，也不能据此视为可商用。OneBox 只从 AFK-in-RL/tsubasa 官方 GitHub Release 下载经 SHA-256 校验的二进制；使用者需要自行遵守上游许可。Tsubasa 当前仍是自定义握手，未经独立安全审计，应按上游文档将其视为私密链路保护工具。

此节点独立于 sing-box。KNS 适配器 `1.9.0` 使用独立 Runtime `onebox-tsubasa` 接入 Tsubasa：支持在 KNS 中部署、扫描并接管已有节点、修改/重装、启停、状态核查和卸载，并可在订阅中以原始 `tsubasa://` 或 yamabiko 专属格式发布。每台机器只能运行一个 Tsubasa 节点；Clash/Mihomo 和 sing-box 原生格式不能表示 Tsubasa，会跳过它并保留计数。KNS 无需新增常驻进程，Tsubasa 服务仍是唯一的独立进程。

### 🔀 Hysteria2 端口跳跃

从 `v1.0.12` 起，添加 Hysteria2 时可以填写连续 UDP 跳跃范围。已有节点先执行 `onebox update-script`，再进入 `onebox` →「更改节点」→ 选择 Hysteria2 →「设置 / 关闭端口跳跃」。填写 `20000-50000` 启用，填写 `off` 关闭。菜单使用 30 秒客户端跳跃间隔；命令行可以调整。

```sh
# 添加带跳跃的新节点，主监听端口须在跳跃范围之外
onebox add --protocol hysteria2 --tag hy2-1 --port 443 --cert self \
  --hop-ports 20000-50000 --hop-interval 30

# 为已有节点启用或修改跳跃范围，无需重建密码或证书
onebox hopping --tag hy2-1 --hop-ports 20000-50000 --hop-interval 30

# 导出客户端配置片段；可用 --address 指定公网连接地址
onebox links --tag hy2-1 --format mihomo
onebox links --tag hy2-1 --format sing-box

# 恢复单端口连接，保留原节点
onebox hopping --tag hy2-1 --hop-ports off
```

sing-box 服务端仍监听原来的单个 UDP 端口；OneBox 使用专属 `inet onebox_hopping` nftables 表，将跳跃范围内发往本机的 UDP 包转到该端口。需要支持 **inet NAT 的 Linux 内核（5.2+）**、`nft` 和管理防火墙的权限；启用时会安装缺失的 nftables 工具。受限 LXC 若没有这些权限会报错并恢复原配置。范围不能包含主监听端口、其他 UDP 监听端口或其他节点的跳跃范围；启用后请将该范围留给此节点使用。支持通配监听 `::`、`0.0.0.0`，仅 IPv4 的监听不会创建 IPv6 转发。

本机防火墙仍需允许**主监听端口**；**云安全组和上游防火墙需允许主端口及整个跳跃范围的 UDP 入站**。NAT 规则不会绕过其他防火墙链，也不会接管经过本机转发的远程流量。复杂的自定义 NAT 或上游端口映射可能需要额外配置。systemd / OpenRC 启动服务时恢复规则，停止服务时清理规则；更改监听端口、重命名、删除节点和卸载会同步处理。手动全局重载 nftables 并清空规则后，执行 `onebox restart` 恢复；请保留现有的其他防火墙配置。

默认 `onebox links` 为跳跃节点生成[官方多端口 URI](https://v2.hysteria.network/docs/developers/URI-Scheme/)，端口部分例如 `443,20000-50000`。部分客户端的 URI 导入不支持多端口时，请使用 `--format mihomo` 或 `--format sing-box` 的配置片段。Mihomo 输出 `ports`、`hop-interval`；sing-box **1.11.0+** 输出 `server_ports`、`hop_interval`，其中范围使用冒号。输出为 JSON（亦是有效 YAML），将 `proxies` / `outbounds` 中的节点合并进客户端现有配置。官方 URI 不携带跳跃间隔，导入后请在客户端设置；默认 30 秒。关闭跳跃后需重新获取并更新客户端配置。导出内容包含节点凭据，请妥善保管。

当前 KNS 的订阅和节点接口只支持单端口 HY2。开启跳跃的节点在发现结果中标为 `port_hopping_requires_onebox`，不能导入或接管；KNS 已管理的节点也不能通过此入口开启跳跃。需要交给 KNS 时，先在 OneBox 关闭跳跃，再扫描导入。

<a id="certificates"></a>
## 🔐 证书

Cloudflare DNS 验证，API Token 需具备目标区域的 DNS 编辑权限及区域读取权限：

```sh
# /root/cf-token 是仅 root 可读的单行 Token 文件
onebox add --protocol hysteria2 --tag hy2-real --port 8443 \
  --cert real --domain node.example.com --cf-token-file /root/cf-token

# 单独申请或更新共享真实证书
onebox cert --cert real --domain node.example.com --cf-token-file /root/cf-token
```

也可通过 `CF_Token`，或 `CF_Key` + `CF_Email` 环境变量提供凭据；使用 sudo 时需自行传递所需变量。默认验证方式为 `dns`。

HTTP-01 验证要求域名解析正确、公网 80/TCP 长期可达且验证时端口空闲：

```sh
onebox cert --cert real --domain node.example.com --validation http --http01-ready
```

自签证书单独生成：

```sh
onebox cert --cert self --sni www.python.org
```

自签证书域名默认使用 `www.python.org`，不再使用微软的 `bing.com`。该域名只作为证书 CN 和客户端 SNI 伪装，客户端仍需允许不验证证书；Hysteria2、TUIC、AnyTLS 共用同一份自签证书，因此修改默认值会同时影响这些协议，KNS 发现和导入旧自签节点时也会优先读取证书 CN 而不是猜测域名。需要更换时可改用 `www.kernel.org`、`www.cesnet.cz`、`www.apache.org`、`www.surf.nl` 等已支持 TLS 1.3 和 HTTP/2 的非微软站点；已有自签证书会沿用当前域名，除非重新生成。

同类节点共用一份真实/自签证书。已有证书与 `add` 指定的域名不匹配时会报错；应先确认已有节点的影响，再用 `cert` 更新共享证书。真实证书申请或复用时会安装并检查专属 cron 续期任务；该任务与管理操作共用锁，避免同时修改证书。更换域名后，旧域名中仍指向共享证书文件的续期记录会停用，失败时恢复原记录。续期数据保存在 onebox 专属目录。

<a id="argo"></a>
## ☁️ Argo

```sh
onebox add --protocol argo --tag argo-1 --port 18080 \
  --domain tunnel.example.com \
  --tunnel-token-file /root/tunnel-token
```

本模式使用 Cloudflare 后台管理的 Tunnel，需要**完整的连接器 Token**：从该隧道的安装连接器命令中复制 Token 本身。UUID 形式的 Tunnel ID、VLESS 用户 UUID、Cloudflare API Token 都不能替代它；只有 Tunnel ID 不足以认证。当前不支持本地管理隧道的 credentials JSON 模式。Token 文件为仅 root 可读的单行文件，也可使用 `SB_TUNNEL_TOKEN` 环境变量，勿公开分享。

在 Cloudflare Tunnel 后台为这条隧道添加 Published application/Public Hostname：

| 设置 | 本例的值 |
| --- | --- |
| 公共域名 | `tunnel.example.com`，必须与 `--domain` 一致 |
| Service 类型 | `HTTP` |
| Service URL | `127.0.0.1:18080`，完整地址为 `http://127.0.0.1:18080` |

本地入口仅监听 `127.0.0.1`，WebSocket 路径为 `/argo`。不要将目标填为 HTTPS、443 或其他端口；避免用 `localhost` 指向 IPv6 `::1`。Token 只用于连接已配置的隧道，脚本不会自动创建云端域名映射。使用 Cloudflare 后台创建映射时，还需确认对应 DNS 路由已生成，并允许 WebSocket，避免 Access 登录验证或挑战页拦截客户端。

客户端默认直接连接自己的隧道域名；确认正常后，可通过 `--edge HOST_OR_IP` 指定优选地址，Host/SNI 仍为隧道域名。服务 Token 单独以 `600` 权限保存。使用已有 cloudflared 时需支持 `--token-file`（2025.4.0+）。新建时会等待本机 `/ready` 确认连接到 Cloudflare；这不等于云端域名、origin 映射和客户端全部正常。

不通时先执行 `onebox doctor` 和 `onebox logs --tag argo-1`（systemd）：`1033` 优先检查连接器是否健康及 DNS 是否指向正确隧道；Tunnel 的 `502 / Unable to reach the origin service` 优先检查本机 sing-box、HTTP 协议和 `127.0.0.1:18080` 映射。Cloudflare 的说明见[运行参数](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/configure-tunnels/run-parameters/#token-file)与[故障排查](https://developers.cloudflare.com/tunnel/troubleshooting/)。

删除 Argo 节点时会备份隧道服务、受管 Token 及启用/运行状态；删除失败或中断时随节点配置一起恢复，恢复失败则保留事务备份并报错。

<a id="kns-adapter"></a>
## 🔌 Komari KNS 适配器

`onebox kns` schema 1 适配器版本为 `1.9.0`，支持历史节点只读发现、只读凭据导入、显式接管，以及 KNS 节点安装/状态/启停/重装/重配置/卸载和 Runtime 维护。`discover` 只返回 tag、协议、监听和可导入性，不返回凭据；`import`/`claim` 支持 sing-box 旧节点与独立 Tsubasa 节点。Tsubasa 使用 `tsubasa-tun` Runtime 和 `onebox-tsubasa` 实例标识：部署、扫描、接管、修改、重装、启停、状态预览与卸载均通过其独立状态/配置文件完成；每台机器只允许一个 Tsubasa 节点，`install`/`claim`/`reconfigure` 失败会恢复原服务、配置、密钥和清单。只读 `status` 返回资源归属、端口范围和卸载预览。sing-box 部分继续支持单用户 VLESS Reality、Hysteria2、TUIC、AnyTLS 和 Shadowsocks；VLESS WS/Argo、多用户节点和不完整配置会显示为暂不支持。TLS 协议（包括 Hysteria2 和 Tsubasa QUIC）省略 SNI 时，OneBox 会复用有界 SNI 优选并把最终域名写入回调；Tsubasa 禁止 Cloudflare 域名。停用或卸载仅在共享配置不再引用对应端口/协议时清理防火墙规则。回调包含协议凭据和 TLS 参数（包括 ALPN）。

小内存或低 PID 限额 LXC 会优先走串行路径：Reality 自动检测按可见 cgroup PID/内存余量调低并发；旧节点发现批量读取端口元数据，避免每个 inbound 单独启动 jq；证书域名优先使用 OneBox secrets/配置，缺失时最多启动一个 openssl 进程读取证书 CN，不再启动多进程管道。内存不设固定 MiB 启动门槛，KNS/OneBox 操作直接执行，真实命令失败时返回实际错误；RAM 余量只用于调节 SNI 扫描并发，资源不足以扫描时 KNS 会回退到预设 SNI。PID 额度仍按操作预检：只读发现/列表至少 3 个可见 PID，旧节点导入至少 5 个，安装、配置变更、启停、接管、卸载、脚本/内核升级及初始化至少 8 个。Linux cgroup 的 `pids.current` 统计内核 task，包含线程，因此 20–30 的总额度还要扣除容器 init、Komari Agent、sing-box 和其他进程/线程。PID 余量是启动前采样，不是预留；其他系统进程仍可能抢占，隐藏的宿主机限制也无法探测。运行仍需要 Bash 4+、jq（导入还需 curl 与支持 `--close` 的 flock），并要求 systemd 或 OpenRC；在无 init 容器或依赖缺失且无法预装的环境中不保证可用。

```sh
onebox kns schema
onebox kns list
onebox kns discover
onebox kns status --instance-id vless-main
onebox kns runtime-status
onebox kns update-script --request-file /run/onebox/kns/requests/script-update.json
onebox kns update-kernel --request-file /run/onebox/kns/requests/kernel-update.json
onebox kns install --request-file /run/onebox/kns/requests/job-001.json
onebox kns import --request-file /run/onebox/kns/requests/import-001.json
onebox kns claim --request-file /run/onebox/kns/requests/claim-001.json
onebox kns reconfigure --request-file /run/onebox/kns/requests/job-002.json
onebox kns reinstall --request-file /run/onebox/kns/requests/job-003.json
onebox kns disable --request-file /run/onebox/kns/requests/job-004.json
onebox kns enable --request-file /run/onebox/kns/requests/job-005.json
onebox kns uninstall --request-file /run/onebox/kns/requests/job-006.json
```

节点变更与 Runtime 更新请求均使用 schema 1 JSON 文件。Runtime 更新请求的 `instance` 必须为 `null`，`update-script` 绑定 KNS 固定 SHA-256，`update-kernel` 只接受 `latest` 稳定版。请求目录只允许 root 写入；请求文件必须由 root 拥有、权限为 `0600` 或 `0400`、大小不超过 64 KiB，并在执行后删除。Komari 插件应通过安全文件传输下发请求，避免把节点凭据打印到 Agent 任务日志。

```sh
install -d -o root -g root -m 0700 /run/onebox/kns/requests
install -o root -g root -m 0600 /dev/null /run/onebox/kns/requests/job-001.json
```

```json
{
  "schema": 1,
  "jobId": "job-001",
  "machineUuid": "komari-uuid-001",
  "action": "install",
  "runtime": { "engine": "sing-box", "id": "onebox-main" },
  "instance": {
    "id": "vless-main",
    "protocol": "vless",
    "listenPort": 443,
    "transport": "tcp",
    "options": { "security": "reality", "sni": "www.example.com" }
  },
  "idempotencyKey": "komari-uuid-001:vless-main:install:v1",
  "report": {
    "callback": "https://monitor.example.com/api/kns/report",
    "oneTimeToken": "replace-with-at-least-32-random-characters"
  }
}
```

当前支持 VLESS + Reality（TCP）、Hysteria 2（UDP）、TUIC（UDP）、AnyTLS（TCP）、Trojan（TCP）、VMess（TCP）和 Shadowsocks（TCP + UDP）。VLESS 的 `options.security` 固定为 `reality`；需要 TLS 的其他协议须提供有效的 `options.sni`。Shadowsocks 可通过 `options.method` 指定加密方法。可选参数：`alpn`（1–8 个字符串）、`allowInsecure`（布尔）；VLESS 另支持 `flow`、`fingerprint`、`spiderX`、`handshakeServer`、`handshakePort`；Hysteria2 另支持 `upMbps`、`downMbps`、`obfs`、`obfsPassword`；VMess 另支持 `alterId`、`cipher`；TUIC 另支持 `congestionControl`、`udpRelayMode`。

可选的 `instance.listenAddress` 仅支持 `::`、`0.0.0.0`、`127.0.0.1` 或 `::1`，默认 `::`。它控制本机监听接口；订阅发布使用的公网域名或地址由 Komari 插件另行配置。

节点结果通过 `report.callback` HTTPS POST 回传，使用 `Authorization: Bearer <oneTimeToken>` 和 JSON 内容类型。回调返回任意 HTTP 2xx 即视为已接收；服务端应校验 schema、`jobId`、`machineUuid` 和一次性 Token，并拒绝重放。回调正文遵循 KNS schema，包含运行时、实例监听参数、协议凭据及受管资源；命令行标准输出只返回脱敏状态。节点配置变更在回调成功后提交，回调失败会尝试恢复配置与服务状态。管理脚本更新使用固定产物摘要，更新或回调失败时尝试恢复脚本并保留原权限；内核更新会在结束事务前核验目标版本和原服务状态，安装核验失败时恢复旧内核及配置。若内核已经核验成功但 HTTPS 回调失败，机器会保留更新后的内核并输出真实 Runtime 状态；KNS 应显示需核查，不能把它当作普通安装失败或自动再次升级。

`instance` 不包含公网 Endpoint。Komari 插件应自行解析机器 IPv4/IPv6、域名、NAT 端口和 DDNS，并在发布订阅时选择连接地址。TLS 协议会复用匹配 SNI 的 OneBox 真实证书；找不到匹配证书时会为该实例生成独立自签证书，客户端结果会标记 `allowInsecure: true`。部署前应通过 `onebox cert --cert real ...` 配置与 SNI 匹配的真实证书，或让订阅端明确处理自签证书。

安装后会尝试通过 OneBox 已支持的本机防火墙工具放行相应 TCP/UDP 端口，卸载时仅清理 OneBox 登记且不再被其他节点使用的规则。云厂商安全组仍需单独设置；本机没有受支持的防火墙工具或规则操作失败时会输出提示，节点配置仍会保留。

相同实例与配置的重复 `install` 幂等；`reinstall` 从已保存的实例配置恢复并保留凭据，不能借此修改实例参数。配置变化应使用 `reconfigure`；同协议重配置会尽量复用现有凭据。`enable` 和 `disable` 只修改指定 KNS inbound，保留登记文件与凭据；`uninstall` 可删除启用或已停用实例，且需要携带相同机器 UUID 并通过一次性回调确认实例已移除。`list` 和 `status` 不显示凭据；状态等级只反映本机服务和监听情况，不等同于真实代理握手验证。

<a id="management"></a>
## 🧰 查看、管理与更新

```sh
onebox list
onebox links
onebox links --tag reality-1 --address 203.0.113.10
onebox check
onebox status
onebox doctor
onebox logs                            # systemd 服务最近 80 行日志
onebox logs --lines 200
onebox logs --tag argo-1               # 已登记的 cloudflared 隧道
onebox logs --source install          # 最近安装步骤日志（执行中或失败保留）
onebox start
onebox stop
onebox restart
onebox delete --tag reality-1 --yes
onebox update
onebox update --version 1.14.3
onebox update-script
onebox outbound --strategy prefer_ipv4 --dns-server 8.8.8.8
onebox bbr                            # 内核不支持或外部配置冲突时返回失败
onebox --help
```

安装及更新会显示各阶段的开始、完成或失败状态；内核替换后会从固定安装路径验证能否运行，再报告安装完成。启动或重启后会等待最多 10 秒，确认主进程已监听配置所需的 TCP/UDP 端口。失败时会显示退出码、Bash 版本、系统架构及日志路径。

`update-script` 从本仓库的 `main` 分支下载。`install` 重复运行会保留现有节点；指定版本不会替换已安装内核，替换请使用 `update --version`。

### 出站分流与 DNS（v1.0.13）

运行 `onebox` →「其他管理」→「配置出站」可选择预设和 DNS，也可使用命令行。已有节点无需重装；设置修改共享 sing-box 运行时的 `direct` 出站及默认 DNS 解析。其他自定义出站若未单独指定解析器，其服务器域名也会继承该默认 DNS 与地址族策略；需要独立策略时请为该出站显式设置解析器。

| 配置 | `--strategy` | 行为 |
| --- | --- | --- |
| 默认配置 | `auto` | 不指定 DNS 时移除本功能的规则，恢复首次应用预设前的解析设置；没有恢复记录时清除 direct 的地址族策略 |
| 优先 v4 再走 v6 | `prefer_ipv4` | 解析双栈地址，连接优先 IPv4，内核按连接情况尝试 IPv6 |
| 优先 v6 再走 v4 | `prefer_ipv6` | 解析双栈地址，连接优先 IPv6，内核按连接情况尝试 IPv4 |
| 所有 v4，油管 v6 | `ipv4_youtube_ipv6` | 默认域名仅解析 IPv4，YouTube 域名仅解析 IPv6 |
| 所有 v6，油管 v4 | `ipv6_youtube_ipv4` | 默认域名仅解析 IPv6，YouTube 域名仅解析 IPv4 |

原有 `ipv4_only`、`ipv6_only` 继续支持。`only` 和混合预设不会在指定地址族不可用时自动改走另一族；机器必须具备相应出口。

```sh
onebox update-script
onebox outbound --strategy prefer_ipv4 --dns-server 8.8.8.8
onebox outbound --strategy prefer_ipv6 --dns-server 2606:4700:4700::1111
onebox outbound --strategy ipv4_youtube_ipv6 --dns-server local
onebox outbound --strategy ipv6_youtube_ipv4
onebox outbound --strategy auto
```

`--dns-server` 接受 `local`（系统 DNS）或单个 IPv4/IPv6 地址，指定 IP 时使用 UDP/53，IPv6 不加方括号；暂不支持 DoH/DoT URL、域名上游或自定义端口。非 `auto` 预设省略该参数时保留上次预设的 DNS，首次默认 `local`。`auto --dns-server IP` 表示使用指定 DNS 但不指定地址族；不带 DNS 的 `auto` 才恢复原设置。

内核 1.12 及以上生成新版 DNS 与 `domain_resolver`，旧版使用 `address` 与 `domain_strategy`。配置先经本机 `sing-box check` 校验，再按事务替换并重启；失败时使用已有事务恢复机制。恢复记录保存在权限为 `0600` 的 `.secrets`，请与 `config.json` 一起备份。应用预设后手工调整同一解析字段，再切回默认会以该恢复记录为准。

YouTube 使用内置域名列表，覆盖 `youtube.com`、`googlevideo.com`、`ytimg.com`、`youtu.be`、`yt.be`、`youtube-nocookie.com`、`youtubekids.com`、YouTube 专用 Google API 域名和 `yt3.googleusercontent.com`；不需要规则集下载、dnsmasq、nftables 或额外守护进程。地区域名和将来新增域名可能需要补充。

这些预设控制**域名解析**，不能将客户端传来的 IPv4/IPv6 目标 IP 转成另一族；YouTube 规则要求目标域名可见，客户端建议保留域名目标。不会自动开启嗅探或修改容器全局网络、`/etc/resolv.conf`。现有路由规则保留在 YouTube 规则之前，自定义出站和 `route.final` 保持其原有优先级，因此已有自定义规则可能覆盖这些预设；已有 `resolve` 规则或旧 inbound 的提前解析策略也可能使出站直接沿用解析结果。它影响 OneBox 代理流量，不会改变 LXC 里所有程序的出口。

`doctor` 汇总程序是否可运行、配置 JSON、主服务和登记隧道的状态，以及配置中引用的 onebox 证书有效期；7 天内到期会提醒。发现异常或缺少检查工具时返回 `1`，不会联网修复或安装依赖。内核完整配置校验仍使用 `onebox check`。`status` 会区分 `not-installed`、`inactive`/`stopped`、`failed`、`active` 等状态。

从 `v1.0.11` 起，打开和浏览菜单无需操作锁，也不会安装依赖或检查更新。查看节点、证书状态、体检和日志在其他任务运行时仍可打开。修改节点、证书、服务或更新程序时才与 KNS 和 ACME 续期共用锁；遇到占用会提示稍后重试。开始修改后，请完成该操作或按 `Ctrl+C` 退出当前终端里的操作。

生成需要公网 IP 的链接时，会显示查询提示并限制单次请求时间；查询失败仍可查看节点参数，也可执行 `onebox links --address 你的公网IP`。Argo 和使用真实证书域名的节点无需查询公网 IP。

`logs` 默认查看 systemd journal，`--lines` 范围为 `1–1000`。OpenRC 当前未配置服务运行日志落盘，查看运行日志会提示并返回 `3`；两种服务管理器都可用 `--source install` 查看最近安装步骤日志。成功步骤的日志会删除；安装进行时可能显示当前步骤，安装结束后保留的是失败步骤。日志可能包含网络地址等信息，分享前请检查内容。

### 旧版菜单提示「另一个 onebox 操作正在运行」

先执行 `onebox status` 查看服务状态。系统有 `lslocks` 时，可用 `lslocks -o PID,COMMAND,PATH | grep -F /run/lock/onebox.lock` 找到持锁进程，再用 `ps` 确认它在做什么。若确认是空闲的旧菜单，在原终端按 `0` 退出；若正在执行 KNS 任务、证书续期或其他写入操作，等它结束。锁文件存在是正常的，不要删除它。

锁释放后执行 `onebox update-script && onebox`。这只更新管理脚本并打开菜单，不会重建节点或重启 sing-box。

<a id="faq"></a>
## ❓ 常见问题（FAQ）

### onebox 是什么？和手动安装 sing-box 有什么区别？

onebox 是一个运行在 Linux 服务器上的 sing-box 节点安装与管理脚本。它把安装内核、生成配置与密钥、注册 systemd/OpenRC 服务、输出分享链接、证书续期和升级卸载合并为一条命令或一个交互菜单；手动安装 sing-box 需要自行编写 JSON 配置并维护服务和证书。项目以 MIT 许可开源，可免费使用。

### onebox 支持哪些协议？

`onebox add` 支持 VLESS + Reality、Hysteria2、TUIC、AnyTLS、Shadowsocks 和 Argo（Cloudflare Tunnel）；KNS 适配器另外支持 Trojan 与 VMess 的 TLS 入站。Hysteria2 节点可以再开启 UDP 端口跳跃（v1.0.12 起）。

### 支持哪些 Linux 发行版和架构？Docker / WSL 能用吗？

支持使用 apt、apk、dnf/yum、zypper 或 pacman 的 Debian/Ubuntu、Alpine、RHEL/Rocky/AlmaLinux/Fedora、openSUSE、Arch 等发行版，但要求**正在运行的 systemd 或 OpenRC**；没有 init 的 Docker/WSL 会报错退出。支持 x86_64、ARM64、x86、ARMv6/v7、riscv64、s390x、ppc64le，Argo 仅支持前五类架构。

### 怎么安装 onebox？需要 root 吗？

需要 root。交互式安装（推荐）：

```sh
wget -qO- "https://raw.githubusercontent.com/liuarui/onebox/main/install.sh" | sh -s -- menu
```

无交互安装默认创建一个 VLESS + Reality 节点（TCP 443）：

```sh
wget -qO- "https://raw.githubusercontent.com/liuarui/onebox/main/install.sh" | sh -s -- add --protocol reality --port 443 --non-interactive
```

### Reality 的 SNI 是怎么选择的？

内置 29 个候选站点（3 个分类，地区标签为 `global`、`us`、`eu`、`jp`、`hk`、`sg`、`tw`、`cn`、`au`、`kr`）。脚本用 curl 逐站检查 TLS 1.3、X25519、证书主机名/信任与 HTTP/2 响应，按证书链与握手耗时排序；并发会根据 cgroup 剩余 PID 与可用内存自动下调。可用 `--sni-region`、`--sni-category`、`--sni-hosts` 缩小范围，或用 `--sni` 直接指定域名；检测失败或资源不足时回退到 5 个预设 SNI。

### Hysteria2 端口跳跃怎么用？

v1.0.12 起，新建节点时加 `--hop-ports 20000-50000 --hop-interval 30`，或对已有节点执行 `onebox hopping --tag <节点名> --hop-ports 20000-50000`。OneBox 使用独立的 `inet onebox_hopping` nftables 表把跳跃范围内的 UDP 包转发到主监听端口，需要内核 5.2+ 与 nft 权限；云安全组还需放行主端口和整个跳跃范围。客户端配置用 `onebox links --tag <节点名> --format mihomo` 或 `--format sing-box` 导出。

### 可以修改 DNS 或 IPv4 / IPv6 优先级吗？

可以。v1.0.13 起可用 `onebox outbound --strategy prefer_ipv4 --dns-server 8.8.8.8` 设置共享运行时的默认 DNS 与地址族策略，支持 `prefer_ipv4`、`prefer_ipv6`、`ipv4_youtube_ipv6`、`ipv6_youtube_ipv4`，`--strategy auto` 恢复默认。这些预设只控制域名解析，不改变客户端传来的目标 IP 族，也不需要额外的常驻进程。

### 能接入 Komari 吗？

能。onebox 内置 schema 1 的 KNS 适配器（adapter 1.9.0），提供 `install`、`reconfigure`、`reinstall`、`enable`、`disable`、`status`、`discover`、`import`、`uninstall` 等动作，并增加独立 Tsubasa Runtime。KNS 可部署、接管和维护 Tsubasa 节点，通过 `tsubasa://` 订阅发布；Hysteria2 与 Tsubasa QUIC 的 SNI 可留空自动优选。KNS 原生 Clash/Mihomo 与 sing-box 格式不能表示 Tsubasa，会跳过并计数；开启端口跳跃的 Hysteria2 节点仍需先关闭跳跃再导入。

### onebox 免费吗？是什么开源协议？

免费，采用 MIT 许可证，源码位于 [GitHub liuarui/onebox](https://github.com/liuarui/onebox)。项目仅供学习与技术研究，请在获得授权的服务器和网络环境中使用。

### onebox 和其他 sing-box 一键脚本有什么不同？

onebox 的侧重点是：Reality SNI 的本机自动测速（逐站实测 TLS 1.3、X25519 与 HTTP/2）、ACME 证书续期与 Argo 隧道管理、Hysteria2 UDP 端口跳跃、出站 DNS / IPv4-IPv6 预设，以及 Komari KNS 适配器。其他脚本的功能与差异请以各自的官方文档为准。

<a id="uninstall"></a>
## 🧹 卸载与清理

```sh
onebox uninstall --yes

# 管理命令损坏时，也可重新下载脚本后卸载
sh install.sh uninstall --yes
```

会停止并移除 onebox 及登记的隧道服务，清理受管防火墙规则、程序、配置、证书、专属 ACME 续期任务、缓存、日志及管理记录，默认恢复由本脚本登记的 BBR 设置。某一步清理失败会返回非零，并保留可重试的入口或恢复记录。

如需保留 BBR 参数和恢复记录：`onebox uninstall --yes --keep-bbr`。项目中的原始 `install.sh`、用户提供的 Token 文件、系统依赖包、系统日志和其他程序的资源不会删除；无法确认归属或已被外部修改的资源会保留并提示。

退出码：`0` 成功；`1` 操作失败或服务未运行；`2` 参数错误；`3` 环境不支持；`75` 其他 onebox 操作正在运行。安装后的 `onebox` 不带参数且无终端时立即报错；使用 `onebox -n` 或直接运行 `install.sh` 则按默认配置无交互安装，不会等待输入。
