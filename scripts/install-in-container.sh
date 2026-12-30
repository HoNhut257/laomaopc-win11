#!/usr/bin/env bash
set -euo pipefail

pacman-key --init
pacman-key --populate archlinux
pacman -Sy --noconfirm arch-install-scripts

mapfile -t PKGS < <(grep -Ev '^\s*(#|$|mkinitcpio-archiso)' /workspace/packages.x86_64)

echo "==> Dang cai dat ${#PKGS[@]} goi vao anh dia..."
pacstrap -K -c -C /workspace/pacman.conf "$MNT_DIR" "${PKGS[@]}"

echo "==> Ap dung cau hinh toi uu Laomaopc & Giao dien Win 11..."
cp /workspace/airootfs/etc/hostname "$MNT_DIR/etc/hostname"
cp /workspace/airootfs/etc/adjtime "$MNT_DIR/etc/adjtime"

mkdir -p "$MNT_DIR/etc/systemd" "$MNT_DIR/etc/sddm.conf.d" "$MNT_DIR/etc/sudoers.d" \
         "$MNT_DIR/etc/skel/.config" "$MNT_DIR/usr/local/bin" \
         "$MNT_DIR/etc/systemd/system" "$MNT_DIR/etc/mkinitcpio.conf.d" \
         "$MNT_DIR/etc/xdg/autostart" "$MNT_DIR/usr/share/applications" \
         "$MNT_DIR/usr/share/wallpapers/laomaopc"

cp /workspace/airootfs/etc/systemd/zram-generator.conf "$MNT_DIR/etc/systemd/"
cp /workspace/airootfs/etc/sddm.conf.d/autologin.conf "$MNT_DIR/etc/sddm.conf.d/"
cp /workspace/airootfs/etc/sudoers.d/wheel "$MNT_DIR/etc/sudoers.d/"
cp /workspace/airootfs/etc/skel/.config/baloofilerc "$MNT_DIR/etc/skel/.config/"
cp /workspace/airootfs/usr/local/bin/laomaopc-* "$MNT_DIR/usr/local/bin/"
cp /workspace/airootfs/etc/systemd/system/laomaopc-firstboot.service "$MNT_DIR/etc/systemd/system/"
cp /workspace/airootfs/etc/xdg/autostart/laomaopc-apply-win11.desktop "$MNT_DIR/etc/xdg/autostart/"
cp /workspace/airootfs/usr/share/applications/laomaopc-*.desktop "$MNT_DIR/usr/share/applications/"
cp /workspace/airootfs/usr/share/wallpapers/laomaopc/laomaopc-win11.svg "$MNT_DIR/usr/share/wallpapers/laomaopc/"

chmod 440 "$MNT_DIR/etc/sudoers.d/wheel"
chmod 755 "$MNT_DIR/usr/local/bin/"laomaopc-*

# Nap som driver USB 3.0 & Btrfs cho o gan ngoai
cat <<'EOF' > "$MNT_DIR/etc/mkinitcpio.conf.d/laomaopc.conf"
MODULES=(btrfs usbhid xhci_pci usb_storage uas)
HOOKS=(base udev microcode modconf kms keyboard keymap consolefont block filesystems)
COMPRESSION="zstd"
EOF

# Tao fstab chuan UUID
cat <<EOF > "$MNT_DIR/etc/fstab"
UUID=${ROOT_UUID} /          btrfs subvol=@,noatime,compress=zstd:3,space_cache=v2      0 0
UUID=${ROOT_UUID} /home      btrfs subvol=@home,noatime,compress=zstd:3,space_cache=v2  0 0
UUID=${ROOT_UUID} /var/cache btrfs subvol=@cache,noatime,compress=zstd:3,space_cache=v2 0 0
UUID=${ROOT_UUID} /var/log   btrfs subvol=@log,noatime,compress=zstd:3,space_cache=v2   0 0
UUID=${EFI_UUID}  /boot/efi  vfat  umask=0077                                           0 2
EOF

# Tham so nhan toi uu da man hinh Wayland + chong ngat dien USB
sed -i 's|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT="nvidia_drm.modeset=1 usbcore.autosuspend=-1 quiet"|' "$MNT_DIR/etc/default/grub"
sed -i 's|^GRUB_TIMEOUT=.*|GRUB_TIMEOUT=3|' "$MNT_DIR/etc/default/grub"
echo 'GRUB_DISABLE_OS_PROBER=true' >> "$MNT_DIR/etc/default/grub"

echo "==> Cau hinh tai khoan, cai bo Icon Win11 & Bootloader UEFI doc lap..."
arch-chroot "$MNT_DIR" /bin/bash -e <<'CHROOT'
ln -sf /usr/share/zoneinfo/Asia/Ho_Chi_Minh /etc/localtime
sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen
sed -i 's/^#vi_VN.UTF-8/vi_VN.UTF-8/' /etc/locale.gen
locale-gen
echo "LANG=en_US.UTF-8" > /etc/locale.conf

# Cai bo Icon Windows 11 (tu dong bo qua neu GitHub ban, dung Papirus-Dark thay the)
if git clone --depth 1 https://github.com/yeyushengfan258/Win11-icon-theme.git /tmp/win11-icons; then
  /tmp/win11-icons/install.sh -d /usr/share/icons -c dark -n Win11 || true
  rm -rf /tmp/win11-icons
fi

useradd -m -G wheel,video,audio,input -s /usr/bin/bash laomao
echo "laomao:laomao" | chpasswd
echo "root:laomao" | chpasswd
mkdir -p /home/laomao/.config
cp /etc/skel/.config/baloofilerc /home/laomao/.config/baloofilerc
chown -R laomao:laomao /home/laomao

systemctl enable NetworkManager.service
systemctl enable bluetooth.service
systemctl enable sddm.service
systemctl enable laomaopc-firstboot.service

mkinitcpio -P
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Laomaopc --removable --no-nvram
grub-mkconfig -o /boot/grub/grub.cfg
update-desktop-database /usr/share/applications || true
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo || true
rm -rf /var/cache/pacman/pkg/*
CHROOT
