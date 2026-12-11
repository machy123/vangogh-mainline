#!/bin/sh
# Pack the kernel, initramfs and vangogh DTB into an Android boot image (v2).
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

for f in out/Image.gz out/initramfs.cpio.gz out/sm7250-xiaomi-vangogh.dtb; do
    [ -f "$f" ] || { echo "missing $f; run build-kernel.sh and mkinitramfs.sh first" >&2; exit 1; }
done

"${PYTHON:-python3}" "$ROOT/tools/mkbootimg.py" --header_version 2 \
    --kernel out/Image.gz \
    --ramdisk out/initramfs.cpio.gz \
    --dtb out/sm7250-xiaomi-vangogh.dtb \
    --pagesize 4096 --base 0x0 --kernel_offset 0x8000 \
    --ramdisk_offset 0x1000000 --tags_offset 0x100 --dtb_offset 0x1f00000 \
    --cmdline "clk_ignore_unused pd_ignore_unused regulator_ignore_unused watchdog.handle_boot_enabled=0 console=tty0 fbcon=font:TER16x32 loglevel=8 ignore_loglevel printk.time=1 printk.devkmsg=on rdinit=/init panic=5" \
    -o out/boot.img

ls -lh out/boot.img
