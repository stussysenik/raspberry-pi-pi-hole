#!/bin/bash
# Fix Pi Zero 2 W USB gadget config
# Adds dtoverlay=dwc2,dr_mode=peripheral under [all] in config.txt

set -e

echo "Mounting SD card boot partition..."
udisksctl mount -b /dev/sdb1

# Find mount point
M=$(find /media/senik /run/media/senik -name config.txt 2>/dev/null | head -1 | xargs dirname)
echo "Mounted at: $M"

# Fix config.txt using Python with the mount path passed as argument
python3 - "$M" << 'PYEOF'
import sys

mount = sys.argv[1]
config_path = mount + "/config.txt"

with open(config_path, "r") as f:
    content = f.read()

# Remove ALL existing dtoverlay=dwc2 lines (avoids duplicates)
lines = [l for l in content.split("\n") if "dtoverlay=dwc2" not in l]

# Add correct overlay under [all]
new_content = "\n".join(lines).rstrip() + "\n\n[all]\ndtoverlay=dwc2,dr_mode=peripheral\n"

with open(config_path, "w") as f:
    f.write(new_content)

print("Fixed: added dtoverlay=dwc2,dr_mode=peripheral under [all]")
PYEOF

echo "Unmounting..."
udisksctl unmount -b /dev/sdb1

echo "Done! SD card ready."
