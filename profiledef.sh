#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="laomaopc"
iso_label="LAOMAOPC_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="Laomaopc Project"
iso_application="Laomaopc Entertainment & Gaming OS"
iso_version="v0.1"
install_dir="laomaopc"
buildmodes=('iso')
bootmodes=('uefi-x64.systemd-boot.esp' 'uefi-x64.systemd-boot.eltorito')
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15' '-b' '1M')
bootstrap_tarball_compression=('zstd' '-c' '-T0' '--auto-threads=logical' '--long' '-19')

file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/gshadow"]="0:0:400"
  ["/etc/sudoers.d/wheel"]="0:0:440"
  ["/home/laomao"]="1000:1000:750"
  ["/usr/local/bin/laomaopc-gamemode"]="0:0:755"
  ["/usr/local/bin/laomaopc-mount-win"]="0:0:755"
)
