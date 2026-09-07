# Pi-hole on Raspberry Pi Zero 2 W — OpenSpec

## Status: Active — Board Diagnosis Phase
**Network**: 192.168.1.0/24 (Zyxel router at .1 → Deco Mesh X50 extends range)
**WiFi**: `FULALA` (2.4GHz, password: 88888888)
**Pi-hole IP**: 192.168.1.250
**Strategy**: Pi-hole DHCP server (router DHCP disabled)
**Connection**: WiFi (`FULALA`) primary + USB Ethernet gadget fallback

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

1. **WiFi band confirmed** — `家里网络` (2.4GHz, -66 dBm) is the main network. Guest network `TP-Link_Guest_2B57` (2.4GHz, -83 dBm) is too weak for Pi Zero 2 W's on-board antenna. Use `家里网络`.

2. **No SD card = nothing works** — Pi Zero 2 W has zero onboard storage.

3. **Two DHCP servers = broken network** — Must disable router DHCP when enabling Pi-hole DHCP.

4. **Verify boot partition after flashing** — Newer rpi-imager uses cloud-init (`network-config` + `user-data`) instead of `firstrun.sh`. Before first boot, mount the boot partition and verify:
   ```bash
   diskutil list | grep -A5 external   # find the disk (e.g., /dev/disk12)
   diskutil mount /dev/disk12s1         # mount bootfs
   cat /Volumes/bootfs/network-config   # confirm WiFi SSID is correct
   cat /Volumes/bootfs/user-data        # confirm hostname, SSH enabled
   touch /Volumes/bootfs/ssh            # belt-and-suspenders SSH enable
   diskutil unmount /Volumes/bootfs
   ```

5. **First boot takes 3-5 minutes** — Pi Zero 2 W runs cloud-init (hostname, WiFi, user, SSH keys) on top of filesystem resize. Don't panic if it's not on the network at 90s.

6. **Guest WiFi isolation breaks SSH** — If the Pi connects to a guest network with client isolation enabled, you won't be able to reach it from other devices on the same WiFi. The fix: **enable USB Ethernet gadget on EVERY flash** so you can always SSH via USB cable regardless of WiFi state.

7. **Micro USB cable MUST have data lines** — Most charging-only cables (like those from battery packs) only connect power pins. The Pi will get power (LED blinks) but won't appear as a USB device. Use a known data cable (phone sync cable, "charge & sync" labeled). Test by plugging an Android phone — if it doesn't show in Finder/System Info, it's power-only.

8. **Pi Zero 2 W needs `dr_mode=peripheral`** — When enabling USB gadget mode, add `dtoverlay=dwc2,dr_mode=peripheral` to `/boot/firmware/config.txt` (not just `dtoverlay=dwc2`). Without `dr_mode=peripheral`, the USB port may stay in host mode.

9. **Guest WiFi = unreliable for Pi** — Guest networks often have captive portals, client isolation, and weak signal. Always use the main WiFi SSID. Guest network `TP-Link_Guest_2B57` was -83 dBm (too weak for Pi Zero 2 W's tiny antenna). Main network `家里网络` is -66 dBm.

10. **Cloud-init only runs on first boot** — Changing `network-config` or `user-data` on the boot partition won't re-apply unless you change the `instance-id` in `meta-data` (append `-v2`, etc.). This forces cloud-init to treat the next boot as a new instance.

---

## Boot Failure Diagnosis

When the Pi blinks but never appears on the network:

```bash
# 1. Verify the Pi is even in the router's DHCP client list
#    http://192.168.1.1 → DHCP Clients / Connected Devices
#    Look for MAC prefixes: B8:27:EB, DC:A6:32, E4:5F:01, 28:CD:C1

# 2. Check ARP table on your Mac
arp -a | grep -iE "b8:27:eb|dc:a6:32|e4:5f:01|28:cd:c1"

# 3. Verify boot partition config (mount SD card back on Mac)
diskutil mount /dev/disk12s1
cat /Volumes/bootfs/network-config   # correct SSID + password?
cat /Volumes/bootfs/user-data        # ssh enabled? hostname?
cat /Volumes/bootfs/meta-data        # instance-id fresh?
diskutil unmount /Volumes/bootfs

# 4. Check for boot logs (requires ext4 read support)
#    Install ext4fuse: brew install ext4fuse
#    Mount rootfs read-only and check /var/log/
```

**LED Blinking = Power + SD Activity ONLY** — does NOT mean the OS booted. Could be:
- Kernel panic during init
- WiFi firmware failed to load
- Power brownout (USB port can't supply enough current for boot + WiFi)

**Test the board**: Re-flash with correct WiFi settings in Raspberry Pi Imager directly. If it still doesn't appear, try a different SD card. If that also fails, the Pi board may be defective.

---

## USB Gadget Fallback (Bootstrap Escape Hatch)

When WiFi fails (guest isolation, wrong password, 5GHz-only), connect directly via USB:

```bash
# After flashing, mount boot partition and enable gadget:
diskutil mount /dev/disk12s1

# 1. Add to config.txt:
echo "dtoverlay=dwc2" >> /Volumes/bootfs/config.txt

# 2. Modify cmdline.txt (add after rootwait):
# sed on macOS: 
sed -i '' 's/rootwait/rootwait modules-load=dwc2,g_ether/' /Volumes/bootfs/cmdline.txt

# 3. Add usb0 to network-config (static IP 192.168.7.2)
# Edit /Volumes/bootfs/network-config, add under ethernets:
#     usb0:
#       addresses:
#       - 192.168.7.2/24
#       optional: true

diskutil unmount /Volumes/bootfs
```

**After boot**, connect Pi's **inner USB port** to your Mac. The Pi appears as a network device:

```bash
# Configure Mac side
sudo ifconfig enX 192.168.7.1/24   # replace enX with the new interface

# SSH in
ssh pi@192.168.7.2
```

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
- `WIFI_PASS` — `5438364723!?$@` (see `.env.local`)
- `ADMIN_PASSWORD` — Pi-hole web admin password
- Adjust `PI_STATIC_IP` if 192.168.1.250 conflicts
- `WIFI_SSID` — `家里网络` (main, not guest)
