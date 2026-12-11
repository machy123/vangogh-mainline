#!/bin/sh
# Vendor the SM7250 mainline patch stack from avicii-mainline (GPL-2.0).
# Board-specific patches 10/12/14 are intentionally not in patches/series.
set -eu

REPO="${PATCH_REPO:-https://github.com/lazybrar/avicii-mainline.git}"
CLONE="build/avicii-mainline"
DEST="patches/upstream"

mkdir -p build "$DEST"
if [ ! -d "$CLONE/.git" ]; then
    git clone --depth 1 "$REPO" "$CLONE"
fi
git -C "$CLONE" rev-parse HEAD > "$DEST/SOURCE_COMMIT"

for f in \
    01-bindings.patch \
    02-clk.patch \
    03-pinctrl.patch \
    04-interconnect.patch \
    05-soc-pm.patch \
    06-ufs.patch \
    07-display.patch \
    08-iommu.patch \
    09-power.patch \
    11-remoteproc.patch \
    13-media.patch \
    14-dts.patch \
    COMMITS.txt
do
    # Normalize CRLF: a Windows clone with core.autocrlf=true must not
    # produce patches that Linux git apply rejects.
    tr -d '\r' < "$CLONE/patches/$f" > "$DEST/$f"
done

sha256sum "$DEST"/*.patch > "$DEST/SHA256SUMS"
cat "$DEST/SHA256SUMS"
