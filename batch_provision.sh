#!/bin/bash
# Batch Node Provisioner
# Usage: sudo ./batch_provision.sh [ID]
# Example: sudo ./batch_provision.sh 96
# This script automates the mount/provision/unmount lifecycle for one node image.

if [[ $EUID -ne 0 ]]; then
   echo "Error: This script must be run as root (sudo)."
   exit 1
fi

ID=$1
if [[ -z "$ID" ]]; then
    echo "Usage: sudo ./batch_provision.sh [ID_NUMBER]"
    echo "Example: sudo ./batch_provision.sh 96"
    exit 1
fi

# 1. Variables (override prefixes and mask via environment if your site differs)
GOLDEN_IMAGE="${GOLDEN_IMAGE:-golden.img}"
WLAN_PREFIX="${WLAN_PREFIX:-10.189.204}"
ETH_PREFIX="${ETH_PREFIX:-10.189.205}"
export NETMASK="${NETMASK:-24}"
MOUNT_POINT="/mnt/rpi_rootfs"
TARGET_HOSTNAME="node-$ID"
WLAN_IP="$WLAN_PREFIX.$ID"
ETH_IP="$ETH_PREFIX.$ID"
TARGET_IMAGE="node-$ID.img"

echo "--- Batch Production: $TARGET_HOSTNAME ---"

# 2. Safety Check: Is something already mounted?
if mountpoint -q "$MOUNT_POINT"; then
    echo "[!] Cleaning up previous mount..."
    umount "$MOUNT_POINT"
fi

# 3. Create Node-Specific Image
echo "[*] Creating image copy: $TARGET_IMAGE..."
cp "$GOLDEN_IMAGE" "$TARGET_IMAGE"

# 4. Mount Logistics
echo "[*] Mapping loop device..."
LOOP_DEV=$(losetup -P -f --show "$TARGET_IMAGE")
if [ -z "$LOOP_DEV" ]; then
    echo "[!] Error: Failed to setup loop device."
    exit 1
fi

echo "[*] Mounting $LOOP_DEV partition 2 to $MOUNT_POINT..."
mount "${LOOP_DEV}p2" "$MOUNT_POINT"

# 5. Execute Provisioning
# We call provision_image.sh to apply the /22 addressing logic
if [ -f "./provision_image.sh" ]; then
    chmod +x ./provision_image.sh
    ./provision_image.sh "$TARGET_HOSTNAME" "$WLAN_IP" "$ETH_IP"  # mask/gateways via NETMASK/GATEWAY_* env
else
    echo "[!] Error: provision_image.sh not found in current directory."
    umount "$MOUNT_POINT"
    losetup -d "$LOOP_DEV"
    exit 1
fi

# 6. Cleanup
echo "[*] Finalizing image and unmounting..."
sync
umount "$MOUNT_POINT"
losetup -d "$LOOP_DEV"

echo "------------------------------------------------"
echo "[+] SUCCESS: $TARGET_IMAGE is ready for flashing."
echo "[+] Identity: $TARGET_HOSTNAME"
echo "[+] Network:  $WLAN_IP / $ETH_IP (/$NETMASK)"
echo "------------------------------------------------"
