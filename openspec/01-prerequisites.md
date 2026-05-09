# 01 — Prerequisites & Hardware Validation

## Goal
Confirm we have everything needed before touching the Pi.

## Step 1: Acquire microSD Card

**REQUIRED**: Raspberry Pi Zero 2 W has NO onboard storage. You need a microSD card.

| Spec | Minimum | Recommended |
|------|---------|-------------|
| Size | 8 GB | 32 GB |
| Class | Class 10 | A1/A2 rated |
| Brand | Any | SanDisk/Samsung |

Without this card, nothing else works. Stop here until acquired.

## Step 2: Verify Pi USB Port Connection

The Pi Zero 2 W has TWO micro USB ports:
```
        ┌─────────────────────┐
        │  Raspberry Pi Zero  │
        │      2 W            │
        │                     │
  PWR ──┤                     ├── HDMI
  (outer)                     (mini)
        │                     │
  USB ──┤                     ├── uSD
  (inner,                      (underneath)
   data)
        └─────────────────────┘
```

- **PWR** port (outer edge, labeled "PWR"): Power only
- **USB** port (inner, labeled "USB"): Data connection

Connect micro USB cable to the **USB** (inner) port for data.

> If you only have one cable: connect to USB port. The Pi can receive power through USB data port. If power is insufficient (Pi keeps rebooting), use a second cable to PWR port for dedicated power.

### Validation
```bash
# After inserting SD card and connecting Pi via USB (inner port):
lsusb | grep -i "raspberry\|bcm\|rp2"
# Should show a device. If not, check cable/port/power.

# If Pi presents as mass storage (no OS on SD):
lsblk -o NAME,SIZE,MODEL | grep -i "sd\|mmc"
```

## Step 3: Install Tools on Host Machine

```bash
# Install Raspberry Pi Imager (official, handles download+flash+preconfig)
sudo snap install rpi-imager

# Alternative: manual dd method (no preconfig, needs manual config file edits)
# dd is already available: /usr/bin/dd

# Verify SSH client available
ssh -V
```

## Step 4: Gather Network Info

Run these on the host machine to understand the current network:

```bash
# Current network details
ip route | grep default              # Find router IP
ip addr show wlp61s0 | grep inet     # Find current IP/subnet
nmcli device show wlp61s0 | grep DNS # Current DNS servers

# Check if router admin page is accessible
curl -s -o /dev/null -w "%{http_code}" http://192.168.1.1
```

Expected:
- Router: `192.168.1.1` (default for TP-Link)
- Subnet: `255.255.255.0` → `/24`
- DNS: Likely `192.168.1.1`

### Assign Static IP for Pi-hole

Choose an IP **outside the router's DHCP range** (usually `.100-.249`):
- **Recommended**: `192.168.1.250`
- Verify it's free: `ping -c 1 192.168.1.250 && echo "IN USE" || echo "FREE"`

## Deliverable
- [ ] microSD card acquired (8GB+)
- [ ] Pi connected to USB (inner) port
- [ ] rpi-imager installed
- [ ] Network info logged
- [ ] Free static IP identified
