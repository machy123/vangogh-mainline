#!/bin/sh
# Build an aarch64 initramfs from the Alpine minirootfs plus our init.
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

ALPINE_BRANCH="${ALPINE_BRANCH:-v3.20}"
ALPINE_VERSION="${ALPINE_VERSION:-3.20.9}"
ROOTFS="build/dl/alpine-minirootfs-${ALPINE_VERSION}-aarch64.tar.gz"
ROOTFS_URL="https://dl-cdn.alpinelinux.org/alpine/${ALPINE_BRANCH}/releases/aarch64/alpine-minirootfs-${ALPINE_VERSION}-aarch64.tar.gz"

mkdir -p build/dl
if [ ! -f "$ROOTFS" ]; then
    curl -L --fail --retry 3 -o "$ROOTFS" "$ROOTFS_URL"
fi

rm -rf out/initramfs-root
mkdir -p out/initramfs-root
tar -xzf "$ROOTFS" -C out/initramfs-root

cp -a initramfs/. out/initramfs-root/
mkdir -p out/initramfs-root/dev out/initramfs-root/proc out/initramfs-root/sys \
         out/initramfs-root/tmp out/initramfs-root/run out/initramfs-root/newroot \
         out/initramfs-root/etc out/initramfs-root/var/run
chmod +x out/initramfs-root/init

# -R 0:0 keeps the cpio ownership sane even when built by a normal user.
( cd out/initramfs-root && find . | cpio -o -H newc -R 0:0 2>/dev/null | gzip -9 ) > out/initramfs.cpio.gz
ls -lh out/initramfs.cpio.gz
