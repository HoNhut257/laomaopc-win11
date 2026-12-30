#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Vui long chay bang quyen root: sudo ./build.sh"
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AIROOTFS="$SCRIPT_DIR/airootfs"

echo "==> [1/3] Thiet lap danh sach trang dich vu nen cot loi..."
mkdir -p "$AIROOTFS/etc/systemd/system/multi-user.target.wants"
mkdir -p "$AIROOTFS/etc/systemd/system/bluetooth.target.wants"

ln -sf /usr/lib/systemd/system/NetworkManager.service \
  "$AIROOTFS/etc/systemd/system/multi-user.target.wants/NetworkManager.service"

ln -sf /usr/lib/systemd/system/bluetooth.service \
  "$AIROOTFS/etc/systemd/system/bluetooth.target.wants/bluetooth.service"

ln -sf /usr/lib/systemd/system/sddm.service \
  "$AIROOTFS/etc/systemd/system/display-manager.service"

find "$SCRIPT_DIR" -type f \( -name "*.sh" -o -name "*.conf" -o -name "laomaopc-*" \) -exec sed -i 's/\r$//' {} +
chmod +x "$AIROOTFS/usr/local/bin/"*

echo "==> [2/3] Don thu muc build cu..."
rm -rf "$SCRIPT_DIR/work" "$SCRIPT_DIR/out"

echo "==> [3/3] Bat dau dong goi Laomaopc OS (.iso)..."
mkarchiso -v -w "$SCRIPT_DIR/work" -o "$SCRIPT_DIR/out" "$SCRIPT_DIR"

echo "==> Hoan tat! Tep ISO da san sang trong thu muc: $SCRIPT_DIR/out/"
ls -lh "$SCRIPT_DIR/out/"
