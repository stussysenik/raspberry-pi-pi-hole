# Pi-hole on Raspberry Pi Zero 2 W — OpenSpec

## Status: Ready to Execute
**Network**: 192.168.1.0/24 (TP-Link router at .1)  
**Pi-hole IP**: 192.168.1.250  
**Strategy**: Pi-hole DHCP server (router DHCP disabled)  
**Connection**: WiFi primary + USB Ethernet gadget fallback

---

## Execution Order

| # | Document | What | Dependencies |
|---|----------|------|--------------|
| 1 | `openspec/01-prerequisites.md` | **BLOCKER**: Get microSD card, install tools | None |
| 2 | `openspec/02-flash-os.md` | Flash Raspberry Pi OS Lite 64-bit | SD card acquired |
| 3 | `openspec/03-headless-config.md` | Verify WiFi/SSH pre-config (reference) | After flash |
| 4 | `openspec/04-first-boot.md` | Boot Pi, find IP, SSH in, update system | OS flashed |
| 5 | `openspec/05-install-pihole.md` | Install Pi-hole v6, set admin password | SSH access, internet |
| 6 | `openspec/06-network-config.md` | Enable Pi-hole DHCP, disable router DHCP | Pi-hole running |
| 7 | `openspec/07-validation.md` | Prove DNS blocking works | Network configured |
| 8 | `openspec/08-usb-gadget.md` | USB Ethernet fallback (optional post-setup) | Any time |

---

## Critical Warnings

1. **WiFi band confirmed** — `TP-Link_Guest_2B57` (2.4GHz, 79% signal) exists alongside the 5GHz network. Use the 2.4GHz SSID for the Pi: **`TP-Link_Guest_2B57`** (no `_5G` suffix).

2. **No SD card = nothing works** — Pi Zero 2 W has zero onboard storage.

3. **Two DHCP servers = broken network** — Must disable router DHCP when enabling Pi-hole DHCP.

---

## Quick Cheat Sheet (Post-Setup)

```bash
# Pi-hole status
pihole status

# Update Pi-hole
pihole -up

# Update blocklists
pihole updateGravity

# Watch live DNS queries
pihole -t

# Web admin
# http://192.168.1.250/admin

# Restart DNS
sudo pihole restartdns

# Disable blocking (temporarily)
pihole disable 5m    # 5 minutes
pihole disable       # indefinitely
pihole enable        # re-enable

# Add to whitelist (domain blocked by mistake)
pihole whitelist domain.com

# Add to blacklist
pihole blacklist domain.com
```

---

## Files to Fill In Before Running

In `openspec/AGENTS.md`, replace:
- `WIFI_PASS` — your actual WiFi password
- `ADMIN_PASSWORD` — Pi-hole web admin password
- Adjust `PI_STATIC_IP` if 192.168.1.250 conflicts
