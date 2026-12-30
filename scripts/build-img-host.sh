#!/usr/bin/env bash
set -euo pipefail

IMG_NAME="laomaopc-v0.1-win11-disk.img"
IMG_SIZE="18G"
MNT_DIR="/mnt/laomao"
WORKSPACE="$(pwd)"

echo "==> [1/6] Tao tep anh dia tho $IMG_SIZE..."
rm -f "$IMG_NAME" "$IMG_NAME.xz"
truncate -s "$IMG_SIZE" "$IMG_NAME"

echo "==> [2/6] Chia phan vung GPT: 1GB EFI + Btrfs..."
sgdisk -Z "$IMG_NAME"
sgdisk -n 1:0:+1G -t 1:ef00 -c 1:"LAOMAOPC_EFI" "$IMG_NAME"
sgdisk -n 2:0:0   -t 2:8300 -c 2:"LAOMAOPC_ROOT" "$IMG_NAME"

LOOP_DEV=$(losetup --show -fP "$IMG_NAME")
trap 'umount -R "$MNT_DIR" 2>/dev/null || true; losetup -d "$LOOP_DEV" 2>/dev/null || true' EXIT

partprobe "$LOOP_DEV" || true
sleep 2

EFI_PART="${LOOP_DEV}p1"
ROOT_PART="${LOOP_DEV}p2"

echo "==> [3/6] Dinh dang FAT32 & Btrfs (Subvolumes)..."
mkfs.fat -F32 -n LAO_EFI "$EFI_PART"
mkfs.btrfs -f -L LAOMAOPC "$ROOT_PART"

mkdir -p "$MNT_DIR"
mount "$ROOT_PART" "$MNT_DIR"
btrfs subvolume create "$MNT_DIR/@"
btrfs subvolume create "$MNT_DIR/@home"
btrfs subvolume create "$MNT_DIR/@cache"
btrfs subvolume create "$MNT_DIR/@log"
umount "$MNT_DIR"

BTRFS_OPTS="noatime,compress=zstd:3,space_cache=v2"
mount -o "subvol=@,$BTRFS_OPTS" "$ROOT_PART" "$MNT_DIR"
mkdir -p "$MNT_DIR"/{boot/efi,home,var/cache,var/log}
mount -o "subvol=@home,$BTRFS_OPTS" "$ROOT_PART" "$MNT_DIR/home"
mount -o "subvol=@cache,$BTRFS_OPTS" "$ROOT_PART" "$MNT_DIR/var/cache"
mount -o "subvol=@log,$BTRFS_OPTS" "$ROOT_PART" "$MNT_DIR/var/log"
mount "$EFI_PART" "$MNT_DIR/boot/efi"

EFI_UUID=$(blkid -s UUID -o value "$EFI_PART")
ROOT_UUID=$(blkid -s UUID -o value "$ROOT_PART")

echo "==> [4/6] Cai dat Laomaopc Win11 Gaming ben trong container Arch..."
mkdir -p /tmp/pacman-pkgcache
docker run --rm --privileged \
  -v /dev:/dev \
  -v "$MNT_DIR:$MNT_DIR" \
  -v "$WORKSPACE:/workspace" \
  -v /tmp/pacman-pkgcache:/var/cache/pacman/pkg \
  -e MNT_DIR="$MNT_DIR" \
  -e EFI_UUID="$EFI_UUID" \
  -e ROOT_UUID="$ROOT_UUID" \
  archlinux:latest \
  bash /workspace/scripts/install-in-container.sh

rm -rf /tmp/pacman-pkgcache

echo "==> [5/6] Thao gan o dia an toan..."
sync
umount -R "$MNT_DIR"
losetup -d "$LOOP_DEV"
trap - EXIT

echo "==> [6/6] Nen anh dia thanh ${IMG_NAME}.xz..."
mkdir -p out
xz -T0 -6 -v "$IMG_NAME"
mv "${IMG_NAME}.xz" "out/${IMG_NAME}.xz"
sha256sum "out/${IMG_NAME}.xz" > "out/${IMG_NAME}.xz.sha256"
ls -lh out/
