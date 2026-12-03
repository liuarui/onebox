# YouTube IPv6 egress for an Incus LXC

This opt-in script runs **inside each user's own LXC**. It does not change the Incus host or the OneBox service.

It installs `dnsmasq` and a dedicated nftables table in the guest:

- YouTube DNS results populate IPv4 and IPv6 address sets.
- Connections to known YouTube IPv4 addresses are rejected, encouraging applications to retry over IPv6.
- YouTube IPv6 destinations are allowed.
- Other outbound IPv6 is rejected, so applications use IPv4 when available.

This repository lives at [liuarui/onebox](https://github.com/liuarui/onebox), on the `lxc-youtube-v6-split` branch under `tools/youtube-v6-split/`.

## Install

Run as root inside a supported LXC:

```sh
curl -fsSL https://raw.githubusercontent.com/liuarui/onebox/lxc-youtube-v6-split/tools/youtube-v6-split/install.sh | bash -s -- install
```

The script supports Debian, Ubuntu, and Alpine. It checks for working IPv4 and IPv6 egress and nftables permissions before changing the guest resolver.

Commands:

```sh
bash install.sh install
bash install.sh status
bash install.sh uninstall
```

Uninstall removes only the dedicated nftables table and dnsmasq configuration. It restores `/etc/resolv.conf` from a backup when the file still points to the script's local resolver; installed packages remain available.

## Requirements and limits

- Root inside the LXC, working dual-stack egress, `CAP_NET_ADMIN`-equivalent access to nftables in the guest network namespace, and a regular (non-symlink) `/etc/resolv.conf`.
- dnsmasq must support its `nftset` feature, and port 53 must be available on `127.0.0.1`.
- Apps must use the guest's system DNS. DNS-over-HTTPS, DNS-over-QUIC, hard-coded IPs, and cached addresses can bypass domain classification. Apps that do not retry after an IPv4 rejection may fail to load YouTube.
- YouTube uses shared and changing CDN addresses. DNS-based classification is best effort and may classify a shared address as YouTube while its address remains in the six-hour nftables set.
- The script preserves all other nftables tables and does not change Incus host networking.

The policy is intentionally opt-in. Users can install it in their own LXC, inspect `status`, and remove it with `uninstall`.
