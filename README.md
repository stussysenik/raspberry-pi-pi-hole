# Pi-hole on Raspberry Pi Zero 2 W — OpenSpec

A staged runbook turns a headless Pi Zero 2 W into the network's DHCP and DNS server.

**Reviewed 2026-11-27** · 2026-05-09 → 2026-05-13 · 4 commits

- **What it is** — An eight-document OpenSpec plan covering prerequisites, flashing, first boot, Pi-hole v6, DHCP cutover and validation.
- **Focus** — Bringing up a board whose only failure signal is a blinking LED and whose WiFi can cut off SSH.
- **Learning outcome** — Flash, diagnose and recover a headless Pi without a monitor, including a wired SSH escape hatch.
- **Innovation** — USB Ethernet gadget mode is enabled on every flash, not just as fallback, because guest-WiFi client isolation otherwise locks out SSH.
- **Build** — 4 days, 4 commits

## Screenshots / evidence

No captured visual surface — headless hardware setup; the only artifact is an SSH-accessible DNS service.

## Run

```bash
pihole status
pihole -up
pihole updateGravity
pihole -t
pihole disable 5m    # 5 minutes
pihole enable
```

## Details

- Main network `家里网络` measures -66 dBm; the guest SSID at -83 dBm is too weak for the Pi's antenna.
- Cloud-init runs only once: editing `network-config` or `user-data` needs a fresh `instance-id` in `meta-data` to re-apply.
- Two DHCP servers break the LAN, so router DHCP must be disabled when Pi-hole takes over at 192.168.1.250.
