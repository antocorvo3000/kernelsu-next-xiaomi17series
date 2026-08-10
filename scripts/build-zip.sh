#!/usr/bin/env bash
#
# build-zip.sh <ko_file> <ksud_file> <apk_file> <upstream_tag> <out_zip>
#
# Assembles the KernelSU-Next (LKM) installer zip for the Xiaomi 17 Series
# (flashable from TWRP) from a downloaded upstream .ko module + ksud binary
# + manager APK.
#
# All path arguments are resolved to absolute paths BEFORE any `cd`, on
# purpose: a sibling repo (kokuban-kernel-slotfix/scripts/repack.sh) once
# resolved its output path *after* cd'ing into a temp workdir, so its own
# `trap rm -rf` cleanup silently destroyed the very file it had just
# written. Don't repeat that.

set -euo pipefail

if [ "$#" -ne 5 ]; then
  echo "usage: $0 <ko_file> <ksud_file> <apk_file> <upstream_tag> <out_zip>" >&2
  exit 1
fi

to_abs() {
  case "$1" in
    /*) printf '%s\n' "$1" ;;
    *)  printf '%s\n' "$(pwd)/$1" ;;
  esac
}

KO_FILE="$(to_abs "$1")"
KSUD_FILE="$(to_abs "$2")"
APK_FILE="$(to_abs "$3")"
UPSTREAM_TAG="$4"
OUT_ZIP="$(to_abs "$5")"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# shellcheck source=/dev/null
. "$REPO_ROOT/config.env"

[ -f "$KO_FILE" ] || { echo "error: ko file not found: $KO_FILE" >&2; exit 1; }
[ -f "$KSUD_FILE" ] || { echo "error: ksud file not found: $KSUD_FILE" >&2; exit 1; }
[ -f "$APK_FILE" ] || { echo "error: apk file not found: $APK_FILE" >&2; exit 1; }

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

ZIP_ROOT="$WORKDIR/zip"
mkdir -p "$ZIP_ROOT/META-INF/com/google/android" "$ZIP_ROOT/tools" "$ZIP_ROOT/module"

cp "$KO_FILE" "$ZIP_ROOT/tools/$KO_ASSET_NAME"
cp "$KSUD_FILE" "$ZIP_ROOT/tools/ksud"
chmod 755 "$ZIP_ROOT/tools/ksud"

SED_ARGS=(
  -e "s/__KSU_TAG__/${UPSTREAM_TAG}/g"
  -e "s/__EXPECTED_KMI__/${KMI}/g"
  -e "s/__KO_FILENAME__/${KO_ASSET_NAME}/g"
  -e "s/__DEVICE_CODENAMES__/${DEVICE_CODENAMES}/g"
  -e "s/__MAINTAINER__/${MAINTAINER}/g"
  -e "s/__MANAGER_PKG__/${MANAGER_PKG}/g"
)

sed "${SED_ARGS[@]}" "$REPO_ROOT/installer/update-binary.template" > "$ZIP_ROOT/META-INF/com/google/android/update-binary"
chmod 755 "$ZIP_ROOT/META-INF/com/google/android/update-binary"

# Manager-APK auto-install module (staged directly onto /data/adb/modules by
# update-binary after a successful boot-patch; runs like any other KernelSU
# module from the next boot onward -- see installer/module/boot-completed.sh).
cp "$APK_FILE" "$ZIP_ROOT/module/manager.apk"
sed "${SED_ARGS[@]}" "$REPO_ROOT/installer/module/module.prop.template" > "$ZIP_ROOT/module/module.prop"
sed "${SED_ARGS[@]}" "$REPO_ROOT/installer/module/boot-completed.sh" > "$ZIP_ROOT/module/boot-completed.sh"
chmod 755 "$ZIP_ROOT/module/boot-completed.sh"

cat > "$ZIP_ROOT/META-INF/com/google/android/updater-script" <<'EOF'
# installer logic lives entirely in update-binary (shell script, TWRP-only
# flashable-zip format) -- this file is unused edify boilerplate, kept only
# because some recovery zip validators require it to exist and be non-empty.
EOF

mkdir -p "$(dirname "$OUT_ZIP")"
rm -f "$OUT_ZIP"
( cd "$ZIP_ROOT" && zip -qr "$OUT_ZIP" . )

echo "built: $OUT_ZIP"
