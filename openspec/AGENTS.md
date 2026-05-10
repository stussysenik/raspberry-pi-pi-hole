# AGENTS.md — Pi-hole on Raspberry Pi Zero 2 W

## YOLO Mode Instructions

Run all commands non-interactively. If a command prompts, pipe `yes` or use `--yes`/`-y` flags.

### Emergency Escape
If stuck in a prompt loop:
- Ctrl+C then retry with non-interactive flags
- For `pihole -up`: use `pihole -up --check-only` first

### Key Credentials (fill before running)
| Variable | Value |
|----------|-------|
| WIFI_SSID | `TP-Link_Guest_2B57` (2.4GHz, Pi compatible - NOT the _5G variant) |
| WIFI_PASS | `` (open network, no password) |
| PI_HOSTNAME | `pihole` |
| PI_STATIC_IP | `192.168.1.250` (outside DHCP range) |
| ROUTER_IP | `192.168.1.1` (likely) |
| ADMIN_PASSWORD | `ODYiffJE3HkbsOoz` |

### The Loop Pattern
```
while task_fails:
    read error → fix root cause → retry
    if 3x same error: escalate to user
output "TASK_COMPLETE" when done
```

## Document Map
1. `01-prerequisites.md` — Hardware check, SD card, tools
2. `02-flash-os.md` — Flash Raspberry Pi OS Lite 64-bit
3. `03-headless-config.md` — WiFi, SSH, hostname pre-config
4. `04-first-boot.md` — Boot, find IP, SSH in
5. `05-install-pihole.md` — Pi-hole installer
6. `06-network-config.md` — Static IP, DHCP server, DNS
7. `07-validation.md` — Test blocking, admin panel
8. `08-usb-gadget.md` — Optional USB Ethernet fallback
