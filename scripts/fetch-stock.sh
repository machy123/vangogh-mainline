#!/bin/sh
# Extract the stock boot/dtbo/vbmeta images from the official vangogh fastboot ROM.
#
# Usage:
#   ROM_FILE=/path/to/vangogh_images_V13.0.9.0.SJVCNXM_20221102.0000.00_12.0_cn_2a6eaf2737.tgz \
#     ./scripts/fetch-stock.sh
#
# Or set ROM_URL to download it first:
#   ROM_URL=https://... ./scripts/fetch-stock.sh
#
# The official package is ~5.4 GB; MD5 is checked by default.
set -eu

ROM_FILE="${ROM_FILE:-stock/rom.tgz}"
ROM_URL="${ROM_URL:-}"
ROM_MD5="${ROM_MD5:-2a6eaf2737c8a3256e7cdb35b3d74e5b}"

mkdir -p stock

if [ ! -f "$ROM_FILE" ] && [ -n "$ROM_URL" ]; then
    echo "downloading $ROM_URL"
    curl -L --fail --retry 3 -o "$ROM_FILE" "$ROM_URL"
fi

if [ ! -f "$ROM_FILE" ]; then
    cat >&2 <<EOF
ROM not found: $ROM_FILE

Download the official fastboot package
  vangogh_images_V13.0.9.0.SJVCNXM_20221102.0000.00_12.0_cn_2a6eaf2737.tgz
and either put it at $ROM_FILE or set ROM_FILE=/path/to/file.tgz.
Set ROM_URL=... to let this script download it.
EOF
    exit 1
fi

if [ "${SKIP_MD5:-0}" != "1" ] && command -v md5sum >/dev/null 2>&1; then
    sum="$(md5sum "$ROM_FILE" | awk '{print $1}')"
    if [ "$sum" != "$ROM_MD5" ]; then
        echo "MD5 mismatch for $ROM_FILE: got $sum, expected $ROM_MD5" >&2
        exit 1
    fi
fi

tar -xzf "$ROM_FILE" -C stock --wildcards \
    '*/images/boot.img' 'images/boot.img' \
    '*/images/dtbo.img' 'images/dtbo.img' \
    '*/images/vbmeta.img' 'images/vbmeta.img'

for img in boot dtbo vbmeta; do
    src="$(find stock -type f -name "$img.img" | head -n 1)"
    if [ -z "$src" ]; then
        echo "missing $img.img in $ROM_FILE" >&2
        exit 1
    fi
    cp "$src" "stock/$img.img"
done

# Keep only the three images we need; the extracted tree is several GB.
find stock -mindepth 1 -maxdepth 1 -type d -name 'vangogh_images_*' -exec rm -rf {} +

sha256sum stock/boot.img stock/dtbo.img stock/vbmeta.img > stock/SHA256SUMS
cat stock/SHA256SUMS
