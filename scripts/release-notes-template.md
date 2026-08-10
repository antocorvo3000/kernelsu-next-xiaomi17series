**KernelSU-Next for Xiaomi 17 Series** — maintained by {{MAINTAINER}}, automatically built from upstream KernelSU-Next release: {{UPSTREAM_URL}}

Patches KernelSU-Next (LKM mode) onto the currently-installed stock boot/init_boot image -- the kernel Image itself is never recompiled or replaced. Flashable from TWRP. Targets KMI `{{KMI}}`, supports all Xiaomi 17 Series devices (nezha/popsicle/pandora/pudding -- 17 Ultra/17 Pro Max/17 Pro/17).

Flash from TWRP like any other zip. See the repo README for the pre-flight checks, flashing steps, and the manual `ksud boot-restore --flash` uninstall command.

Not affiliated with the KernelSU-Next project; this is an unofficial, automated repackage that bundles their published `ksud` binary and `.ko` module as-is.
