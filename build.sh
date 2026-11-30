#!/usr/bin/env bash
set -euo pipefail

[[ -f build/envsetup.sh ]] || { echo "Run this from the crDroid checkout root" >&2; exit 1; }
[[ -f device/google/coral/lineage_coral.mk ]] || { echo "Pixel 4 XL tree missing" >&2; exit 1; }
[[ -f vendor/google/coral/camera/tools/prepare_camera.py ]] || { echo "Coral vendor camera payload missing" >&2; exit 1; }
[[ -f vendor/crDroidOTA/coral.json ]] || echo "warning: vendor/crDroidOTA/coral.json missing; run repo sync so the manifest copies it from the device tree" >&2

# crDroid has no built-in GMS. Baking it in needs a compatible vendor/partner_gms
# checkout; without that directory crDroid would quietly build without GMS.
if [[ "${WITH_GMS:-}" == "true" && ! -d vendor/partner_gms ]]; then
  echo "WITH_GMS=true needs a vendor/partner_gms checkout; crDroid does not ship one" >&2
  exit 1
fi

git -C kernel/google/msm-4.14 submodule update --init --recursive
git -C vendor/google/coral lfs pull

python3 device/google/coral/faceunlock/tools/apply_framework_fixes.py --check
python3 device/google/coral/faceunlock/tools/apply_framework_fixes.py --apply
python3 vendor/google/coral/camera/tools/prepare_camera.py --check-hashes

# envsetup.sh is not written for "set -u"
set +u
source build/envsetup.sh
# brunch -> breakfast: lunch lineage_coral-cp2a-<variant>, then mka bacon
brunch coral "${CRDROID_BUILD_VARIANT:-userdebug}"
