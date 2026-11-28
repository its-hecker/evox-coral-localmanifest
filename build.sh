#!/usr/bin/env bash
set -euo pipefail

ROOT="$(pwd)"
[[ -f "$ROOT/build/envsetup.sh" ]] || { echo "Run this from the DerpFest checkout root" >&2; exit 1; }
[[ -f "$ROOT/device/google/coral/lineage_coral.mk" ]] || { echo "Coral device tree is missing" >&2; exit 1; }
[[ -f "$ROOT/vendor/google/coral/camera/tools/prepare_camera.py" ]] || { echo "Coral vendor camera payload is missing" >&2; exit 1; }

command -v git-lfs >/dev/null || { echo "Install Git LFS before building (git-lfs is required for Coral vendor blobs)" >&2; exit 1; }

git -C kernel/google/msm-4.14 submodule update --init --recursive
# repo init --git-lfs handles projects declaring LFS filters. Explicitly pull the
# Coral vendor repository too: its firmware and proprietary files include LFS objects.
git -C vendor/google/coral lfs pull

python3 device/google/coral/faceunlock/tools/apply_framework_fixes.py --check
python3 device/google/coral/faceunlock/tools/apply_framework_fixes.py --apply
python3 vendor/google/coral/camera/tools/prepare_camera.py --check-hashes

export WITH_GMS=true
export DERPFEST_BUILD_TYPE="${DERPFEST_BUILD_TYPE:-Community}"

source build/envsetup.sh
lunch "${TARGET:-lineage_coral-cp2a-userdebug}"
m "${BUILD_TARGET:-bacon}"
