# VoltageOS Android 17 — Google Pixel 4 XL (coral)

Maintainer: **Hecker** ([@its-hecker](https://github.com/its-hecker)). Upstream ROM: [VoltageOS](https://github.com/VoltageOS/manifest), branch `17`, Android 17.

## Device info

| | |
|---|---|
| Device | Google Pixel 4 XL (`coral`) |
| SoC | Qualcomm SM8150 Snapdragon 855 |
| Display | 6.3" 1440x3040 OLED, 90 Hz |
| Lunch target | `voltage_coral-cp2a-userdebug` |
| Build type | UNOFFICIAL |
| GApps | Not included. VoltageOS has no built-in GApps; it ships GmsCompat. |

## Included source repositories

- [evox-coral-dt](https://github.com/its-hecker/evox-coral-dt) — imported from RisingOS, with VoltageOS product adaptation (branch `voltage-dt`).
- [evox-coral-vendor](https://github.com/its-hecker/evox-coral-vendor) — private Pixel 4 XL vendor blobs (the original external LFS server is required for some files).
- [evox-coral-kernel](https://github.com/its-hecker/evox-coral-kernel) — floral Linux 4.14 kernel, retaining its KernelSU submodule.
- [evox-coral-localmanifest](https://github.com/its-hecker/evox-coral-localmanifest) — this manifest and build preparation.

The imported device tree preserves the Pixel 4 XL IR camera / 3D Face HAL, legacy camera NDK and Keymaster/Citadel ABI shims, Motion Sense Oslo plugin overlay, and stock GCam 8.7. The hardware Face HAL is selected instead of VoltageOS's generic camera-based face unlock. The vendor includes the signed Camera APK set and calibration dependencies. Actual operation on the VoltageOS ROM requires a complete build and on-device tests; a successful import or successful build alone does **not** guarantee a bootable ROM.

## ServerHive first build

```bash
mkdir -p ~/voltage-coral
cd ~/voltage-coral
repo init -u https://github.com/VoltageOS/manifest -b 17 --git-lfs
git clone -b voltage https://github.com/its-hecker/evox-coral-localmanifest.git .repo/local_manifests
repo sync -c --fail-fast --no-clone-bundle --no-tags -j4

# Generate signing keys (first build only; needed for Voltage's *.certificate.override modules)
cd ~/voltage-coral/vendor/voltage-priv/keys
./keys.sh
cd ~/voltage-coral

bash .repo/local_manifests/build.sh
```

`keys.sh` takes several minutes and creates private release keys in `vendor/voltage-priv/keys`. Back that folder up privately and never push it to GitHub; later builds must reuse the same keys. Without this step, Soong fails with `depends on undefined module "...certificate.override"`.

The helper prepares the KSU kernel submodule and vendor LFS objects, checks/applies the guarded biometric framework compatibility fix, checks the stock signed GCam payload hashes, and builds `voltage_coral-cp2a-userdebug` with `brunch coral userdebug`.

For the release-target `user` variant, run `VOLTAGE_BUILD_VARIANT=user bash .repo/local_manifests/build.sh`.

## Important checks

- After sync, confirm source projects are populated at `device/google/coral`, `vendor/google/coral` and `kernel/google/msm-4.14`.
- The device tree's `TARGET_FACE_UNLOCK_SUPPORTED := false` prevents VoltageOS's generic FaceUnlock package being added instead of the stock IR hardware service.
- The device-specific `GoogleOsloSystemUIOverlay` contains production SystemUI allowlist entries for Motion Sense plugins. Real-world Oslo plugin loading needs validation on VoltageOS.
- `GoogleCameraCoral` uses the original signed 8.7.250.494820638.44 camera APK set; checking the bundle and its split APK modules requires the vendor binaries to be available.
- VoltageOS's current Android 17 framework was checked against the guarded face-framework script. If the script refuses to patch after an upstream update, inspect the updated framework source rather than bypassing the guard.
- The vendor tree retains `.lfsconfig` pointing at the original LFS host. The new GitHub repository does not automatically duplicate those LFS binaries.
- The repository names still say `evox`; they are only names. Use branch `voltage` of this repo and `voltage-dt` of the device tree.

## Phone validation after a successful flash

Check boot completion, Face Unlock enrollment/unlock/removal, front/rear camera and portrait/video, Motion Sense radar/music gestures, and Google Camera app signature and version. Collect `adb logcat -b all -d` and `adb shell dmesg` if any of these fail. Do not advertise the port as verified until testing on coral succeeds.
