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

## Before flashing

Verify the build and test boot, Face Unlock enrollment/unlock/removal, front and rear camera (including GCam), and Motion Sense gestures on the actual device. A successful build alone does not establish that the ROM boots or that these features work. Keep recovery/fastboot access available and capture boot logs if a test build fails.
