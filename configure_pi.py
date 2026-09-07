#!/usr/bin/env python3
"""Configure Raspberry Pi SD card for headless Pi-hole setup.

Reads network settings from .env file (or environment variables).
Usage: python3 configure_pi.py [--dry-run]
"""

import os
import subprocess
import uuid
import sys


def load_env(env_path=".env"):
    """Load .env file into os.environ. Overwrites existing vars."""
    if not os.path.isfile(env_path):
        print(f"WARNING: {env_path} not found, using defaults/environment")
        return
    with open(env_path) as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            if "=" not in line:
                continue
            key, _, val = line.partition("=")
            key = key.strip()
            val = val.strip().strip('"').strip("'")
            os.environ[key] = val


# --- Defaults (overridden by .env or env vars) ---
DEFAULTS = {
    "WIFI_SSID": "TP-Link_Guest_2B57",
    "WIFI_PASSWORD": "",
    "PI_STATIC_IP": "192.168.1.250",
    "PI_HOSTNAME": "pihole",
    "ROUTER_IP": "192.168.1.1",
    "COUNTRY_CODE": "CZ",
    "BOOT_DEV": "/dev/sdb1",
    "ROOT_DEV": "/dev/sdb2",
    "MOUNT_BOOT": "/mnt/pi_boot",
    "MOUNT_ROOT": "/mnt/pi_root",
}


def get(key):
    """Get config value: env var > .env > default."""
    return os.environ.get(key) or DEFAULTS.get(key, "")


def run(cmd, dry=False):
    if dry:
        print(f"[DRY] Would run: {cmd}")
        return ""
    print(f"Run: {cmd}")
    result = subprocess.run(cmd, shell=True, capture_output=True, text=True)
    if result.returncode != 0:
        print(f"Error: {result.stderr.strip()}")
    return result.stdout


def configure_boot(mount, dry=False):
    print("=== Boot partition ===")
    # SSH
    ssh_path = os.path.join(mount, "ssh")
    if dry:
        print(f"[DRY] touch {ssh_path}")
    else:
        run(f"sudo touch {ssh_path}")

    # config.txt — dwc2 overlay for USB gadget
    # CRITICAL: dr_mode=peripheral forces USB into gadget mode (Pi Zero 2 W specific)
    config_path = os.path.join(mount, "config.txt")
    if not dry:
        with open(config_path, "r") as f:
            content = f.read()
        if "dtoverlay=dwc2" not in content:
            # Add under [all] section so it applies to ALL Pi models including Zero 2 W
            run(f"echo '' | sudo tee -a {config_path}")
            run(f"echo '[all]' | sudo tee -a {config_path}")
            run(f"echo 'dtoverlay=dwc2,dr_mode=peripheral' | sudo tee -a {config_path}")
        elif "dr_mode=peripheral" not in content:
            # Overlay exists but missing dr_mode — fix it in place
            run(f"sudo sed -i 's/dtoverlay=dwc2/dtoverlay=dwc2,dr_mode=peripheral/' {config_path}")
    else:
        print(f"[DRY] Ensure 'dtoverlay=dwc2,dr_mode=peripheral' under [all] in {config_path}")

    # cmdline.txt — g_ether for USB Ethernet gadget
    cmdline_path = os.path.join(mount, "cmdline.txt")
    if not dry:
        with open(cmdline_path, "r") as f:
            line = f.read().strip()
        if "modules-load=dwc2,g_ether" not in line:
            new_line = line.replace("rootwait", "rootwait modules-load=dwc2,g_ether")
            run(f"echo '{new_line}' | sudo tee {cmdline_path}")
    else:
        print(f"[DRY] Add modules-load=dwc2,g_ether to {cmdline_path}")

    # WiFi via wpa_supplicant.conf (Bookworm auto-converts to NM profile)
    ssid = get("WIFI_SSID")
    psk = get("WIFI_PASSWORD")
    country = get("COUNTRY_CODE")
    wpa_conf = f"""ctrl_interface=DIR=/var/run/wpa_supplicant GROUP=netdev
update_config=1
country={country}

network={{
    ssid="{ssid}"
    psk="{psk}"
    key_mgmt=WPA-PSK
}}
"""
    wpa_path = os.path.join(mount, "wpa_supplicant.conf")
    if dry:
        print(f"[DRY] write {wpa_path}")
    else:
        run(f"echo '{wpa_conf}' | sudo tee {wpa_path}", dry=dry)
        run(f"sudo chmod 600 {wpa_path}")

    # hostname
    hostname = get("PI_HOSTNAME")
    hn_path = os.path.join(mount, "hostname")
    if dry:
        print(f"[DRY] echo {hostname} > {hn_path}")
    else:
        run(f"echo '{hostname}' | sudo tee {hn_path}", dry=dry)


