#!/usr/bin/env python3
"""Source-tree build fixes for VoltageOS Android 17 on Pixel 4 XL (coral).

Three small edits to synced projects that are not part of this manifest repo:

  camera-namespace   hardware/google/camera/Android.bp
      Declare soong_namespace {} so the source camera HAL stops colliding with
      the prebuilt camera provider of the same name in vendor/google/coral.
  emulated-imports   hardware/google/camera/devices/EmulatedCamera/Android.bp
      Import hardware/google/camera into the EmulatedCamera namespace so its
      modules still see libgooglecamerahal_headers, lib_profiler and
      libgooglecamerahalutils.
  drop-sample-apns   build/make/target/product/aosp_product.mk
      Drop the sample apns-conf.xml PRODUCT_COPY_FILES rule; Soong already
      installs product/etc/apns-conf.xml.

Every fix is idempotent. A file that no longer looks as expected is reported as
UNEXPECTED and nothing is written: inspect the updated upstream file instead of
bypassing the guard.

  --check    report the state of each fix, change nothing
  --apply    apply pending fixes (all or nothing)
  --revert   restore the three files from git; run before a later `repo sync`

Run from the VoltageOS checkout root, or pass --root.
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

CAMERA_NS = "hardware/google/camera"
APN_RULE = "device/sample/etc/apns-full-conf.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/apns-conf.xml"

APPLIED, PENDING, NOT_NEEDED, UNEXPECTED = "applied", "pending", "not-needed", "UNEXPECTED"

# soong_namespace only accepts an `imports` list, so its body never has nested braces.
NAMESPACE = re.compile(r"^soong_namespace\s*\{(?P<body>[^{}]*)\}", re.M)
BP_COMMENT = re.compile(r"//[^\n]*|/\*.*?\*/", re.S)
IMPORTS_ONLY = re.compile(r"\s*(?:imports\s*:\s*\[(?P<items>[^\]]*)\]\s*,?\s*)?")


def read_text(path):
    with open(path, encoding="utf-8", errors="surrogateescape", newline="") as handle:
        return handle.read()


def write_text(path, text):
    with open(path, "w", encoding="utf-8", errors="surrogateescape", newline="") as handle:
        handle.write(text)


def plan_camera_namespace(text):
    if NAMESPACE.search(text):
        return APPLIED, None, "soong_namespace already declared"
    return PENDING, "soong_namespace {\n}\n\n" + text, "declare soong_namespace {}"


def render_namespace(imports):
    items = "".join('        "%s",\n' % name for name in imports)
    return "soong_namespace {\n    imports: [\n" + items + "    ],\n}"


def plan_emulated_imports(text):
    match = NAMESPACE.search(text)
    if not match:
        return NOT_NEEDED, None, "no soong_namespace in this file; modules use the parent namespace"
    body = BP_COMMENT.sub("", match.group("body"))
    parsed = IMPORTS_ONLY.fullmatch(body)
    if not parsed:
        return UNEXPECTED, None, "soong_namespace has properties other than imports"
    imports = re.findall(r'"([^"]*)"', parsed.group("items") or "")
    if CAMERA_NS in imports:
        return APPLIED, None, "already imports " + CAMERA_NS
    block = render_namespace([CAMERA_NS] + imports)
    return PENDING, text[: match.start()] + block + text[match.end():], "import " + CAMERA_NS


def plan_drop_sample_apns(text):
    lines = text.splitlines(keepends=True)
    hits = [
        index for index, line in enumerate(lines)
        if APN_RULE in line and not line.lstrip().startswith("#")
    ]
    if not hits:
        return APPLIED, None, "sample apns-conf.xml copy rule not present"
    if len(hits) > 1:
        return UNEXPECTED, None, "sample apns-conf.xml copy rule appears more than once"
    last = hits[0]
    if lines[last].rstrip().endswith("\\"):
        return UNEXPECTED, None, "rule is followed by more PRODUCT_COPY_FILES entries; edit by hand"
    if lines[last].lstrip().startswith("PRODUCT_COPY_FILES"):
        first = last
    elif last > 0 and lines[last - 1].strip() == "PRODUCT_COPY_FILES += \\":
        first = last - 1
    else:
        return UNEXPECTED, None, "rule sits inside a longer PRODUCT_COPY_FILES list; edit by hand"
    # Take the explanatory comment above the rule with it.
    while (first > 0 and lines[first - 1].lstrip().startswith("#")
           and re.search(r"telephony|apn", lines[first - 1], re.I)):
        first -= 1
    del lines[first:last + 1]
    # Never leave two blank lines in a row behind.
    if 0 < first < len(lines) and not lines[first - 1].strip() and not lines[first].strip():
        del lines[first]
    return PENDING, "".join(lines), "remove the sample apns-conf.xml PRODUCT_COPY_FILES rule"


# (name, project dir, file inside the project, planner)
FIXES = [
    ("camera-namespace", "hardware/google/camera", "Android.bp", plan_camera_namespace),
    ("emulated-imports", "hardware/google/camera", "devices/EmulatedCamera/Android.bp", plan_emulated_imports),
    ("drop-sample-apns", "build/make", "target/product/aosp_product.mk", plan_drop_sample_apns),
]


def revert(root):
    failed = False
    for name, project, rel, _planner in FIXES:
        shown = project + "/" + rel
        repo = str(root / project)
        diff = subprocess.run(["git", "-C", repo, "diff", "--quiet", "HEAD", "--", rel])
        if diff.returncode == 0:
            print("[clean] %s: %s" % (name, shown))
        elif diff.returncode == 1:
            restored = subprocess.run(["git", "-C", repo, "checkout", "HEAD", "--", rel])
            if restored.returncode == 0:
                print("[restored] %s: %s" % (name, shown))
            else:
                print("[FAILED] %s: %s" % (name, shown), file=sys.stderr)
                failed = True
        else:
            print("[FAILED] %s: %s (not a git project?)" % (name, shown), file=sys.stderr)
            failed = True
    return 1 if failed else 0


def main():
    parser = argparse.ArgumentParser(description="VoltageOS coral source-tree build fixes")
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--check", action="store_true", help="report the state of each fix; change nothing")
    mode.add_argument("--apply", action="store_true", help="apply pending fixes")
    mode.add_argument("--revert", action="store_true", help="restore the fixed files from git (run before repo sync)")
    parser.add_argument("--root", default=".", help="VoltageOS checkout root (default: current directory)")
    args = parser.parse_args()

    root = Path(args.root).resolve()
    if not (root / "build" / "envsetup.sh").is_file():
        print("Run this from the VoltageOS checkout root (or pass --root).", file=sys.stderr)
        return 1
    if args.revert:
        return revert(root)

    plans = []
    for name, project, rel, planner in FIXES:
        path = root / project / rel
        shown = project + "/" + rel
        if not path.is_file():
            plans.append((name, shown, path, UNEXPECTED, None, "file not found; is the project synced?"))
            continue
        state, new_text, note = planner(read_text(path))
        plans.append((name, shown, path, state, new_text, note))

    for name, shown, _path, state, _new_text, note in plans:
        print("[%s] %s: %s - %s" % (state, name, shown, note))

    if any(plan[3] == UNEXPECTED for plan in plans):
        print("Refusing to continue: inspect the files marked UNEXPECTED.", file=sys.stderr)
        return 1
    if args.apply:
        for _name, shown, path, state, new_text, _note in plans:
            if state == PENDING:
                write_text(path, new_text)
                print("wrote " + shown)
    return 0


if __name__ == "__main__":
    sys.exit(main())
