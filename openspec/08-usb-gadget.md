# 08 — USB Ethernet Gadget (Optional, Post-Install)

## Goal
Enable USB Ethernet gadget on the Pi Zero 2 W for direct SSH access over USB cable — useful if WiFi goes down or for initial setup without WiFi.

## When to Use This
- WiFi is 5GHz-only and Pi can't connect
- WiFi credentials are unknown/wrong
- Need a reliable fallback connection method
- Want to SSH into Pi even when away from home WiFi

## How It Works

```
┌──────────────┐          USB cable          ┌──────────────┐
│  Host PC     │◄────────────────────────────►│  Pi Zero 2 W │
│              │    Pi appears as Ethernet    │              │
│ 192.168.7.1  │    device (RNDIS/CDC-ECM)    │ 192.168.7.2  │
└──────────────┘                              └──────────────┘
```

The Pi emulates a USB Ethernet adapter. The host computer sees it as a new network interface and can SSH to 192.168.7.2.

## Step 1: Mount Boot Partition on Host

```bash
# If Pi is running, shutdown first: ssh pi@pihole.local sudo shutdown now
# Then insert SD card into host computer
sudo mount /dev/sdb1 /mnt
```

## Step 2: Enable USB Gadget

```bash
# Add dtoverlay to config.txt
echo "dtoverlay=dwc2" | sudo tee -a /mnt/config.txt

# Add modules to cmdline.txt (after rootwait, on same line)
sudo sed -i 's/rootwait/rootwait modules-load=dwc2,g_ether/' /mnt/cmdline.txt

# Verify
grep dwc2 /mnt/config.txt
grep g_ether /mnt/cmdline.txt
```

## Step 3: Configure Static USB0 IP on Pi

```bash
# Mount rootfs
sudo mount /dev/sdb2 /mnt2

# Add USB0 config to dhcpcd.conf
sudo tee -a /mnt2/etc/dhcpcd.conf << 'EOF'

# USB Ethernet Gadget
interface usb0
static ip_address=192.168.7.2/24
EOF

sudo umount /mnt2
sudo umount /mnt
```

## Step 4: Configure Host Side

After booting the Pi with these changes, configure the host computer:

### Linux Host (our case)
```bash
# After connecting Pi via USB, a new interface should appear
ip link show
# Look for: usb0, enx..., or enp... — the Pi's Ethernet gadget

# Assign static IP to the host side
sudo ip addr add 192.168.7.1/24 dev usb0
sudo ip link set usb0 up

# Test
ping -c 3 192.168.7.2
# Expected: replies from Pi

# SSH
ssh pi@192.168.7.2
```

### Persistent Config (NetworkManager)
```bash
# Create connection for the USB gadget
nmcli connection add \
    type ethernet \
    ifname usb0 \
    con-name pi-zero-usb \
    ipv4.addresses 192.168.7.1/24 \
    ipv4.method manual

nmcli connection up pi-zero-usb
```

## Step 5: Enable Internet Sharing (Optional)

To give the Pi internet through your computer's connection:

```bash
# Enable IP forwarding
sudo sysctl -w net.ipv4.ip_forward=1

# NAT the USB interface through your main interface (wlp61s0)
sudo iptables -t nat -A POSTROUTING -o wlp61s0 -j MASQUERADE
sudo iptables -A FORWARD -i usb0 -o wlp61s0 -j ACCEPT
sudo iptables -A FORWARD -i wlp61s0 -o usb0 -m state --state RELATED,ESTABLISHED -j ACCEPT
```

## Troubleshooting

### No usb0 Interface on Host
```bash
# Check kernel module loaded
lsmod | grep cdc_ether
# If not: sudo modprobe cdc_ether

# Check dmesg for gadget detection
sudo dmesg | tail -20 | grep -i "ether\|gadget\|rndis\|cdc"
```

### Wrong cable/port
Ensure USB cable is connected to the **inner** micro USB port (labeled "USB"), NOT the outer power port.

### Windows/macOS Hosts
- **Windows**: May need RNDIS driver installed (automatic on Win10+)
- **macOS**: Works natively, interface appears as "RNDIS/Ethernet Gadget" in Network prefs

## Deliverable
- [ ] USB Ethernet gadget enabled on Pi
- [ ] Host can ping 192.168.7.2
- [ ] Host can SSH via USB (192.168.7.2)
- [ ] NetworkManager connection saved for persistence