def configure_rootfs(mount, dry=False):
    print("=== Root filesystem ===")
    ssid = get("WIFI_SSID")
    psk = get("WIFI_PASSWORD")
    if not psk:
        print("WARNING: WIFI_PASSWORD is empty — open network assumed")

    # WiFi NM profile (belt-and-suspenders with wpa_supplicant.conf above)
    wifi_uuid = str(uuid.uuid4())
    wifi_conn = f"""[connection]
id={ssid}
uuid={wifi_uuid}
type=wifi
interface-name=wlan0

[wifi]
mode=infrastructure
ssid={ssid}

[wifi-security]
auth-alg=open
key-mgmt=wpa-psk
psk={psk}

[ipv4]
method=auto

[ipv6]
addr-gen-mode=stable-privacy
method=auto
"""
    nm_dir = os.path.join(mount, "etc/NetworkManager/system-connections")
    wifi_path = os.path.join(nm_dir, f"{ssid}.nmconnection")
    if dry:
        print(f"[DRY] write {wifi_path}")
    else:
        run(f"sudo mkdir -p {nm_dir}")
        run(f"echo '{wifi_conn}' | sudo tee {wifi_path}")
        run(f"sudo chmod 600 {wifi_path}")
        run(f"sudo chown root:root {wifi_path}")

    # USB gadget link-local (usb0)
    usb_uuid = str(uuid.uuid4())
    usb_conn = f"""[connection]
id=usb0
uuid={usb_uuid}
type=ethernet
interface-name=usb0

[ethernet]

[ipv4]
method=link-local

[ipv6]
addr-gen-mode=stable-privacy
method=auto
"""
    usb_path = os.path.join(nm_dir, "usb0.nmconnection")
    if dry:
        print(f"[DRY] write {usb_path}")
    else:
        run(f"echo '{usb_conn}' | sudo tee {usb_path}")
        run(f"sudo chmod 600 {usb_path}")
        run(f"sudo chown root:root {usb_path}")


def main():
    load_env()

    if len(sys.argv) > 1 and sys.argv[1] == "--dry-run":
        dry = True
        print("=== DRY RUN MODE ===")
    else:
        dry = False

    boot_dev = get("BOOT_DEV")
    root_dev = get("ROOT_DEV")
    mount_boot = get("MOUNT_BOOT")
    mount_root = get("MOUNT_ROOT")

    print(f"WiFi SSID:  {get('WIFI_SSID')}")
    print(f"Static IP:  {get('PI_STATIC_IP')}")
    print(f"Hostname:   {get('PI_HOSTNAME')}")
    print(f"Boot dev:   {boot_dev}")
    print(f"Root dev:   {root_dev}")
    print()

    try:
        if not dry:
            run(f"sudo mkdir -p {mount_boot} {mount_root}")
            run(f"sudo mount {boot_dev} {mount_boot}")
            run(f"sudo mount {root_dev} {mount_root}")

        configure_boot(mount_boot, dry=dry)
        configure_rootfs(mount_root, dry=dry)

        print("\nConfiguration complete!")
    finally:
        if not dry:
            run(f"sudo umount {mount_boot}")
            run(f"sudo umount {mount_root}")
            run(f"sudo rmdir {mount_boot} {mount_root}")
            run("sync")


if __name__ == "__main__":
    main()
