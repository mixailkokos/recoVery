#!/usr/bin/env bash
# Reclaim runner disk space and configure fast /mnt workspace + optional swap.
set -euo pipefail

echo "=== Disk before cleanup ==="
df -h

# Strip heavy preinstalled SDKs not needed for Android recovery builds
sudo rm -rf \
  /usr/share/dotnet /usr/local/lib/android /opt/ghc /usr/local/.ghcup \
  /opt/hostedtoolcache /usr/share/swift /usr/local/share/boost /usr/local/julia* \
  /opt/az /usr/share/miniconda /usr/local/share/miniconda /opt/microsoft \
  /usr/local/share/powershell /usr/share/kotlin /usr/local/share/chromium \
  /opt/google/chrome* /usr/lib/firefox /usr/local/share/phantomjs* \
  /usr/local/lib/node_modules \
  2>/dev/null || true

# Prune pre-pulled docker images if docker exists
if command -v docker >/dev/null 2>&1; then
  sudo docker system prune -af >/dev/null 2>&1 || true
fi

# Add an 8 GB swap file when the host does not already have enough swap
total_swap_kb="$(awk '/SwapTotal/ {print $2}' /proc/meminfo)"
if (( total_swap_kb < 8000000 )) && ! swapon --show | grep -q '/swapfile-recovery'; then
  swap_target="/swapfile-recovery"
  echo "Provisioning 8G swap at ${swap_target}..."
  sudo rm -f "$swap_target"
  if ! sudo fallocate -l 8G "$swap_target" 2>/dev/null; then
    sudo dd if=/dev/zero of="$swap_target" bs=1M count=8192 status=none
  fi
  sudo chmod 600 "$swap_target"
  sudo mkswap "$swap_target" >/dev/null
  sudo swapon "$swap_target"
fi

echo "=== Disk after cleanup ==="
df -h
free -h
