#!/usr/bin/env bash
set -euo pipefail

[[ -f build/envsetup.sh ]] || { echo "Run this from the Resurrected Remix checkout root" >&2; exit 1; }
[[ -f device/google/coral/lineage_coral.mk ]] || { echo "Pixel 4 XL tree missing" >&2; exit 1; }
[[ -f vendor/google/coral/camera/tools/prepare_camera.py ]] || { echo "Coral vendor camera payload missing" >&2; exit 1; }

git -C kernel/google/msm-4.14 submodule update --init --recursive
git -C vendor/google/coral lfs pull
python3 .repo/local_manifests/repair-gms-lfs.py

python3 device/google/coral/faceunlock/tools/apply_framework_fixes.py --check
python3 device/google/coral/faceunlock/tools/apply_framework_fixes.py --apply
python3 vendor/google/coral/camera/tools/prepare_camera.py --check-hashes

export WITH_GMS=true

source build/envsetup.sh
# RR-PORT: release flag comes from vendor/rr (Resurrected Remix)
[ -f vendor/rr/vars/aosp_target_release ] || { echo "ERROR: vendor/rr/vars/aosp_target_release missing - this is not a Resurrected Remix rr-17.0 tree" >&2; exit 1; }
source vendor/rr/vars/aosp_target_release
lunch rr_coral-${aosp_target_release}-${RR_BUILD_VARIANT:-userdebug}
mka bacon
