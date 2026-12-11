#!/bin/sh
# Flash the mainline boot image and reboot into the initramfs.
# The stock dtbo is erased so the bootloader accepts the appended mainline DTB.
set -eu

[ -f out/boot.img ] || { echo "missing out/boot.img" >&2; exit 1; }

PRODUCT="$(fastboot getvar product 2>/dev/null | sed -n 's/^product: //p' | tr -d '\r')"
if [ "$PRODUCT" != "vangogh" ]; then
    echo "device is '${PRODUCT:-unknown}', expected vangogh; refusing to flash" >&2
    exit 1
fi

SLOT="$(fastboot getvar current-slot 2>/dev/null | sed -n 's/^current-slot: //p' | tr -d '\r' || true)"
SLOT_ARG=""
[ -n "$SLOT" ] && SLOT_ARG="--slot all"

# shellcheck disable=SC2086
fastboot $SLOT_ARG erase dtbo
# shellcheck disable=SC2086
fastboot $SLOT_ARG flash boot out/boot.img
fastboot reboot
