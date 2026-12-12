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

# The initramfs loads no modules. Every boot-critical driver must be =y in the
# resolved config; a symbol that kconfig quietly demoted to =m ships a dead image.
missing=""
for sym in CONFIG_QCOM_WDT CONFIG_PHY_QCOM_USB_SNPS_FEMTO_V2 \
           CONFIG_POWER_RESET_QCOM_PON CONFIG_PSTORE_RAM \
           CONFIG_SCSI_UFS_QCOM CONFIG_PHY_QCOM_QMP_UFS \
           CONFIG_USB_DWC3_QCOM CONFIG_USB_CONFIGFS \
           CONFIG_INTERCONNECT_QCOM_SM7250 CONFIG_I2C_QCOM_GENI \
           CONFIG_DRM_MSM CONFIG_DRM_PANEL_XIAOMI_J9_38_0A_0A \
           CONFIG_REGULATOR_QCOM_LABIBB; do
    grep -q "^$sym=y$" out/.config || missing="$missing $sym"
done
if [ -n "$missing" ]; then
    echo "not built in:$missing" >&2
    exit 1
fi
echo "config check: boot-critical drivers are built in"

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
