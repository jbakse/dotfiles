#!/bin/sh
# One-time install, run as root inside the NixOS installer in the fresh VM.
# ERASES the VM's virtual disk and installs the flake next to this script.
# Usage: sh install.sh            (QEMU-based VMs: /dev/vda)
#        DISK=/dev/nvme0n1 sh install.sh   (VMware Fusion)
set -eu

DISK=${DISK:-/dev/vda}
case "$DISK" in *[0-9]) P=p ;; *) P= ;; esac # nvme0n1 -> nvme0n1p1
HERE=$(cd "$(dirname "$0")" && pwd)

if [ ! -b "$DISK" ] || ! grep -qiE "qemu|vmware" /sys/class/dmi/id/sys_vendor 2>/dev/null; then
  echo "This does not look like a VM ($DISK missing, or not QEMU/VMware). Stopping." >&2
  exit 1
fi

umount -R /mnt 2>/dev/null || true # in case of a rerun

parted -s "$DISK" -- mklabel gpt \
  mkpart ESP fat32 1MiB 513MiB set 1 esp on \
  mkpart nixos ext4 513MiB 100%
udevadm settle
mkfs.fat -F 32 -n ESP "${DISK}${P}1"
mkfs.ext4 -F -L nixos "${DISK}${P}2"
udevadm settle

mount /dev/disk/by-label/nixos /mnt
mkdir -p /mnt/boot
mount -o umask=077 /dev/disk/by-label/ESP /mnt/boot

nixos-install --flake "$HERE#linux" --no-root-passwd
echo "Installed. Power off, eject the installer image, and start the VM again."
