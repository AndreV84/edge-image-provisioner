#!/bin/bash
# Node Image Provisioning Utility
# Usage: sudo ./provision_image.sh [hostname] [wireless_ip] [wired_ip]
# Example: sudo ./provision_image.sh node-96 10.189.204.96 10.189.205.96

if [[ $EUID -ne 0 ]]; then
   echo "This script must be run as root (sudo)."
   exit 1
fi

# Configuration
MOUNT_POINT="/mnt/rpi_rootfs"
HOSTNAME=${1:-"node-96"}
WLAN_IP=${2:-"10.189.204.96"}
ETH_IP=${3:-"10.189.205.96"}
NETMASK="${NETMASK:-24}"
GATEWAY_WLAN="${GATEWAY_WLAN:-10.189.204.1}"
GATEWAY_ETH="${GATEWAY_ETH:-10.189.205.1}"

# Verify Mount Point
if ! mountpoint -q "$MOUNT_POINT"; then
    echo "Error: $MOUNT_POINT is not mounted. Please mount Partition 2 of your loop device first."
    exit 1
fi

echo "--- Provisioning Node: $HOSTNAME ---"

# 1. Update Hostname
echo "Updating /etc/hostname..."
echo "$HOSTNAME" > "$MOUNT_POINT/etc/hostname"

# 2. Update Hosts file (Replace any previous node name with the new hostname)
echo "Updating /etc/hosts..."
sed -i "s/127.0.1.1.*/127.0.1.1\t$HOSTNAME/g" "$MOUNT_POINT/etc/hosts"

# 3. Update Wireless Connection (preconfigured.nmconnection)
WLAN_FILE="$MOUNT_POINT/etc/NetworkManager/system-connections/preconfigured.nmconnection"
if [ -f "$WLAN_FILE" ]; then
    echo "Updating Wireless IP to $WLAN_IP..."
    # Update the address1 line under [ipv4] using /24 subnet mask
    sed -i "/^\[ipv4\]/,/^\[/ s|address1=.*|address1=$WLAN_IP/$NETMASK,$GATEWAY_WLAN|" "$WLAN_FILE"
    chmod 600 "$WLAN_FILE"
else
    echo "Warning: Wireless connection file not found at $WLAN_FILE"
fi

# 4. Update Wired Connection (Wired.nmconnection)
ETH_FILE="$MOUNT_POINT/etc/NetworkManager/system-connections/Wired.nmconnection"
if [ -f "$ETH_FILE" ]; then
    echo "Updating Wired IP to $ETH_IP..."
    # Update the address1 line under [ipv4] using /24 subnet mask
    sed -i "/^\[ipv4\]/,/^\[/ s|address1=.*|address1=$ETH_IP/$NETMASK,$GATEWAY_ETH|" "$ETH_FILE"
    chmod 600 "$ETH_FILE"
else
    echo "Warning: Wired connection file not found at $ETH_FILE"
fi

echo "--- Provisioning Complete ---"
echo "You can now: sudo umount $MOUNT_POINT && sudo losetup -d /dev/loop0"
