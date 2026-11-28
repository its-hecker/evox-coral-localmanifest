# DerpFest Android 17 — Google Pixel 4 XL (coral)

Maintainer: **Hecker** (`@its-hecker`). Device: Google Pixel 4 XL, codename `coral`.
ROM source: [DerpFest AOSP](https://github.com/DerpFest-AOSP/android_manifest), branch `17`.
This is an **unofficial** community device build; it is not an official DerpFest release.

The device tree branch is [`derpfest-dt`](https://github.com/its-hecker/evox-coral-dt/tree/derpfest-dt). It carries the Coral 3D face HAL, Motion Sense/Oslo support, and stock Google Camera packaging from the shared device tree. These device features need fresh build and on-device validation against DerpFest 17 before being considered working.

## Build

Use a Linux build host with the prerequisites in the DerpFest build documentation, including `repo`, Python 3, and Git LFS.

```bash
mkdir -p ~/derpfest-coral
cd ~/derpfest-coral
repo init -u https://github.com/DerpFest-AOSP/android_manifest -b 17 --git-lfs
git clone -b Derpfest https://github.com/its-hecker/evox-coral-localmanifest.git .repo/local_manifests
repo sync -c --fail-fast --no-clone-bundle --no-tags -j4
bash .repo/local_manifests/build.sh
```

The helper initializes the kernel submodule, pulls Coral vendor LFS objects, validates the stock camera payload, applies guarded face-framework compatibility fixes, and builds the community `lineage_coral` target. You can override the lunch target or build target, for example:

```bash
TARGET=lineage_coral-cp2a-user BUILD_TARGET=bacon bash .repo/local_manifests/build.sh
```

Do not remove the Coral vendor `git lfs pull` step unless all required LFS objects are confirmed to be present in the checkout. `repo init --git-lfs` helps for projects declaring LFS filters; the explicit vendor pull covers this device's proprietary repository as well.

## Boot-hang debugging (ADB at the boot logo)

DerpFest's `init` (`android_system_core`, `SetSafetyNetProps()`) force-sets `ro.adb.secure=1`, `ro.debuggable=0` and `ro.secure=1` on every build variant except `eng`, after the `build.prop` files load. On `userdebug` and `user` the phone therefore always waits for the on-device **Allow USB debugging?** prompt, which cannot appear while Android is hung at the boot logo (`adb devices` shows `unauthorized`), and a `ro.adb.secure=0` set in the device tree is overwritten. Build the `eng` variant when you need logs from a build that does not boot:

```bash
TARGET=lineage_coral-cp2a-eng bash .repo/local_manifests/build.sh
```

An `eng` image runs adbd without authentication and as root. Use it only on your own test phone, never publish it, and return to `userdebug` or `user` for normal and release builds.

Once the phone is flashed and `adb devices` lists it as `device`, capture logs from the host:

```bat
adb kill-server
adb wait-for-device
adb logcat -b all -d > boot.log
adb shell dmesg > dmesg.log
```

If `adb devices` lists nothing, the hang is before adbd/USB come up: boot recovery and, if the kernel has ramoops enabled, pull `/sys/fs/pstore`. A device listed as `recovery` is in recovery, not Android, and `adb logcat` may not be available there. `-b` is a `logcat` option: `adb logcat -b all -d` is valid, `adb -b all -d` is not.

## Before flashing

Verify the build and test boot, Face Unlock enrollment/unlock/removal, front and rear camera (including GCam), and Motion Sense gestures on the actual device. A successful build alone does not establish that the ROM boots or that these features work. Keep recovery/fastboot access available and capture boot logs if a test build fails.
