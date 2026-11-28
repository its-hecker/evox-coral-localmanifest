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

The imported device tree preserves the Pixel 4 XL IR camera / 3D Face HAL, legacy camera NDK and Keymaster/Citadel ABI shims, Motion Sense Oslo plugin overlay, and stock GCam 8.7. These features require build and on-device validation; a successful build does not guarantee a bootable ROM.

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

The helper initializes the KSU kernel submodule, pulls Coral vendor Git LFS objects, checks/applies the guarded biometric framework compatibility fix, applies the source-tree build fixes below, checks the stock signed GCam payload hashes, and builds `voltage_coral-cp2a-userdebug` with `brunch coral userdebug`.

For the release-target `user` variant, run `VOLTAGE_BUILD_VARIANT=user bash .repo/local_manifests/build.sh`.

## Source-tree build fixes

`build.sh` runs `apply-source-fixes.py`, which makes three small edits to synced projects outside this manifest. Each edit is idempotent, and the script refuses to touch a file that no longer looks as expected. Check without changing anything with `python3 .repo/local_manifests/apply-source-fixes.py --check`. Before a later `repo sync`, restore the edited files with `python3 .repo/local_manifests/apply-source-fixes.py --revert`; `build.sh` reapplies them.

- `hardware/google/camera/Android.bp`: declare `soong_namespace {}` to avoid a source/prebuilt camera-provider namespace collision.
- `hardware/google/camera/devices/EmulatedCamera/Android.bp`: import `hardware/google/camera` into its namespace.
- `build/make/target/product/aosp_product.mk`: remove the sample APN copy rule that conflicts with Soong's generated `product/etc/apns-conf.xml`.

## Important checks

- After sync, confirm source projects are populated at `device/google/coral`, `vendor/google/coral` and `kernel/google/msm-4.14`.
- `repo init --git-lfs` and the helper's explicit vendor `git lfs pull` are both intentional. If LFS reports a missing object or server error, stop and resolve that before building/flashing; do not leave firmware or other required blobs as pointer text files.
- The device tree's `TARGET_FACE_UNLOCK_SUPPORTED := false` prevents VoltageOS's generic FaceUnlock package being added instead of the stock IR hardware service.
- The device-specific `GoogleOsloSystemUIOverlay` contains SystemUI allowlist entries for Motion Sense plugins. Real-world Oslo plugin loading needs validation on VoltageOS.
- `GoogleCameraCoral` uses the original signed 8.7.250.494820638.44 camera APK set; checking the bundle and its split APK modules requires the vendor binaries to be available.
- VoltageOS's current Android 17 framework was checked against the guarded face-framework script. If the script refuses to patch after an upstream update, inspect the updated framework source rather than bypassing the guard.
- The vendor tree retains `.lfsconfig` pointing at the original LFS host. The new GitHub repository does not automatically duplicate those LFS binaries.
- The repository names still say `evox`; they are only names. Use branch `voltage` of this repo and `voltage-dt` of the device tree.

## Boot-hang debugging (ADB at the boot logo)

VoltageOS's `init` (`system/core`, `SetSafetyNetProps()`) force-sets `ro.adb.secure=1`, `ro.debuggable=0` and `ro.secure=1` on every build variant except `eng`, after the `build.prop` files load. On `userdebug` and `user` the phone therefore always waits for the on-device **Allow USB debugging?** prompt, which cannot appear while Android is hung at the boot logo (`adb devices` shows `unauthorized`), and a `ro.adb.secure=0` set in the device tree is overwritten. Build the `eng` variant when you need logs from a build that does not boot:

```bash
VOLTAGE_BUILD_VARIANT=eng bash .repo/local_manifests/build.sh
```

An `eng` image runs adbd without authentication and as root. Use it only on your own test phone, never publish it, and return to `userdebug` (the default) or `user` for normal and release builds.

Once the phone is flashed and `adb devices` lists it as `device`, capture logs from the host:

```bat
adb kill-server
adb wait-for-device
adb logcat -b all -d > boot.log
adb shell dmesg > dmesg.log
```

If `adb devices` lists nothing, the hang is before adbd/USB come up: boot recovery and, if the kernel has ramoops enabled, pull `/sys/fs/pstore`. A device listed as `recovery` is in recovery, not Android, and `adb logcat` may not be available there. `-b` is a `logcat` option: `adb logcat -b all -d` is valid, `adb -b all -d` is not.

## Phone validation after a successful flash

Check boot completion, Face Unlock enrollment/unlock/removal, front/rear camera and portrait/video, Motion Sense radar/music gestures, and Google Camera app signature and version. If boot fails, preserve the exact image/slot, build variant, and available logs before changing more variables.
