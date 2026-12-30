#!/usr/bin/env bash
set -euo pipefail
systemctl enable power-profiles-daemon.service 2>/dev/null || true
if [[ -f /etc/laomaopc-os-release ]]; then
    cp -f /etc/laomaopc-os-release /usr/lib/os-release
    cp -f /etc/laomaopc-os-release /etc/os-release
fi
