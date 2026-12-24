#!/usr/bin/env bash
# Inject maintainer username across TWRP, OrangeFox, SHRP, PBRP, and Lineage
# recovery build environments and device tree configs.
#
# Usage: source scripts/apply_maintainer.sh <maintainer> <device_tree_dir> [recovery_name]
set -euo pipefail

MAINTAINER="${1:?maintainer username required}"
DEVICE_TREE_DIR="${2:?device_tree_dir required}"
RECOVERY_NAME="${3:-}"

export RECOVERY_MAINTAINER="$MAINTAINER"
export OF_MAINTAINER="$MAINTAINER"
export SHRP_MAINTAINER="$MAINTAINER"
export PB_MAINTAINER="$MAINTAINER"
export TW_DEVICE_VERSION="${MAINTAINER}"
export FOX_BUILD_TYPE="${FOX_BUILD_TYPE:-Unofficial}"
export BUILD_USERNAME="$MAINTAINER"
export BUILD_HOSTNAME="recoVery-ci"
export KBUILD_BUILD_USER="$MAINTAINER"
export KBUILD_BUILD_HOST="recoVery-ci"

if [[ -n "$RECOVERY_NAME" ]]; then
  export FOX_VERSION="${FOX_VERSION:-$RECOVERY_NAME}"
fi

# Patch BoardConfig.mk defaults so makefiles that do not read env still pick it up
if [[ -f "${DEVICE_TREE_DIR}/BoardConfig.mk" ]]; then
  sed -i \
    -e "s|^RECOVERY_MAINTAINER[[:space:]]*?=.*|RECOVERY_MAINTAINER := ${MAINTAINER}|" \
    -e "s|^OF_MAINTAINER[[:space:]]*?=.*|OF_MAINTAINER := ${MAINTAINER}|" \
    -e "s|^SHRP_MAINTAINER[[:space:]]*?=.*|SHRP_MAINTAINER := ${MAINTAINER}|" \
    -e "s|^PB_MAINTAINER[[:space:]]*?=.*|PB_MAINTAINER := ${MAINTAINER}|" \
    -e "s|^TW_DEVICE_VERSION[[:space:]]*?=.*|TW_DEVICE_VERSION := ${MAINTAINER}|" \
    "${DEVICE_TREE_DIR}/BoardConfig.mk"
fi

echo "Maintainer configured: ${MAINTAINER}"
