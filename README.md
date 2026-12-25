<p align="center">
  <a href="https://varifocal.github.io/projects/">
    <img src="./.github/readme-card.svg" width="100%" alt="recoVery" />
  </a>
</p>

# recoVery

Recovery device trees and CI build pipelines (GitHub Actions + CircleCI) for Samsung Galaxy A12s (`a12s`) and Galaxy M12 / F12 (`m12`).

## What is in this repo

- `device/samsung/a12s/` — Galaxy A12s (`SM-A127F/M`) recovery device tree (`a12s.cfg` DTBO, `5679087616` super partition, 60 Hz panel) supporting `twrp`, `omni`, `ofox`, `shrp`, `pbrp`, and `lineage` targets.
- `device/samsung/m12/` — Galaxy M12 / F12 (`SM-M127F/G/N`, `SM-F127G`) recovery device tree (`m12.cfg` DTBO, `6018826240` super partition, 90 Hz panel) supporting `twrp`, `omni`, `ofox`, `shrp`, `pbrp`, and `lineage` targets.
- `.github/workflows/build-recovery.yml` — 3-stage (`plan` -> per-device `build` -> `release`) GitHub Actions builder with a `device_target` selector (`a12s`, `m12`, or `both` in parallel), 22 `workflow_dispatch` inputs, `/mnt` SSD workspace, disk cleanup, `apt`/`ccache`/AnyKernel3 caching, SLSA provenance attestation, and automatic GitHub Releases.
- `.circleci/config.yml` — Matching CircleCI 2.1 pipeline with separate `build_a12s_flow` and `build_m12_flow` workflows driven by `device_target` (`a12s`, `m12`, or `both`), sharing the same `scripts/` layer.
- `anykernel3/` — AnyKernel3 recovery flasher (`anykernel.sh` + custom `recoVery` ASCII banner) that checks device codename, `ANDROID!` magic, and partition size before flashing `/dev/block/by-name/recovery`.
- `scripts/` — Shared `cleanup_disk.sh`, `build_kernel.sh`, `apply_maintainer.sh`, and `package_artifacts.sh`.

## Outputs per device

Every build verifies the image header (`ANDROID!`) and `55574528`-byte recovery partition limit, then outputs:

- `<recovery_name>-<device>-<kernel_sha>.img` + `.sha256`
- `<recovery_name>-<device>-<kernel_sha>-AK3.zip` + `.sha256` (AnyKernel3 flashable zip with custom banner)
- `<recovery_name>-<device>-<kernel_sha>.tar` + `.sha256` (Odin AP-flashable ustar archive containing `recovery.img`)
- `SHA256SUMS.txt` (combined verified checksum manifest)

## Defaults

- **Device flow:** `a12s` (selectable: `a12s`, `m12`, or `both`).
- **Recovery preset:** `twrp-12.1` (`minimal-manifest-twrp/platform_manifest_twrp_aosp`, branch `twrp-12.1`) — switchable to `twrp-11`, `orangefox-12.1`, `shrp-12.1`, `pbrp-12.1`, or any `custom` manifest URL/branch.
- **Kernel:** `https://github.com/a12s-dev/android_kernel_samsung_exynos850.git` @ `android-17` (`exynos850-a12snsxx_defconfig`, Clang 18 + LLD + ccache, packing `a12s.cfg` or `m12.cfg` DTBO per device).
- **Maintainer:** Automatically set to the triggering GitHub username (`${{ github.actor }}`) across `RECOVERY_MAINTAINER`, `TW_DEVICE_VERSION`, `OF_MAINTAINER`, `SHRP_MAINTAINER`, `PB_MAINTAINER`, and `BUILD_USERNAME` unless overridden.
