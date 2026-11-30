# crDroid Android 17 — Google Pixel 4 XL (coral)

Maintainer: **Hecker**. Upstream ROM: [crDroid](https://github.com/crdroidandroid/android), branch `17.0` (crDroid 13, Android 17).

This is the `crdroid` branch of the manifest. Other ROMs have their own branches in this repository, and the device tree uses a matching `*-dt` branch (`crdroid-dt` here).

## Device info

| Item         | Value                                                  |
| ------------ | ------------------------------------------------------ |
| Device       | Google Pixel 4 XL (`coral`)                            |
| Maintainer   | Hecker ([@its-hecker](https://github.com/its-hecker))  |
| ROM          | crDroid 13 (Android 17), manifest branch `17.0`        |
| SoC          | Qualcomm SM8150 Snapdragon 855                         |
| Display      | 6.3" 1440x3040 OLED, 90 Hz                             |
| Lunch target | `lineage_coral-cp2a-userdebug` (or `-user`)            |
| Build type   | Unofficial                                             |
| GApps        | Not included, see [GApps](#gapps)                      |

## Included source repositories

- [evox-coral-dt](https://github.com/its-hecker/evox-coral-dt), branch `crdroid-dt` — imported from RisingOS, adapted for crDroid (see its README). It also supplies the OTA metadata `crdroid/coral.json`.
- [evox-coral-vendor](https://github.com/its-hecker/evox-coral-vendor) — private Pixel 4 XL vendor blobs (the original external LFS server is required for some files).
- [evox-coral-kernel](https://github.com/its-hecker/evox-coral-kernel) — floral Linux 4.14 kernel, retaining its KernelSU submodule.
- [vendor_lunaris_dolby](https://github.com/its-hecker/vendor_lunaris_dolby) — Dolby.
- [LineageOS android_packages_apps_ElmyraService](https://github.com/LineageOS/android_packages_apps_ElmyraService), branch `lineage-24.0` — Active Edge (squeeze) service.
- [evox-coral-localmanifest](https://github.com/its-hecker/evox-coral-localmanifest), branch `crdroid` — this manifest and build preparation.

The device tree preserves the Pixel 4 XL IR camera / 3D Face HAL, legacy camera NDK and Keymaster/Citadel ABI shims, Motion Sense Oslo plugin overlay, and stock GCam 8.7. The hardware Face HAL is selected instead of crDroid's camera-based FaceUnlock. Actual operation on crDroid requires a complete build and on-device tests; a successful sync or build alone does **not** guarantee a bootable ROM.

## First build

```bash
mkdir -p ~/crdroid
cd ~/crdroid
repo init -u https://github.com/crdroidandroid/android.git -b 17.0 --git-lfs --no-clone-bundle
git clone -b crdroid https://github.com/its-hecker/evox-coral-localmanifest.git .repo/local_manifests
repo sync -c --fail-fast --no-clone-bundle --no-tags -j4
bash .repo/local_manifests/build.sh
```

The helper prepares the KSU kernel submodule and vendor LFS objects, checks/applies the guarded biometric framework compatibility fix (crDroid already carries it, so it reports `already applied`), checks the stock signed GCam payload hashes, and builds `lineage_coral-cp2a-userdebug` with `brunch coral userdebug`. The flashable zip and the generated OTA JSON end up in `out/target/product/coral/`.

For the release-target `user` variant, run `CRDROID_BUILD_VARIANT=user bash .repo/local_manifests/build.sh`.

## GApps

crDroid has no built-in GMS, so the default build is vanilla. Pick one:

- Flash a GApps package built for Android 17 after the ROM (crDroid's official OTA entries link NikGapps).
- Bake GMS in: put a compatible checkout at `vendor/partner_gms`, then run `WITH_GMS=true bash .repo/local_manifests/build.sh`. crDroid imports it through `vendor/lineage/config/partner_gms.mk`. `build.sh` stops if `WITH_GMS=true` is set and that directory is missing, because crDroid would otherwise quietly build without GMS.

## Maintainer and OTA info

crDroid reads `vendor/crDroidOTA/<device>.json` when it writes the OTA JSON of a build (maintainer, device name, build type, forum, GApps, Telegram, donation, device tree and kernel links). This manifest copies `crdroid/coral.json` from the device tree to `vendor/crDroidOTA/coral.json` on `repo sync`. Edit `crdroid/coral.json` in the `crdroid-dt` branch to change it; the forum, GApps, Telegram and donation fields are empty for now.

## Important checks

- After sync, confirm source projects are populated at `device/google/coral`, `vendor/google/coral`, `kernel/google/msm-4.14`, `vendor/lunaris/dolby` and `packages/apps/ElmyraService`, and that `vendor/crDroidOTA/coral.json` exists.
- `repo init --git-lfs` and the helper's explicit vendor `git lfs pull` are both intentional. If LFS reports a missing object or server error, stop and resolve that before building/flashing; do not leave firmware or other required blobs as pointer text files.
- The device tree's `TARGET_FACE_UNLOCK_SUPPORTED := false` prevents crDroid's generic FaceUnlock being packaged instead of the stock IR hardware service.
- crDroid's `frameworks/base` 17.0 already contains the face challenge and enrollment-pose fixes. If `apply_framework_fixes.py` refuses after an upstream update, inspect the updated framework source rather than bypassing the guard.
- The device-specific `GoogleOsloSystemUIOverlay` contains the crDroid SystemUI plugin allowlist plus the Motion Sense plugins. Resource arrays replace each other, so re-sync it with `vendor/crdroid`'s `config_pluginAllowlist` if that list changes. Real-world Oslo plugin loading needs validation on crDroid.
- `GoogleCameraCoral` uses the original signed 8.7.250.494820638.44 camera APK set; checking the bundle and its split APK modules requires the vendor binaries to be available.
- crDroid's roomservice reads `crdroid.dependencies` and rejects repositories outside the crdroidandroid, TheMuppets and LineageOS organizations, so the device tree ships no dependency file. This manifest provides every source repository.
- The vendor tree retains `.lfsconfig` pointing at the original LFS host. The new GitHub repository does not automatically duplicate those LFS binaries.
- No upstream crDroid, RisingOS or Infinity-X repository is modified. The only file written outside this manifest's own projects is `vendor/crDroidOTA/coral.json`, copied into your local checkout.
- The repository names still say `evox`; they are only names. Use branch `crdroid` of this repo and `crdroid-dt` of the device tree.

## Differences from the Evolution X branch

- `coral.xml` points the device tree at `crdroid-dt` and adds the OTA JSON copy. The vendor, kernel, Dolby and ElmyraService projects are unchanged.
- `build.sh` builds with `brunch coral` instead of `m evolution`, and no longer exports `WITH_GMS` or `EVO_BUILD_TYPE`.
- `repair-gms-lfs.py` is gone: it only repaired Evolution X's `vendor/gms`, which crDroid does not use.

## Phone validation after a successful flash

Check boot completion, Face Unlock enrollment/unlock/removal, front/rear camera and portrait/video, Motion Sense radar/music gestures, and Google Camera app signature and version. Collect `adb logcat -b all -d` and `adb shell dmesg` if any of these fail. Do not advertise the port as verified until testing on coral succeeds.
