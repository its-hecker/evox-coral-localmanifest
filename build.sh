#!/usr/bin/env bash
set -euo pipefail

[[ -f build/envsetup.sh ]] || { echo "Run this from the VoltageOS checkout root" >&2; exit 1; }
[[ -f device/google/coral/voltage_coral.mk ]] || { echo "Pixel 4 XL tree missing" >&2; exit 1; }
[[ -f vendor/google/coral/camera/tools/prepare_camera.py ]] || { echo "Coral vendor camera payload missing" >&2; exit 1; }

command -v git-lfs >/dev/null 2>&1 || { echo "Git LFS is required; install it and rerun repo sync." >&2; exit 1; }

git -C kernel/google/msm-4.14 submodule update --init --recursive
# Materialize the Coral vendor firmware/proprietary files stored in Git LFS.
git -C vendor/google/coral lfs pull

python3 device/google/coral/faceunlock/tools/apply_framework_fixes.py --check
python3 device/google/coral/faceunlock/tools/apply_framework_fixes.py --apply
python3 "$(dirname "${BASH_SOURCE[0]}")/apply-source-fixes.py" --check
python3 "$(dirname "${BASH_SOURCE[0]}")/apply-source-fixes.py" --apply
python3 vendor/google/coral/camera/tools/prepare_camera.py --check-hashes

source build/envsetup.sh
# VoltageOS: brunch <codename> [variant]; variant defaults to userdebug here.
# Expands to lunch voltage_coral-cp2a-<variant>, then mka bacon.
brunch coral "${VOLTAGE_BUILD_VARIANT:-userdebug}"
