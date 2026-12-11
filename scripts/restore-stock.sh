#!/bin/sh
# Restore the stock boot/dtbo/vbmeta images captured by fetch-stock.sh.
# Never touches xbl/abl/modemst*/persist/super.
set -eu

for f in stock/boot.img stock/dtbo.img stock/vbmeta.img; do
    [ -f "$f" ] || { echo "missing $f; run scripts/fetch-stock.sh first" >&2; exit 1; }
done

PRODUCT="$(fastboot getvar product 2>/dev/null | sed -n 's/^product: //p' | tr -d '\r')"
if [ "$PRODUCT" != "vangogh" ]; then
    echo "device is '${PRODUCT:-unknown}', expected vangogh; refusing to flash" >&2
    exit 1
fi

SLOT="$(fastboot getvar current-slot 2>/dev/null | sed -n 's/^current-slot: //p' | tr -d '\r' || true)"
SLOT_ARG=""
[ -n "$SLOT" ] && SLOT_ARG="--slot all"

# shellcheck disable=SC2086
fastboot $SLOT_ARG flash boot stock/boot.img
# shellcheck disable=SC2086
fastboot $SLOT_ARG flash dtbo stock/dtbo.img
# shellcheck disable=SC2086
fastboot $SLOT_ARG --disable-verity --disable-verification flash vbmeta stock/vbmeta.img
fastboot reboot
