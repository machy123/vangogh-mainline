#!/bin/sh
# Build a compressed cpio initramfs from initramfs/ plus a static busybox.
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

rm -rf out/initramfs-root
mkdir -p out/initramfs-root
cp -a initramfs/. out/initramfs-root/
mkdir -p out/initramfs-root/dev out/initramfs-root/proc out/initramfs-root/sys \
         out/initramfs-root/tmp out/initramfs-root/run out/initramfs-root/newroot \
         out/initramfs-root/bin out/initramfs-root/etc out/initramfs-root/var/run
chmod +x out/initramfs-root/init

[ -x /bin/busybox ] || { echo "busybox-static is required" >&2; exit 1; }
cp /bin/busybox out/initramfs-root/bin/busybox
if [ -x /bin/busybox-extras ]; then
    cp /bin/busybox-extras out/initramfs-root/bin/busybox-extras
fi
/bin/busybox --install -s out/initramfs-root/bin

( cd out/initramfs-root && find . | cpio -o -H newc | gzip -9 ) > out/initramfs.cpio.gz
ls -lh out/initramfs.cpio.gz
