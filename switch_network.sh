#!/bin/bash
set -e
# switch_network.sh — Update WiFi on an already-flashed SD card
# Use this to change networks WITHOUT re-flashing the entire OS.

if [ -f .env ]; then
    set -a
    source .env
    set +a
fi

WIFI_SSID="${WIFI_SSID:-TP-Link_Guest_2B57}"
WIFI_PASSWORD="${WIFI_PASSWORD:-}"
COUNTRY_CODE="${COUNTRY_CODE:-CZ}"
PI_HOSTNAME="${PI_HOSTNAME:-pihole}"
BOOT_DEV="${BOOT_DEV:-/dev/sdb1}"
ROOT_DEV="${ROOT_DEV:-/dev/sdb2}"
MOUNT_BOOT="${MOUNT_BOOT:-/mnt/pi_boot}"
MOUNT_ROOT="${MOUNT_ROOT:-/mnt/pi_root}"

echo "=== Switch Pi Network ==="
echo "Old WiFi → New WiFi: $WIFI_SSID"
echo "Boot: $BOOT_DEV"
echo "Root: $ROOT_DEV"
echo ""
read -p "Press Enter to continue or Ctrl+C to abort..."

echo "Mounting partitions..."
sudo mkdir -p "$MOUNT_BOOT" "$MOUNT_ROOT"
sudo mount "$BOOT_DEV" "$MOUNT_BOOT"
sudo mount "$ROOT_DEV" "$MOUNT_ROOT" 2>/dev/null && ROOT_MOUNTED=1 || ROOT_MOUNTED=0

echo "Updating WiFi config..."

# Boot partition — wpa_supplicant.conf (Bookworm auto-converts to NM)
sudo tee "$MOUNT_BOOT/wpa_supplicant.conf" << WPAEOF > /dev/null
ctrl_interface=DIR=/var/run/wpa_supplicant GROUP=netdev
update_config=1
country=${COUNTRY_CODE}

network={
    ssid="${WIFI_SSID}"
    psk="${WIFI_PASSWORD}"
    key_mgmt=WPA-PSK
}
WPAEOF
sudo chmod 600 "$MOUNT_BOOT/wpa_supplicant.conf"

# Update hostname
echo "$PI_HOSTNAME" | sudo tee "$MOUNT_BOOT/hostname" > /dev/null

# Root partition — update NetworkManager profiles (if mounted)
if [ "$ROOT_MOUNTED" = "1" ]; then
    NM_DIR="$MOUNT_ROOT/etc/NetworkManager/system-connections"
    if [ -d "$NM_DIR" ]; then
        # Remove old WiFi profiles
        sudo rm -f "$NM_DIR"/*.nmconnection 2>/dev/null || true

        # Create new WiFi profile
        WIFI_UUID=$(uuidgen)
        sudo tee "$NM_DIR/${WIFI_SSID}.nmconnection" << NMEOF > /dev/null
[connection]
id=${WIFI_SSID}
uuid=${WIFI_UUID}
type=wifi
interface-name=wlan0

[wifi]
mode=infrastructure
ssid=${WIFI_SSID}

[wifi-security]
auth-alg=open
key-mgmt=wpa-psk
psk=${WIFI_PASSWORD}

[ipv4]
method=auto

[ipv6]
addr-gen-mode=stable-privacy
method=auto
NMEOF
        sudo chmod 600 "$NM_DIR/${WIFI_SSID}.nmconnection"
        sudo chown root:root "$NM_DIR/${WIFI_SSID}.nmconnection"

        # USB gadget profile (link-local fallback)
        USB_UUID=$(uuidgen)
        sudo tee "$NM_DIR/usb0.nmconnection" << USBEOF > /dev/null
[connection]
id=usb0
uuid=${USB_UUID}
type=ethernet
interface-name=usb0

[ethernet]

[ipv4]
method=link-local

[ipv6]
addr-gen-mode=stable-privacy
method=auto
USBEOF
        sudo chmod 600 "$NM_DIR/usb0.nmconnection"
        sudo chown root:root "$NM_DIR/usb0.nmconnection"

        echo "NetworkManager profiles updated."
    fi
fi

echo "Cleaning up..."
sudo umount "$MOUNT_BOOT"
[ "$ROOT_MOUNTED" = "1" ] && sudo umount "$MOUNT_ROOT"
sudo rmdir "$MOUNT_BOOT" "$MOUNT_ROOT" 2>/dev/null || true
sync

echo ""
echo "=== Done ==="
echo "WiFi switched to: $WIFI_SSID"
echo "Put SD back in Pi, power on — it should connect automatically."
echo "Find it with: ping ${PI_HOSTNAME}.local"
