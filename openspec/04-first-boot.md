# 04 — First Boot & SSH Connection

## Goal
Boot the Pi, find its IP on the network, and establish SSH connection.

## Step 1: Boot Sequence

1. **Eject SD** from computer
2. **Insert SD** into Pi Zero 2 W (microSD slot on underside of board)
3. **Connect USB cable** to Pi's **USB port** (inner, data) for power
   - The Pi Zero 2 W can be powered via the USB data port. Connect the micro USB end to the Pi's USB port and the USB-A end to your computer.
   - Green LED should blink indicating activity. Wait ~60-90 seconds for first boot (it resizes filesystem, creates SSH keys, configures WiFi).

## Step 2: Find the Pi on Network

```bash
# Method 1: mDNS (if hostname is pihole)
ping -c 1 pihole.local && echo "Found at pihole.local" || echo "mDNS not responding"

# Method 2: Check router's DHCP client list
# Visit http://192.168.1.1 in browser → DHCP clients list
# Or try:
arp -a | grep -i "b8:27:eb\|dc:a6:32\|e4:5f:01\|28:cd:c1"
# Pi MAC prefixes: B8:27:EB, DC:A6:32, E4:5F:01, 28:CD:C1 (all Raspberry Pi Foundation)

# Method 3: nmap scan
nmap -sn 192.168.1.0/24 | grep -B1 -i "raspberry\|pi"

# Method 4: Check journal for DHCP leases (if available)
journalctl -u NetworkManager --since "2 min ago" | grep -i dhcp
```

## Step 3: SSH Connection

```bash
# Default credentials (set during flashing):
# Username: pi (or whatever you set)
# Password: whatever you set

ssh pi@pihole.local
# OR if mDNS doesn't work and you found the IP:
ssh pi@192.168.1.XXX

# First connection: accept host key fingerprint (type "yes")
```

### What to Expect on First Login
```
Linux pihole 6.6.XX+rpt-rpi-v8 #1 SMP PREEMPT Debian 1:6.6.XX-1+rpt1 (2024-XX-XX) aarch64
...
Wi-Fi is currently blocked by rfkill.
Use raspi-config to set the WiFi country before use.
```

The rfkill message may appear but WiFi should work if country was set in Imager.

## Step 4: First Login Health Checks

Run these commands on the Pi:

```bash
# Check version
cat /etc/os-release
# Should be: Raspbian GNU/Linux 12 (bookworm)

# Check architecture (must be aarch64)
uname -m
# Output: aarch64

# Check memory
free -h
# Should show ~480MB total (512MB minus GPU allocation)

# Check disk
df -h /
# Should show several GB free

# Check WiFi connection
ip addr show wlan0
# Should have an IP (192.168.1.x)

# Check internet connectivity
ping -c 3 google.com
# Must succeed before Pi-hole install

# Check time sync (important for Pi-hole)
timedatectl status
# Should show "System clock synchronized: yes"

# Update system first
sudo apt update && sudo apt upgrade -y
sudo apt autoremove -y
```

### If WiFi Not Connected
```bash
# Check rfkill
sudo rfkill list
# If blocked: sudo rfkill unblock wifi

# Reconfigure WiFi
sudo raspi-config nonint do_wifi_country GB
sudo raspi-config nonint do_wifi_ssid_passphrase "TP-Link_Guest_2B57" "YOUR_WIFI_PASSWORD"

# Restart WiFi
sudo systemctl restart wpa_supplicant
sudo systemctl restart dhcpcd
```

### If 5GHz Network Only (No 2.4GHz)
See `08-usb-gadget.md` — you'll need USB Ethernet gadget to connect.

## Deliverable
- [ ] Pi boots successfully
- [ ] Pi connects to WiFi (has LAN IP)
- [ ] Internet access confirmed (ping google.com)
- [ ] System updated
- [ ] SSH connection working
