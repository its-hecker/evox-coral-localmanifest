# Evolution X Android 17 — Google Pixel 4 (flame)

Maintainer: **Hecker**. Upstream ROM: [Evolution X](https://github.com/Evolution-X/manifest), branch `cnb`, Android 17.

This is the `Evo-flame` branch of the local manifest. The `main` branch is the Pixel 4 XL (coral) build; flame and coral share the device tree and the floral kernel, so only the vendor differs.

## Included source repositories

- [evox-coral-dt](https://github.com/its-hecker/evox-coral-dt), branch `Evo-flame` — shared coral/flame device tree at `device/google/coral`; the flame product is `lineage_flame`.
- [infinityx_cnb_vendor_google_flame](https://github.com/its-hecker/infinityx_cnb_vendor_google_flame), branch `Evo-flame` — Pixel 4 vendor blobs at `vendor/google/flame` (the `radio/` images are Git LFS objects served by the host in the vendor's `.lfsconfig`).
- [evox-coral-kernel](https://github.com/its-hecker/evox-coral-kernel) — floral Linux 4.14 kernel shared by coral and flame, retaining its KernelSU submodule.
- [vendor_lunaris_dolby](https://github.com/its-hecker/vendor_lunaris_dolby) and LineageOS `android_packages_apps_ElmyraService` (`lineage-24.0`) — Dolby and Active Edge.
- [evox-coral-localmanifest](https://github.com/its-hecker/evox-coral-localmanifest) — this manifest and build preparation.

The Pixel 4 uses the same IR camera / 3D Face HAL, legacy camera NDK and Keymaster/Citadel ABI shims, Motion Sense Oslo plugin overlay and stock GCam 8.7 integration as the Pixel 4 XL port. The hardware Face HAL is selected instead of Evolution X's generic camera-based face unlock, and `GoogleCameraFlame` comes from `vendor/google/flame/camera`. No flame build from this branch has been booted yet; a successful build alone does **not** guarantee a bootable ROM.

## ServerHive first build

Use a separate source tree from the coral build: both manifests claim `device/google/coral`.

```bash
mkdir -p ~/evox-flame
cd ~/evox-flame
repo init -u https://github.com/Evolution-X/manifest -b cnb --git-lfs
git clone -b Evo-flame https://github.com/its-hecker/evox-coral-localmanifest.git .repo/local_manifests
repo sync -c --fail-fast --no-clone-bundle --no-tags -j4
bash .repo/local_manifests/build.sh
```

The helper prepares the KSU kernel submodule and vendor LFS objects, checks/applies the guarded biometric framework compatibility fix, checks the stock signed GCam payload hashes, and compiles `lineage_flame-cp2a-userdebug` with `m evolution`.

For the release-target `user` variant, run `EVO_BUILD_VARIANT=user bash .repo/local_manifests/build.sh`.

## Important checks

- After sync, confirm source projects are populated at `device/google/coral`, `vendor/google/flame` and `kernel/google/msm-4.14`.
- `TARGET_PROVIDES_FACE_UNLOCK_HAL := true` in `lineage_flame.mk` prevents generic Evolution X FaceUnlock being packaged instead of the stock IR hardware service.
- The shared `GoogleOsloSystemUIOverlay` contains the production SystemUI allowlist entries for Motion Sense plugins. Real-world Oslo plugin loading needs validation on Evolution X.
- `GoogleCameraFlame` uses the original signed 8.7.250.494820638.44 camera APK set; checking the bundle and its split APK modules requires the vendor binaries to be available.
- The flame vendor carries the same duplicate-install fixes as the coral one: Evolution X `vendor/gms` owns the shared Pixel sysconfig XMLs and `matcher_tah.leveldb`, so `flame-vendor.mk` no longer copies them.
- If the face-framework script refuses to patch after an upstream update, inspect the updated framework source rather than bypassing the guard.

## Phone validation after a successful flash

Check boot completion, Face Unlock enrollment/unlock/removal, front/rear camera and portrait/video, Motion Sense radar/music gestures, Dolby, and Google Camera app signature and version. Collect `adb logcat -b all -d` and `adb shell dmesg` if any of these fail. Do not advertise the port as verified until testing on flame succeeds.
