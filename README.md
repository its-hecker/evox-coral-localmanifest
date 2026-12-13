# Resurrected Remix Android 17 — Google Pixel 4 XL (coral)

Maintainer: **Hecker**. Upstream ROM: [Resurrected Remix](https://github.com/ResurrectedRemixOS/manifest), branch `rr-17.0` (Android 17, built on LineageOS 24).

This is the `resurrected-remix` branch of the local manifest. It pairs with the `resurrected-remix-dt` branch of `evox-coral-dt`. The Evolution X version of this manifest stays on `main` and is not touched by this branch.

## Included source repositories

- [evox-coral-dt](https://github.com/its-hecker/evox-coral-dt) (branch `resurrected-remix-dt`) — device tree imported from RisingOS, with the product renamed to `rr_coral` for Resurrected Remix.
- [evox-coral-vendor](https://github.com/its-hecker/evox-coral-vendor) — private Pixel 4 XL vendor blobs (the original external LFS server is required for some files).
- [evox-coral-kernel](https://github.com/its-hecker/evox-coral-kernel) — floral Linux 4.14 kernel, retaining its KernelSU submodule.
- [evox-coral-localmanifest](https://github.com/its-hecker/evox-coral-localmanifest) — this manifest and build preparation.

The device tree preserves the Pixel 4 XL IR camera / 3D Face HAL, legacy camera NDK and Keymaster/Citadel ABI shims, Motion Sense Oslo plugin overlay, and stock GCam 8.7. The hardware Face HAL has to be the one that is packaged, not any generic camera-based face unlock the ROM may ship. The vendor includes the signed Camera APK set and calibration dependencies. Actual operation on Resurrected Remix requires a complete build and on-device tests; a successful sync or build alone does **not** guarantee a bootable ROM.

## First build

```
mkdir -p ~/rr-coral
cd ~/rr-coral
repo init -u https://github.com/ResurrectedRemixOS/manifest -b rr-17.0 --git-lfs
git clone -b resurrected-remix https://github.com/its-hecker/evox-coral-localmanifest.git .repo/local_manifests
grep -rn "google/coral\|msm-4.14" .repo/manifests/ || echo "no path conflicts with RR's manifest"
repo sync -c --fail-fast --no-clone-bundle --no-tags -j4
bash .repo/local_manifests/rr-preflight.sh
bash .repo/local_manifests/build.sh
```

The `grep` before the sync shows whether RR's own manifest already defines any of the coral paths. If it does, add a `<remove-project>` for that project in `coral.xml`.

The helper prepares the KSU kernel submodule and vendor LFS objects, checks/applies the guarded biometric framework compatibility fix, checks the stock signed GCam payload hashes, and builds the `rr_coral` product (see `build.sh` for the exact lunch target and build command).

For the release-target `user` variant, run `RR_BUILD_VARIANT=user bash .repo/local_manifests/build.sh`.

For an engineering (`eng`) build, run `RR_BUILD_VARIANT=eng bash .repo/local_manifests/build.sh`. Engineering builds are for debugging only: adb runs as root and extra debug tools are included.

## Important checks

- After sync, confirm source projects are populated at `device/google/coral`, `vendor/google/coral` and `kernel/google/msm-4.14`, and that `repo manifest -o - | grep evox-coral` shows `resurrected-remix-dt` as the device tree revision.
- `rr-preflight.sh` checks the Resurrected Remix paths this port depends on (`vendor/rr/config/common_full_phone.mk`, `vendor/rr/vars/aosp_target_release`) and prints how RR's vendor config handles face unlock and GMS.
- The device tree's `TARGET_PROVIDES_FACE_UNLOCK_HAL := true` was written for Evolution X's FaceUnlock packaging. Confirm from the preflight output that RR does not package a generic camera-based face unlock next to the stock IR hardware service, and add RR's own opt-out flag if it has one.
- Resurrected Remix official builds ship with Google apps. Confirm how RR's vendor config switches them on and that the device tree's GMS flags match, so two GMS sources are not pulled in.
- The device-specific `GoogleOsloSystemUIOverlay` contains production SystemUI allowlist entries for Motion Sense plugins. RR's SystemUI differs from Evolution X's, so real-world Oslo plugin loading needs validation.
- `GoogleCameraCoral` uses the original signed 8.7.250.494820638.44 camera APK set; checking the bundle and its split APK modules requires the vendor binaries to be available.
- The face-framework compatibility script was written against Evolution X's Android 17 framework. RR's `frameworks/base` is different. If the script refuses to patch, inspect RR's framework source rather than bypassing the guard.
- The vendor tree retains `.lfsconfig` pointing at the original LFS host. The GitHub repository does not automatically duplicate those LFS binaries.
- No Evolution X, RisingOS or InfinityX repository is modified by this branch.

## Phone validation after a successful flash

Check boot completion, Face Unlock enrollment/unlock/removal, front/rear camera and portrait/video, Motion Sense radar/music gestures, and Google Camera app signature and version. Collect `adb logcat -b all -d` and `adb shell dmesg` if any of these fail. Do not advertise the port as verified until testing on coral succeeds.
