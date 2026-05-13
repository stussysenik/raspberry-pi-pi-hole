#!/bin/bash
set -e

# Load config from .env file if it exists
if [ -f .env ]; then
    set -a
    source .env
    set +a
fi

# Defaults (override via .env or environment)
WIFI_SSID="${WIFI_SSID:-TP-Link_Guest_2B57}"
WIFI_PASSWORD="${WIFI_PASSWORD:-}"
COUNTRY_CODE="${COUNTRY_CODE:-CZ}"
PI_HOSTNAME="${PI_HOSTNAME:-pihole}"
OS_IMAGE="${OS_IMAGE:-$HOME/pi_os/rpi_os_lite.img.xz}"
SD_DEV="${SD_DEV:-/dev/sdb}"
BOOT_DEV="${BOOT_DEV:-/dev/sdb1}"

echo "=== Pi-hole SD Card Flasher ==="
echo "WiFi SSID:     $WIFI_SSID"
echo "Hostname:      $PI_HOSTNAME"
echo "Country:       $COUNTRY_CODE"
echo "OS Image:      $OS_IMAGE"
echo "SD Card:       $SD_DEV"
echo "Boot dev:      $BOOT_DEV"
echo ""

# Warn if no WiFi password
if [ -z "$WIFI_PASSWORD" ]; then
    echo "WARNING: WIFI_PASSWORD not set — assuming open network"
fi

# Confirm with user
read -p "Press Enter to continue or Ctrl+C to abort..."

echo "Unmounting existing partitions..."
sudo umount ${BOOT_DEV} 2>/dev/null || true
sudo umount ${SD_DEV}2 2>/dev/null || true

echo "Flashing OS image (this will take a few minutes)..."
xzcat "$OS_IMAGE" | sudo dd of="$SD_DEV" bs=4M status=progress conv=fsync

echo "Waiting for partitions to appear..."
sleep 2

echo "Mounting boot partition..."
sudo mkdir -p /mnt/pi_boot
sudo mount "$BOOT_DEV" /mnt/pi_boot

echo "Configuring headless setup..."

# Enable SSH
sudo touch /mnt/pi_boot/ssh

# WiFi config (Bookworm auto-converts wpa_supplicant.conf → NM profile)
sudo tee /mnt/pi_boot/wpa_supplicant.conf << EOF > /dev/null
ctrl_interface=DIR=/var/run/wpa_supplicant GROUP=netdev
update_config=1
country=${COUNTRY_CODE}

network={
    ssid="${WIFI_SSID}"
    psk="${WIFI_PASSWORD}"
    key_mgmt=WPA-PSK
}
EOF
sudo chmod 600 /mnt/pi_boot/wpa_supplicant.conf

# Hostname
echo "$PI_HOSTNAME" | sudo tee /mnt/pi_boot/hostname > /dev/null

echo "Cleaning up..."
sudo umount /mnt/pi_boot
sudo rmdir /mnt/pi_boot
sync

echo ""
echo "Done! SD card configured for:"
echo "  WiFi:   $WIFI_SSID"
echo "  Host:   $PI_HOSTNAME.local"
echo ""
echo "Insert SD into Pi, power on, and it will auto-connect."
echo "Find it with: ping $PI_HOSTNAME.local"
