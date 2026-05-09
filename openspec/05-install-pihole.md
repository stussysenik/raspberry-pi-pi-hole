# 05 — Install Pi-hole

## Goal
Install Pi-hole v6 (latest) on the Pi Zero 2 W with non-interactive configuration.

## Step 1: Set Static IP on Pi

Pi-hole requires a static IP. We'll use `192.168.1.250`.

Check current network config:
```bash
ip route | grep default
# Shows: default via 192.168.1.1 dev wlan0 ...
```

Edit `/etc/dhcpcd.conf` to set static IP:
```bash
sudo tee -a /etc/dhcpcd.conf << 'EOF'

# Static IP for Pi-hole
interface wlan0
static ip_address=192.168.1.250/24
static routers=192.168.1.1
static domain_name_servers=127.0.0.1
EOF

# Apply
sudo systemctl restart dhcpcd
# Verify new IP
ip addr show wlan0
# Should show: inet 192.168.1.250/24
```

> **Note**: After setting static IP, your SSH session will drop if you were connected via DHCP IP. Reconnect using `ssh pi@192.168.1.250`.

## Step 2: Install Pi-hole (Non-Interactive)

Pi-hole v6 doesn't have a completely non-interactive install via the automated script. We'll use the `PIHOLE_SKIP_OS_CHECK` and other env vars, but some interaction may be needed.

### Method A: Standard Install (Interactive - preferred validation)

```bash
# Clone for transparency (recommended)
git clone --depth 1 https://github.com/pi-hole/pi-hole.git Pi-hole
cd "Pi-hole/automated install/"
sudo bash basic-install.sh
```

**Installation prompts and answers**:
| Prompt | Answer |
|--------|--------|
| Static IP needed? | Yes (already set 192.168.1.250) |
| Interface to use? | wlan0 |
| Upstream DNS provider | Custom → `1.1.1.1` (Cloudflare) and `8.8.8.8` (Google) |
| Block lists | ✅ Default (StevenBlack's list) |
| Install web admin? | ✅ Yes |
| Install web server? | ✅ Yes (lighttpd → pihole-FTL built-in) |
| Log queries? | ✅ Yes |
| Privacy mode? | `0` (Show everything) |

### Method B: Semi-Automated (Piping answers)

```bash
# Set non-interactive env vars
export PIHOLE_INTERFACE=wlan0
export PIHOLE_STATIC_IPV4=192.168.1.250/24

curl -sSL https://install.pi-hole.net | sudo PIHOLE_SKIP_OS_CHECK=true bash
```

> ⚠ If the installer still prompts, answer as in Method A.

## Step 3: Set Admin Password

```bash
# Set web admin password (remember this!)
pihole setpassword

# Or set it non-interactively:
# pihole setpassword YOUR_PASSWORD
```

## Step 4: Post-Install Verification

```bash
# Check Pi-hole status
pihole status
# Expected: [✓] FTL is listening on port 53
#           [✓] UDP (IPv4)
#           [✓] TCP (IPv4)
#           [✓] Blocking status is enabled

# Check version
pihole -v
# Expected: Pi-hole v6.x, FTL v6.x, Web interface v6.x

# Test DNS resolution
nslookup pi.hole 127.0.0.1
# Should resolve to Pi-hole's IP

# Check web interface is running
curl -s -o /dev/null -w "%{http_code}" http://localhost/admin
# Expected: 200 (or 301 redirect)

# Check admin page
curl -s http://localhost/admin | grep -o "<title>.*</title>"
```

## Step 5: Add pi User to pihole Group

```bash
sudo usermod -aG pihole $USER
# Re-login or new shell to take effect
newgrp pihole
```

## Deliverable
- [ ] Pi-hole installed and running
- [ ] FTL listening on port 53 (DNS)
- [ ] Web admin accessible at http://192.168.1.250/admin
- [ ] Admin password set
- [ ] pi user in pihole group
