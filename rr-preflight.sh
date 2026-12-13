#!/usr/bin/env bash
# Resurrected Remix coral preflight.
# Run from the Android source root AFTER `repo sync`:
#   bash .repo/local_manifests/rr-preflight.sh
# Exit code 1 means a hard requirement is missing. [info] lines are for you to read.
set -u
fail=0
ok()   { printf '  [ok]   %s\n' "$*"; }
bad()  { printf '  [FAIL] %s\n' "$*"; fail=1; }
warn() { printf '  [warn] %s\n' "$*"; }

echo "== Resurrected Remix / coral preflight =="
echo
echo "-- 1. ROM source"
if [ -d vendor/rr ]; then ok "vendor/rr present"; else
  bad "vendor/rr missing. Not a Resurrected Remix tree. Init with: repo init -u https://github.com/ResurrectedRemixOS/manifest -b rr-17.0 --git-lfs"
fi
if [ -f vendor/rr/vars/aosp_target_release ]; then
  rel="$(. vendor/rr/vars/aosp_target_release >/dev/null 2>&1; echo "${aosp_target_release:-<unset>}")"
  ok "aosp_target_release = ${rel}"
else
  bad "vendor/rr/vars/aosp_target_release missing (build.sh sources it before lunch)"
fi
if [ -f vendor/rr/config/common_full_phone.mk ]; then
  ok "vendor/rr/config/common_full_phone.mk present"
else
  bad "vendor/rr/config/common_full_phone.mk missing. Fix the inherit-product line in device/google/coral/rr_coral.mk to the real path"
fi

echo
echo "-- 2. coral trees"
for p in device/google/coral vendor/google/coral kernel/google/msm-4.14; do
  if [ -d "$p" ] && [ -n "$(ls -A "$p" 2>/dev/null)" ]; then ok "$p populated"; else bad "$p missing or empty"; fi
done
if command -v repo >/dev/null 2>&1; then
  m="$(repo manifest -o - 2>/dev/null | grep -F 'evox-coral-dt' || true)"
  case "$m" in
    *resurrected-remix-dt*) ok "device tree resolves to branch resurrected-remix-dt" ;;
    "") warn "evox-coral-dt not found in the resolved manifest" ;;
    *) bad "device tree is NOT on resurrected-remix-dt: $m" ;;
  esac
else
  warn "repo not in PATH, skipped revision check"
fi

echo
echo "-- 3. product wiring"
[ -f device/google/coral/rr_coral.mk ] && ok "rr_coral.mk present" || bad "device/google/coral/rr_coral.mk missing"
grep -q 'rr_coral' device/google/coral/AndroidProducts.mk 2>/dev/null \
  && ok "AndroidProducts.mk lists rr_coral" || bad "AndroidProducts.mk does not mention rr_coral"
if [ ! -d vendor/lineage ] && [ -d device/google/coral ]; then
  n="$(grep -rIn --exclude-dir=.git 'vendor/lineage/' device/google/coral 2>/dev/null | grep -vcE '^[^:]+:[0-9]+:[[:space:]]*#')"
  if [ "${n:-0}" -gt 0 ]; then
    bad "RR has no vendor/lineage but the device tree references it in ${n} place(s):"
    grep -rIn --exclude-dir=.git 'vendor/lineage/' device/google/coral 2>/dev/null | head -n 15 | sed 's/^/           /'
  else ok "no vendor/lineage references"; fi
fi

echo
echo "-- 4. Evolution X leftovers in the device tree"
left="$(grep -rIn --exclude-dir=.git -iE 'evolution|vendor/evolution|\bEVO_' device/google/coral 2>/dev/null | head -n 15)"
if [ -n "$left" ]; then warn "found, review:"; echo "$left" | sed 's/^/           /'; else ok "none"; fi

echo
echo "-- 5. How RR handles FACE UNLOCK"
grep -rIn -E 'FACE_UNLOCK|FaceUnlock|face_unlock' vendor/rr --include='*.mk' 2>/dev/null | head -n 25 | sed 's/^/  [info] /'
echo "  [info] --- flags the coral tree sets:"
grep -rIn -E 'FACE_UNLOCK|FaceUnlock' device/google/coral --include='*.mk' 2>/dev/null | grep -v '^\S*:\s*[0-9]*:\s*#' | head -n 15 | sed 's/^/  [info] /'

echo
echo "-- 6. How RR handles GMS"
ls -d vendor/*gms* vendor/*gapps* vendor/google* 2>/dev/null | sed 's/^/  [info] dir: /'
grep -rIn -E 'WITH_GMS|vendor/gms|GAPPS|gapps' vendor/rr --include='*.mk' 2>/dev/null | head -n 25 | sed 's/^/  [info] /'
echo "  [info] --- flags the coral tree sets:"
grep -rIn -E 'WITH_GMS|PRODUCT_GMS|\bGMS\b' device/google/coral --include='*.mk' 2>/dev/null | head -n 15 | sed 's/^/  [info] /'

echo
if [ "$fail" -eq 0 ]; then echo "Preflight passed (review the [warn]/[info] lines)."; else echo "Preflight FAILED - fix the [FAIL] items before building."; fi
exit "$fail"
