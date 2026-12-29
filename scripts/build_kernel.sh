#!/usr/bin/env bash
# Build Exynos 850 kernel (Image + dtb.img + dtbo.img) and stage into the
# recovery device tree's prebuilt/ directory.
#
# Required env:
#   KERNEL_REPO       - git URL (default a12s-dev/android_kernel_samsung_exynos850)
#   KERNEL_BRANCH     - branch, tag, or commit
#   KERNEL_DEFCONFIG  - defconfig + optional config fragments (space-separated)
#   DEVICE_TREE_DIR   - path to device/<vendor>/<codename> inside recovery tree
#   WORK_DIR          - scratch directory for kernel checkout and obj dir
#   META_FILE         - output env file receiving KERNEL_SHORT_SHA, KERNEL_FULL_SHA, KVER
set -euo pipefail

KERNEL_REPO="${KERNEL_REPO:-https://github.com/a12s-dev/android_kernel_samsung_exynos850.git}"
KERNEL_BRANCH="${KERNEL_BRANCH:-android-17}"
KERNEL_DEFCONFIG="${KERNEL_DEFCONFIG:-exynos850-a12snsxx_defconfig}"
DEVICE_TREE_DIR="${DEVICE_TREE_DIR:?DEVICE_TREE_DIR is required}"
WORK_DIR="${WORK_DIR:?WORK_DIR is required}"
META_FILE="${META_FILE:-${WORK_DIR}/kernel_meta.env}"
CLANG_BIN="${CLANG_BIN:-}"

KSRC="${WORK_DIR}/kernel-src"
KOBJ="${WORK_DIR}/kernel-obj"
mkdir -p "$WORK_DIR" "$KOBJ"

echo "=== Fetching kernel: ${KERNEL_REPO} @ ${KERNEL_BRANCH} ==="
rm -rf "$KSRC"
if git clone --depth=1 --branch "$KERNEL_BRANCH" "$KERNEL_REPO" "$KSRC" 2>/dev/null; then
  :
else
  # Support raw commit SHA passed in KERNEL_BRANCH
  git init "$KSRC"
  git -C "$KSRC" remote add origin "$KERNEL_REPO"
  git -C "$KSRC" fetch --depth=1 origin "$KERNEL_BRANCH"
  git -C "$KSRC" checkout FETCH_HEAD
fi

KERNEL_FULL_SHA="$(git -C "$KSRC" rev-parse HEAD)"
KERNEL_SHORT_SHA="$(git -C "$KSRC" rev-parse --short=8 HEAD)"
KVER="$(sed -n 's/^VERSION = //p;s/^PATCHLEVEL = //p;s/^SUBLEVEL = //p' "$KSRC/Makefile" | paste -sd.)"
KVER="${KVER:-unknown}"

echo "Kernel version: ${KVER} (${KERNEL_SHORT_SHA})"

if [[ -z "$CLANG_BIN" ]]; then
  if [[ -x /usr/lib/llvm-18/bin/clang ]]; then
    CLANG_BIN="/usr/lib/llvm-18/bin"
  else
    CLANG_BIN="$(dirname "$(readlink -f "$(command -v clang)")")"
  fi
fi

# Prefer ccache masquerading if configured in PATH
CC_BIN="${CLANG_BIN}/clang"
if [[ -x /usr/lib/ccache/clang ]]; then
  CC_BIN="/usr/lib/ccache/clang"
fi

MAKE_ARGS=(
  -C "$KSRC"
  O="$KOBJ"
  ARCH=arm64
  CC="$CC_BIN"
  LD="${CLANG_BIN}/ld.lld"
  AR="${CLANG_BIN}/llvm-ar"
  LLVM_AR="${CLANG_BIN}/llvm-ar"
  NM="${CLANG_BIN}/llvm-nm"
  LLVM_NM="${CLANG_BIN}/llvm-nm"
  OBJCOPY="${CLANG_BIN}/llvm-objcopy"
  OBJDUMP="${CLANG_BIN}/llvm-objdump"
  STRIP="${CLANG_BIN}/llvm-strip"
  READELF="${CLANG_BIN}/llvm-readelf"
  HOSTCC="${CLANG_BIN}/clang"
  HOSTCXX="${CLANG_BIN}/clang++"
  HOSTLD="${CLANG_BIN}/ld.lld"
  HOSTAR="${CLANG_BIN}/llvm-ar"
  LLVM=1
  LLVM_IAS=1
  CLANG_TRIPLE=aarch64-linux-gnu-
  CROSS_COMPILE=aarch64-linux-gnu-
  CROSS_COMPILE_ARM32=arm-linux-gnueabi-
)

read -r -a DEFCONFIG_PARTS <<< "$KERNEL_DEFCONFIG"
BASE_DEFCONFIG="${DEFCONFIG_PARTS[0]}"

