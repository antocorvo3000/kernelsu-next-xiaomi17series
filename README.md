# KernelSU-Next for Xiaomi 17 Series (auto-updating)

Maintained by **[antocorvo3000](https://github.com/antocorvo3000)**.

Roots a Xiaomi 17 Series device with [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next) using its **LKM (Loadable Kernel Module)** method: it patches the ramdisk of the currently-installed `init_boot`/`boot` image to load a signed `.ko` module at boot. **The kernel Image itself is never recompiled or replaced** — it stays byte-identical to stock. Delivered as a zip flashable from TWRP.

Covers all 4 Xiaomi 17 Series devices: **nezha** / 17 Ultra, **popsicle** / 17 Pro Max, **pandora** / 17 Pro, **pudding** / 17. They share the same SM8850 platform and GKI KMI (`android16-6.12`) — the same assumption already relied on by the [Kokuban kernel](https://github.com/YuzakiKokuban/android_kernel_xiaomi_sm8850)'s own single AnyKernel3 zip, which ships one kernel build for all 4 device codenames.

The manager app (`com.rifsxd.ksunext`) also installs and updates **itself automatically** after the first reboot — no manual APK tap needed, the same way Magisk keeps its own manager current. See [How the manager app gets installed](#how-the-manager-app-gets-installed) below for exactly how, since TWRP itself can't run `pm install`.

This is an **unofficial, independent repackage**. All credit for KernelSU-Next itself belongs to the [KernelSU-Next project](https://github.com/KernelSU-Next/KernelSU-Next). Nothing in `ksud`, the `.ko` module, or the manager APK is modified — they're bundled exactly as published upstream.

## How the automation works

`.github/workflows/publish-release.yml` runs every 6 hours (and can be triggered manually via the Actions tab):

1. Checks the latest release on `KernelSU-Next/KernelSU-Next`.
2. If it hasn't already been published here (checked by release tag), downloads that release's `android16-6.12_kernelsu.ko` module, `ksud-aarch64-linux-android` binary, and the plain (non-"-spoofed") manager APK.
3. Builds a fresh installer zip (flashable from TWRP) bundling all three, plus a small installer script and a tiny auto-update module.
4. Publishes it as a new [Release](../../releases) here, tagged the same as upstream, and also updates the rolling **`v1-latest`** release — a stable, bookmarkable download link that always points at whatever the current build is.

No kernel/module/app compilation happens in this repository — it only repackages already-built upstream binaries into a flashable zip.

## How the manager app gets installed

TWRP has no running Android package manager, so `update-binary` can't just call `pm install` during the flash. Instead, once the boot-patch itself succeeds, the installer stages a small, standard KernelSU module directly onto `/data/adb/modules/kernelsu_next_manager_updater/` (the same location `ksud module install` would use, just written directly since TWRP can already write to `/data` without Android being booted). That module's `boot-completed.sh` then runs **as root, automatically, once per boot** once Android is actually fully up (this is a normal KernelSU module stage, not part of the TWRP flash) and silently runs `pm install -r -d` on the bundled `manager.apk` — installing it on first boot, and updating it in place on every later flash of a newer zip. If `/data` isn't decrypted/writable at flash time (staging is best-effort), root itself is unaffected — you'd just install `module/manager.apk` from the zip manually that one time.

## Usage

1. Download the zip from the [`v1-latest` release](../../releases/tag/v1-latest) (always current) or a specific tagged release.
2. Reboot your device into TWRP.
3. **Before flashing**, from a TWRP adb shell, it's worth sanity-checking the bundled `ksud` runs correctly on your device without touching anything:
   ```
   adb push tools/ksud /tmp/ksud-test   # extract tools/ksud from the zip on your PC first
   adb shell chmod 755 /tmp/ksud-test
   adb shell /tmp/ksud-test boot-info current-kmi
   adb shell /tmp/ksud-test boot-info default-partition
   ```
4. In TWRP, back up your `boot` and `init_boot` partitions (Backup menu) — belt-and-suspenders alongside `ksud`'s own internal backup.
5. Flash the zip from TWRP's **Install** menu like any other zip. Read the on-screen output carefully.
6. If it reports success, reboot to System. If it reports failure, **do not reboot** — investigate from TWRP first.

## Uninstalling / restoring stock

`ksud boot-restore` reads the stock backup it saved on-device during install — you don't need a version-matched zip to uninstall, any previously downloaded copy's `ksud` works:

```
adb push tools/ksud /data/local/tmp/ksud
adb shell chmod 755 /data/local/tmp/ksud
adb shell /data/local/tmp/ksud boot-restore --flash
```

That restores the boot/init_boot image only. To also remove the manager-app auto-update module (optional — it's inert without root anyway):

```
adb shell su -c "rm -rf /data/adb/modules/kernelsu_next_manager_updater"
```

## Safety notes

- The installer checks `/proc/bootconfig` (not `getprop` — deliberately, see [kokuban-kernel-slotfix](https://github.com/antocorvo3000/kokuban-kernel-slotfix) for why that matters on this device family) for `androidboot.product.hardware.sku` and refuses to touch any partition unless it matches one of the 4 supported codenames.
- If the on-device kernel's KMI doesn't match what the bundled module was built for, the installer still patches and flashes (with a warning) — a KMI-mismatched module simply fails to load at boot (standard Linux `vermagic` behavior), so the device still boots normally, just without root. It should not brick the device from this alone, but this repo makes no guarantees — this is a community convenience repackage, not an official release channel. Proceed at your own risk, and always keep a way to reflash stock firmware.

## Status

The boot-patch flow has been flashed and confirmed working on a real popsicle (17 Pro Max) unit — root active, KernelSU Next running. The manager-app auto-install module is implemented and unit-tested (build output verified, syntax-checked) but not yet confirmed on real hardware.

## License

The scripts, workflow, and installer logic in this repository (everything except `tools/` and `module/manager.apk` inside the built zip) are original work, licensed under the [Apache License 2.0](LICENSE).

The bundled binaries — `ksud`, the `.ko` LKM module, and the manager APK — are unmodified upstream builds from [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next), which is licensed under [GPL-3.0](https://github.com/KernelSU-Next/KernelSU-Next/blob/main/LICENSE). They remain under that license; nothing in this repo relicenses or modifies them.
