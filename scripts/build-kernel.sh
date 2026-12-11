#!/bin/sh
# Cross-build the aarch64 kernel and (once it exists) the vangogh DTB.
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

./scripts/fetch-kernel.sh
./scripts/apply-patches.sh

mkdir -p out
make -C build/linux O="$ROOT/out" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- defconfig

if ls configs/*.config >/dev/null 2>&1; then
    ARCH=arm64 build/linux/scripts/kconfig/merge_config.sh -m -O out out/.config configs/*.config
fi

make -C build/linux O="$ROOT/out" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- olddefconfig

DTBS=""
if [ -f build/linux/arch/arm64/boot/dts/qcom/sm7250-xiaomi-vangogh.dts ]; then
    DTBS="qcom/sm7250-xiaomi-vangogh.dtb"
fi

make -C build/linux O="$ROOT/out" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- \
    -j"$(nproc)" Image.gz $DTBS

cp out/arch/arm64/boot/Image.gz out/Image.gz
if [ -n "$DTBS" ]; then
    cp out/arch/arm64/boot/dts/qcom/sm7250-xiaomi-vangogh.dtb out/
fi

echo "built: out/Image.gz ${DTBS:+out/sm7250-xiaomi-vangogh.dtb}"