echo "=== Configuring kernel (${KERNEL_DEFCONFIG}) ==="
make "${MAKE_ARGS[@]}" "$BASE_DEFCONFIG"

if (( ${#DEFCONFIG_PARTS[@]} > 1 )); then
  FRAG_PATHS=()
  for frag in "${DEFCONFIG_PARTS[@]:1}"; do
    if [[ -f "${KSRC}/arch/arm64/configs/${frag}" ]]; then
      FRAG_PATHS+=("${KSRC}/arch/arm64/configs/${frag}")
    elif [[ -f "${KSRC}/${frag}" ]]; then
      FRAG_PATHS+=("${KSRC}/${frag}")
    else
      echo "WARNING: config fragment not found: ${frag}"
    fi
  done
  if (( ${#FRAG_PATHS[@]} > 0 )); then
    (
      cd "$KSRC"
      KCONFIG_CONFIG="${KOBJ}/.config" ./scripts/kconfig/merge_config.sh -m -O "$KOBJ" \
        "${KOBJ}/.config" "${FRAG_PATHS[@]}"
    )
    make "${MAKE_ARGS[@]}" olddefconfig
  fi
fi

echo "=== Compiling Image + dtbs (-j$(nproc)) ==="
make "${MAKE_ARGS[@]}" -j"$(nproc)" Image dtbs

# Stage prebuilt kernel, DTB, and DTBO into the recovery device tree
PREBUILT_DIR="${DEVICE_TREE_DIR}/prebuilt"
mkdir -p "${PREBUILT_DIR}/dtb"
cp -f "${KOBJ}/arch/arm64/boot/Image" "${PREBUILT_DIR}/Image"

# Locate mkdtboimg.py (kernel tree, AOSP recovery tree, or fallback download)
MKDTBOIMG=""
for candidate in \
  "${KSRC}/ci/tools/mkdtboimg.py" \
  "${RECOVERY_ROOT:-/nonexistent}/system/libufdt/utils/src/mkdtboimg.py" \
  "${RECOVERY_ROOT:-/nonexistent}/prebuilts/misc/linux-x86/libufdt/mkdtboimg.py"; do
  if [[ -f "$candidate" ]]; then
    MKDTBOIMG="$candidate"
    break
  fi
done

if [[ -z "$MKDTBOIMG" ]]; then
  MKDTBOIMG="${WORK_DIR}/mkdtboimg.py"
  curl --retry 4 --retry-all-errors -fsSL \
    "https://raw.githubusercontent.com/a12s-dev/vmuru/vmuru-evo-perf/ci/tools/mkdtboimg.py" \
    -o "$MKDTBOIMG"
fi

DTB_CFG="${DEVICE_TREE_DIR}/configs/kernel/exynos850.cfg"
DEVICE_CODENAME="${DEVICE_CODENAME:-$(basename "$DEVICE_TREE_DIR")}"
DTBO_CFG="${DEVICE_TREE_DIR}/configs/kernel/${DEVICE_CODENAME}.cfg"
DTS_OUT="${KOBJ}/arch/arm64/boot/dts/exynos"
# Device DTBOs (samsung/a12s, samsung/m12) are built under dts/samsung/<codename>
DTBO_OUT="${KOBJ}/arch/arm64/boot/dts/samsung/${DEVICE_CODENAME}"

if [[ -f "$DTB_CFG" && -d "$DTS_OUT" ]]; then
  python3 "$MKDTBOIMG" cfg_create "${PREBUILT_DIR}/dtb/dtb.img" "$DTB_CFG" -d "$DTS_OUT"
  # Also keep flat dtb copy for trees expecting a single file
  cp -f "${PREBUILT_DIR}/dtb/dtb.img" "${PREBUILT_DIR}/dtb.img"
else
  find "${KOBJ}/arch/arm64/boot/dts" -name '*.dtb' -exec cp -f {} "${PREBUILT_DIR}/dtb/" \;
fi

if [[ -f "$DTBO_CFG" && -d "$DTBO_OUT" ]]; then
  python3 "$MKDTBOIMG" cfg_create "${PREBUILT_DIR}/dtbo.img" "$DTBO_CFG" -d "$DTBO_OUT"
elif [[ -f "$DTBO_CFG" && -d "$DTS_OUT" ]]; then
  python3 "$MKDTBOIMG" cfg_create "${PREBUILT_DIR}/dtbo.img" "$DTBO_CFG" -d "$DTS_OUT"
fi

{
  echo "KERNEL_FULL_SHA=${KERNEL_FULL_SHA}"
  echo "KERNEL_SHORT_SHA=${KERNEL_SHORT_SHA}"
  echo "KVER=${KVER}"
} > "$META_FILE"

echo "=== Staged kernel prebuilts ==="
ls -lh "${PREBUILT_DIR}" "${PREBUILT_DIR}/dtb"
