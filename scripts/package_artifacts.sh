#!/usr/bin/env bash
# Package built recovery image into:
#   1. <recoveryname>-<kernelsha>.img        (+ .sha256)
#   2. <recoveryname>-<kernelsha>-AK3.zip    (+ .sha256) with custom banner
#   3. <recoveryname>-<kernelsha>.tar        (+ .sha256) Odin AP-flashable tar
#   4. SHA256SUMS.txt                        (combined verified manifest)
set -euo pipefail

RAW_IMG="${RAW_IMG:?RAW_IMG path is required}"
OUT_DIR="${OUT_DIR:?OUT_DIR path is required}"
RECOVERY_NAME="${RECOVERY_NAME:?RECOVERY_NAME is required}"
KERNEL_SHORT_SHA="${KERNEL_SHORT_SHA:?KERNEL_SHORT_SHA is required}"
KVER="${KVER:-4.19}"
MAINTAINER="${MAINTAINER:-varifocal}"
BANNER_SUBTITLE="${BANNER_SUBTITLE:-Exynos 850 (a12s / m12 / f12)}"
AK3_TEMPLATE_DIR="${AK3_TEMPLATE_DIR:?AK3_TEMPLATE_DIR is required}"
AK3_OVERLAY_DIR="${AK3_OVERLAY_DIR:?AK3_OVERLAY_DIR is required}"
PACKAGE_AK3_ZIP="${PACKAGE_AK3_ZIP:-true}"
PACKAGE_ODIN_TAR="${PACKAGE_ODIN_TAR:-true}"
MAX_RECOVERY_BYTES="${MAX_RECOVERY_BYTES:-55574528}"

# Sanitize recovery name for filenames
SAFE_NAME="$(echo "$RECOVERY_NAME" | tr ' /:' '---' | tr -cd 'A-Za-z0-9._-')"
BASE_STEM="${SAFE_NAME}-${KERNEL_SHORT_SHA}"
BUILD_DATE="$(date -u '+%Y-%m-%d %H:%M UTC')"
KERNEL_INFO="Linux ${KVER} (${KERNEL_SHORT_SHA})"

mkdir -p "$OUT_DIR"

if [[ ! -s "$RAW_IMG" ]]; then
  echo "ERROR: Built recovery image missing or empty: ${RAW_IMG}" >&2
  exit 1
fi

MAGIC="$(head -c 8 "$RAW_IMG" | tr -cd '[:print:]')"
if [[ "$MAGIC" != "ANDROID!" ]]; then
  echo "ERROR: ${RAW_IMG} does not start with ANDROID! magic (got '${MAGIC}')" >&2
  exit 1
fi

IMG_SIZE="$(wc -c < "$RAW_IMG")"
if (( IMG_SIZE > MAX_RECOVERY_BYTES )); then
  echo "ERROR: ${RAW_IMG} (${IMG_SIZE} bytes) exceeds recovery partition size (${MAX_RECOVERY_BYTES} bytes)" >&2
  exit 1
fi

# 1. Raw image: <recoveryname>-<kernelgitcommit>.img
OUT_IMG="${OUT_DIR}/${BASE_STEM}.img"
cp -f "$RAW_IMG" "$OUT_IMG"
( cd "$OUT_DIR" && sha256sum "$(basename "$OUT_IMG")" > "$(basename "$OUT_IMG").sha256" )

# 2. AnyKernel3 flashable zip with custom banner
if [[ "$PACKAGE_AK3_ZIP" == "true" ]]; then
  AK_STAGE="$(mktemp -d)"
  trap 'rm -rf "$AK_STAGE"' EXIT
  cp -a "${AK3_TEMPLATE_DIR}/." "$AK_STAGE/"
  rm -rf "${AK_STAGE}/.git"
  cp -f "${AK3_OVERLAY_DIR}/anykernel.sh" "${AK_STAGE}/anykernel.sh"
  cp -f "${AK3_OVERLAY_DIR}/banner" "${AK_STAGE}/banner"
  cp -f "$OUT_IMG" "${AK_STAGE}/recovery.img"

  # Stamp placeholders in banner and anykernel.sh
  for target in "${AK_STAGE}/banner" "${AK_STAGE}/anykernel.sh"; do
    sed -i \
      -e "s|@RECOVERY_NAME@|${RECOVERY_NAME}|g" \
      -e "s|@KERNEL_SHA@|${KERNEL_SHORT_SHA}|g" \
      -e "s|@KERNEL_INFO@|${KERNEL_INFO}|g" \
      -e "s|@BANNER_SUBTITLE@|${BANNER_SUBTITLE}|g" \
      -e "s|@MAINTAINER@|${MAINTAINER}|g" \
      -e "s|@BUILD_DATE@|${BUILD_DATE}|g" \
      "$target"
  done

  OUT_ZIP="${OUT_DIR}/${BASE_STEM}-AK3.zip"
  ( cd "$AK_STAGE" && zip -qr9 "$OUT_ZIP" . )
  unzip -tq "$OUT_ZIP"
  unzip -l "$OUT_ZIP" | grep -q "anykernel.sh"
  unzip -l "$OUT_ZIP" | grep -q "recovery.img"
  unzip -l "$OUT_ZIP" | grep -q "banner"
  ( cd "$OUT_DIR" && sha256sum "$(basename "$OUT_ZIP")" > "$(basename "$OUT_ZIP").sha256" )
  rm -rf "$AK_STAGE"
  trap - EXIT
fi

# 3. Odin-flashable tar (ustar format containing recovery.img)
if [[ "$PACKAGE_ODIN_TAR" == "true" ]]; then
  TAR_STAGE="$(mktemp -d)"
  cp -f "$OUT_IMG" "${TAR_STAGE}/recovery.img"
  OUT_TAR="${OUT_DIR}/${BASE_STEM}.tar"
  ( cd "$TAR_STAGE" && tar -H ustar -cf "$OUT_TAR" recovery.img )
  rm -rf "$TAR_STAGE"
  tar -tf "$OUT_TAR" | grep -qx "recovery.img"
  ( cd "$OUT_DIR" && sha256sum "$(basename "$OUT_TAR")" > "$(basename "$OUT_TAR").sha256" )
fi

# 4. Consolidated SHA256SUMS.txt + strict verification
(
  cd "$OUT_DIR"
  rm -f SHA256SUMS.txt
  shopt -s nullglob
  for s in *.sha256; do
    sha256sum -c "$s"
  done
  find . -maxdepth 1 -type f \
    ! -name '*.sha256' \
    ! -name 'SHA256SUMS.txt' \
    -printf '%f\n' | sort | xargs -r sha256sum > SHA256SUMS.txt
  sha256sum -c SHA256SUMS.txt
)

echo "=== Packaged artifacts in ${OUT_DIR} ==="
ls -lh "$OUT_DIR"
cat "${OUT_DIR}/SHA256SUMS.txt"
