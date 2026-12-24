#!/usr/bin/env bash
# Reclaim runner disk space and configure fast /mnt workspace + optional swap.
set -euo pipefail

echo "=== Disk before cleanup ==="
df -h

# Strip heavy preinstalled SDKs not needed for Android recovery builds
sudo rm -rf \
  /usr/share/dotnet \
  /opt/ghc \
  /usr/local/share/boost \
  /usr/local/lib/android \
  /usr/local/lib/node_modules \
  /opt/hostedtoolcache/CodeQL \
  /opt/hostedtoolcache/go \
  /opt/hostedtoolcache/Ruby \
  /opt/hostedtoolcache/PyPy \
  /usr/share/swift \
  /usr/local/.ghcup \
  2>/dev/null || true

# Prune pre-pulled docker images if docker exists
if command -v docker >/dev/null 2>&1; then
  sudo docker system prune -af >/dev/null 2>&1 || true
fi

# Add 8 GB swap on hosts with < 12 GB RAM (e.g. CircleCI medium/large)
total_kb="$(awk '/MemTotal/ {print $2}' /proc/meminfo)"
if (( total_kb < 12000000 )) && ! swapon --show | grep -q '/swapfile'; then
  swap_target="/swapfile"
  if [[ -d /mnt && $(df -BG /mnt | awk 'NR==2 {gsub("G",""); print $4}') -ge 12 ]]; then
    swap_target="/mnt/swapfile"
  fi
  echo "Provisioning 8G swap at ${swap_target} (RAM=$((total_kb / 1024))MB)..."
  sudo fallocate -l 8G "$swap_target" || sudo dd if=/dev/zero of="$swap_target" bs=1M count=8192 status=none
  sudo chmod 600 "$swap_target"
  sudo mkswap "$swap_target" >/dev/null
  sudo swapon "$swap_target"
fi

echo "=== Disk after cleanup ==="
df -h
free -h
