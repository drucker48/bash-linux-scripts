#!/bin/bash

# Ensure the script is run as root
if [[ $EUID -ne 0 ]]; then
   echo "This script must be run as root" 
   exit 1
fi

# Install necessary packages if not already installed
apt-get update
apt-get install -y cryptsetup lvm2

# Check if the hard drive is connected and available
fdisk -l
read -p "Enter the device name (e.g., /dev/sdb): " device

if [ ! -b "$device" ]; then
   echo "Invalid device name or device not available"
   exit 1
fi

# Encrypt the hard drive
cryptsetup luksFormat "$device"

# Open the encrypted device
cryptsetup luksOpen "$device" encrypted_disk

# Create physical volume
pvcreate /dev/mapper/encrypted_disk

# Create volume group
vgcreate vg_encrypted_disk /dev/mapper/encrypted_disk

# Create logical volume
lvcreate -l 100%FREE -n lv_encrypted_disk vg_encrypted_disk

# Format the logical volume with a file system (e.g., ext4)
mkfs.ext4 /dev/vg_encrypted_disk/lv_encrypted_disk

# Mount the encrypted drive
mount /dev/vg_encrypted_disk/lv_encrypted_disk /mnt

# Update /etc/crypttab for automatic decryption at boot
echo "encrypted_disk $device none luks" >> /etc/crypttab

# Update /etc/fstab for automatic mounting at boot
echo "/dev/mapper/vg_encrypted_disk-lv_encrypted_disk /mnt ext4 defaults 0 0" >> /etc/fstab

# Display completion message
echo "Encryption and mounting complete. The encrypted drive is mounted at /mnt."
