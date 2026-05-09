# 02 — Flash Raspberry Pi OS Lite (64-bit)

## Goal
Flash a clean Raspberry Pi OS Lite (64-bit, Bookworm) to the microSD card with pre-configured settings for fully headless operation.

## Method: Raspberry Pi Imager (Recommended)

The official Imager handles OS download, SD card write, AND pre-configuration in one flow. This avoids manual config.txt/cmdline.txt edits.

### Step 1: Insert & Identify SD Card

```bash
# Before inserting:
lsblk -o NAME,SIZE,MODEL

# Insert microSD → lsblk again
lsblk -o NAME,SIZE,MODEL
# Note the new device (e.g., /dev/sdb or /dev/mmcblk0)
```

**IMPORTANT**: Double-check the device name. Writing to wrong device = data loss.

### Step 2: Launch Imager with Pre-Config

```bash
# Launch Raspberry Pi Imager
rpi-imager --cli  # CLI mode if available
# OR
rpi-imager  # GUI mode (preferred for first-time setup)
```

In GUI mode:
1. **Choose Device**: Raspberry Pi Zero 2 W
2. **Choose OS**: Raspberry Pi OS (other) → Raspberry Pi OS Lite (64-bit)
   - **Why Lite**: No desktop, less RAM/CPU. Perfect for headless Pi-hole.
   - **Why 64-bit**: Pi Zero 2 W has 64-bit CPU (armv8). Better performance.
3. **Choose Storage**: Select your SD card device

**Before writing**, click the gear icon (⚙) or press Ctrl+Shift+X for **Advanced Options**:

| Setting | Value |
|---------|-------|
| Set hostname | `pihole` |
| Enable SSH | ✅ Use password authentication |
| Set username/password | pi / `<set a password>` |
| Configure WiFi | ✅ |
| WiFi SSID | `TP-Link_Guest_2B57` (2.4GHz) |
| WiFi Password | `<YOUR_WIFI_PASSWORD>` |
| WiFi Country | `GB` (or your country code) |
| Locale Settings | Time zone: `Europe/London`, Keyboard: `gb` |
| Persistent settings | ✅ Eject media when finished |

4. Click **SAVE** then **WRITE** and confirm.

### Step 3: Verify the Flash

```bash
# After flashing, the SD card should have two partitions:
lsblk /dev/sdX
# Expected:
# sdb1  ~512M  (boot - FAT32, mountable on any OS)
# sdb2  ~rest  (rootfs - ext4)

# Mount boot partition and verify config
sudo mount /dev/sdb1 /mnt
ls /mnt/
# Should see: config.txt, cmdline.txt, ssh, firstrun.sh, etc.

# Verify SSH is enabled
ls -la /mnt/ssh   # An empty file named "ssh" enables SSH

# Verify WiFi config
cat /mnt/firstrun.sh | grep -i "ssid\|psk\|wifi"

sudo umount /mnt
```

## Method B: Manual dd + Config Files (Fallback)

If rpi-imager isn't available:

### Step B1: Download OS Image
```bash
# Latest Raspberry Pi OS Lite 64-bit
wget https://downloads.raspberrypi.com/raspios_lite_arm64/images/raspios_lite_arm64-2024-11-19/2024-11-19-raspios-bookworm-arm64-lite.img.xz
# Or use latest URL from: https://www.raspberrypi.com/software/operating-systems/
```

### Step B2: Flash with dd
```bash
# Uncompress and write (⚠ DANGEROUS - verify /dev/sdX!)
xzcat 2024-11-19-raspios-bookworm-arm64-lite.img.xz | sudo dd of=/dev/sdX bs=4M status=progress conv=fsync
sync
```

### Step B3: Mount Boot Partition & Configure
```bash
# Remount boot partition
sudo mount /dev/sdX1 /mnt

# Enable SSH
sudo touch /mnt/ssh

# Create wpa_supplicant.conf for WiFi
sudo tee /mnt/wpa_supplicant.conf << 'EOF'
country=GB
ctrl_interface=DIR=/var/run/wpa_supplicant GROUP=netdev
update_config=1

network={
    ssid="TP-Link_Guest_2B57"
    psk="YOUR_WIFI_PASSWORD"
    key_mgmt=WPA-PSK
}
EOF

# Set hostname (requires editing rootfs, skip for now - use default raspberrypi)
sudo umount /mnt
```

## Deliverable
- [ ] SD card flashed with Raspberry Pi OS Lite 64-bit
- [ ] SSH enabled (empty `ssh` file on boot partition)
- [ ] WiFi pre-configured
- [ ] Hostname set to `pihole`
