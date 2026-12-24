# recoVery

Recovery device trees and CI build pipelines (GitHub Actions + CircleCI) for Samsung Exynos 850 (`a12s` / `m12` / `f12`).

## What is in this repo

- `device/samsung/a12s/` — Unified Exynos 850 recovery device tree (`twrp_a12s`, `omni_a12s`, `ofox_a12s`, `shrp_a12s`, `pbrp_a12s`, `lineage_a12s`) with header v2 boot offsets, `55574528`-byte recovery partition sizing, dynamic partitions, and Exynos 850 DTB/DTBO configs.
- `.github/workflows/build-recovery.yml` — 3-stage (`plan` -> `build` -> `release`) GitHub Actions builder with 22 `workflow_dispatch` inputs, `/mnt` SSD workspace, disk cleanup, `apt`/`ccache`/AnyKernel3 caching, SLSA provenance attestation, and automatic GitHub Releases.
- `.circleci/config.yml` — Matching CircleCI 2.1 pipeline using the exact same `scripts/` layer and pipeline parameters (set `GH_TOKEN` in CircleCI project env vars if you want CircleCI to publish GitHub Releases).
- `anykernel3/` — AnyKernel3 recovery flasher (`anykernel.sh` + custom `recoVery` ASCII banner) that checks device codename, `ANDROID!` magic, and partition size before flashing `/dev/block/by-name/recovery`.
- `scripts/` — Shared `cleanup_disk.sh`, `build_kernel.sh`, `apply_maintainer.sh`, and `package_artifacts.sh`.

## Outputs per run

Every build verifies the image header (`ANDROID!`) and partition size limit, then outputs:

- `<recovery_name>-<kernel_sha>.img` + `.sha256`
- `<recovery_name>-<kernel_sha>-AK3.zip` + `.sha256` (AnyKernel3 flashable zip with custom banner)
- `<recovery_name>-<kernel_sha>.tar` + `.sha256` (Odin AP-flashable ustar archive containing `recovery.img`)
- `SHA256SUMS.txt` (combined verified checksum manifest)

## Defaults

- **Recovery preset:** `twrp-12.1` (`minimal-manifest-twrp/platform_manifest_twrp_aosp`, branch `twrp-12.1`) — switchable to `twrp-11`, `orangefox-12.1`, `shrp-12.1`, `pbrp-12.1`, or any `custom` manifest URL/branch.
- **Kernel:** `https://github.com/a12s-dev/android_kernel_samsung_exynos850.git` @ `android-17` (`exynos850-a12snsxx_defconfig`, compiled with Clang 18 + LLD + ccache).
- **Maintainer:** Automatically set to the triggering GitHub username (`${{ github.actor }}`) across `RECOVERY_MAINTAINER`, `TW_DEVICE_VERSION`, `OF_MAINTAINER`, `SHRP_MAINTAINER`, `PB_MAINTAINER`, and `BUILD_USERNAME` unless overridden.
