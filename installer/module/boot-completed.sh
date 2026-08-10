#!/system/bin/sh
############################################
# Runs as root, once per boot, once ksud's "boot-completed" module stage
# fires (i.e. once Android is fully up and PackageManager is available --
# this is NOT part of the TWRP flash itself, it's a normal KernelSU module
# staged directly onto /data by the installer). Installs or updates the
# bundled KernelSU Next manager APK silently, no user tap needed, the same
# way Magisk keeps its own manager app current.
############################################

MODDIR=${0%/*}
cd "$MODDIR" || exit 0

PKG="__MANAGER_PKG__"
APK="$MODDIR/manager.apk"
LOG="$MODDIR/install.log"

[ -f "$APK" ] || exit 0

# PackageManager can be up but not fully settled the instant this stage
# fires -- retry a few times instead of failing on a transient error.
i=0
while [ "$i" -lt 5 ]; do
  if pm install -r -d "$APK" > "$LOG" 2>&1; then
    echo "$(date): installed/updated $PKG OK" >> "$LOG"
    exit 0
  fi
  i=$((i + 1))
  sleep 3
done

echo "$(date): failed to install $PKG after $i attempts" >> "$LOG"
