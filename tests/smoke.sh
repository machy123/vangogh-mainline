#!/bin/sh
# Smoke tests for the vangogh-mainline repo scripts and docs.
set -eu
cd "$(dirname "$0")/.."

fail=0
for f in scripts/fetch-stock.sh scripts/restore-stock.sh; do
  if [ ! -f "$f" ]; then
    echo "missing: $f"
    fail=1
    continue
  fi
  sh -n "$f" || fail=1
done

if [ ! -f .gitignore ]; then
  echo "missing: .gitignore"
  fail=1
elif ! grep -q '^stock/' .gitignore; then
  echo ".gitignore does not ignore stock/"
  fail=1
fi

if [ ! -f docs/device-baseline.md ]; then
  echo "missing: docs/device-baseline.md"
  fail=1
fi

if [ -f scripts/restore-stock.sh ] && ! grep -q 'vangogh' scripts/restore-stock.sh; then
  echo "restore-stock.sh lacks the vangogh product check"
  fail=1
fi

if [ -f scripts/fetch-stock.sh ]; then
  grep -q "'\*/images/boot.img'" scripts/fetch-stock.sh || { echo "fetch-stock.sh lacks the nested boot.img member"; fail=1; }
  if grep -q "'images/boot.img'" scripts/fetch-stock.sh; then
    echo "fetch-stock.sh lists a member that the official archive does not contain"
    fail=1
  fi
fi

# fastboot 37 prints getvar results on stderr; both scripts must read them.
for f in scripts/restore-stock.sh scripts/flash-boot.sh; do
  [ -f "$f" ] || continue
  grep -q 'fastboot getvar product 2>&1' "$f" || { echo "$f discards the fastboot getvar output"; fail=1; }
done
if [ -f scripts/restore-stock.sh ] && grep -q -- '--disable-verity' scripts/restore-stock.sh; then
  echo "restore-stock.sh patches the stock vbmeta; flash it unchanged"
  fail=1
fi

# Task 2: cloud build scaffold
for f in scripts/fetch-kernel.sh scripts/apply-patches.sh scripts/build-kernel.sh \
         .github/workflows/build.yml docs/design.md LICENSE README.md; do
  if [ ! -f "$f" ]; then
    echo "missing: $f"
    fail=1
  fi
done

for f in scripts/fetch-kernel.sh scripts/apply-patches.sh scripts/build-kernel.sh; do
  [ -f "$f" ] && { sh -n "$f" || fail=1; }
done

if [ -f scripts/fetch-kernel.sh ] && ! grep -q 'v7.3-rc7' scripts/fetch-kernel.sh; then
  echo "fetch-kernel.sh does not pin v7.3-rc7"
  fail=1
fi

if [ -f scripts/build-kernel.sh ] && ! grep -q 'sm7250-xiaomi-vangogh.dtb' scripts/build-kernel.sh; then
  echo "build-kernel.sh does not build the vangogh dtb"
  fail=1
fi

# The initramfs loads no modules, so the boot-critical drivers must resolve to =y
# after merge_config/olddefconfig; a silently demoted =m ships a dead boot image.
if [ -f scripts/build-kernel.sh ]; then
  grep -q 'not built in' scripts/build-kernel.sh || {
    echo "build-kernel.sh does not verify that boot-critical drivers are built in"
    fail=1
  }
  for sym in CONFIG_QCOM_WDT CONFIG_PHY_QCOM_USB_SNPS_FEMTO_V2 \
             CONFIG_POWER_RESET_QCOM_PON CONFIG_USB_DWC3_QCOM CONFIG_USB_CONFIGFS \
             CONFIG_INTERCONNECT_QCOM_SM7250 CONFIG_I2C_QCOM_GENI \
             CONFIG_DRM_MSM CONFIG_DRM_PANEL_XIAOMI_J9_38_0A_0A \
             CONFIG_REGULATOR_QCOM_LABIBB; do
    grep -q "$sym" scripts/build-kernel.sh || {
      echo "build-kernel.sh config check omits $sym"
      fail=1
    }
  done
fi

if [ -f .github/workflows/build.yml ] && ! grep -q 'ubuntu-24.04' .github/workflows/build.yml; then
  echo "workflow does not run on ubuntu-24.04"
  fail=1
fi

# Task 3: vendored patch stack
for f in scripts/fetch-patches.sh patches/series docs/patches.md; do
  if [ ! -f "$f" ]; then
    echo "missing: $f"
    fail=1
  fi
done

if [ -f scripts/fetch-patches.sh ]; then
  sh -n scripts/fetch-patches.sh || fail=1
fi

if [ -f patches/series ]; then
  while IFS= read -r p; do
    case "$p" in ''|'#'*) continue ;; esac
    [ -f "$p" ] || { echo "series references missing patch: $p"; fail=1; }
  done < patches/series
  grep -q '01-bindings.patch' patches/series || { echo "series lacks 01-bindings"; fail=1; }
fi

# Task 4: vangogh board DTS patch
DTS_PATCH=patches/vangogh/0100-arm64-dts-qcom-add-xiaomi-vangogh.patch
if [ ! -f "$DTS_PATCH" ]; then
  echo "missing: $DTS_PATCH"
  fail=1
else
  grep -q 'sm7250-xiaomi-vangogh.dts' "$DTS_PATCH" || { echo "DTS patch lacks the board dts"; fail=1; }
  grep -q 'xiaomi,vangogh' "$DTS_PATCH" || { echo "DTS patch lacks the vangogh compatible"; fail=1; }
  if grep -q 'hyp_mem:' "$DTS_PATCH"; then
    echo "DTS patch duplicates reserved-memory regions already in sm7250.dtsi"
    fail=1
  fi
  grep -q '&reserved_memory' "$DTS_PATCH" || { echo "DTS patch lacks the &reserved_memory additions"; fail=1; }
fi
if [ -f patches/series ] && ! grep -q '0100-arm64-dts-qcom-add-xiaomi-vangogh.patch' patches/series; then
  echo "series lacks the vangogh DTS patch"
  fail=1
fi
[ -f configs/vangogh-base.config ] || { echo "missing: configs/vangogh-base.config"; fail=1; }
if [ -f configs/vangogh-base.config ]; then
  for sym in CONFIG_QCOM_WDT=y CONFIG_PHY_QCOM_USB_SNPS_FEMTO_V2=y \
             CONFIG_POWER_RESET_QCOM_PON=y CONFIG_PSTORE_RAM=y \
             CONFIG_INTERCONNECT_QCOM_SM7250=y CONFIG_I2C_QCOM_GENI=y; do
    grep -q "^$sym\$" configs/vangogh-base.config || { echo "vangogh-base.config lacks $sym (must be built in, not a module)"; fail=1; }
  done
fi

# Task 7: Xiaomi j9-38-0a-0a panel driver
PANEL_PATCH=patches/vangogh/0200-drm-panel-add-xiaomi-j9-38-0a-0a.patch
if [ ! -f "$PANEL_PATCH" ]; then
  echo "missing: $PANEL_PATCH"
  fail=1
else
  grep -q 'panel-xiaomi-j9-38-0a-0a.c' "$PANEL_PATCH" || { echo "panel patch lacks the driver"; fail=1; }
  grep -q 'devm_drm_panel_alloc' "$PANEL_PATCH" || { echo "panel driver uses the removed drm_panel_init API"; fail=1; }
  grep -q 'xiaomi,j9-38-0a-0a' "$PANEL_PATCH" || { echo "panel patch lacks the panel node"; fail=1; }
  # mipi_dsi_dcs_write() returns the number of bytes sent on success, so the
  # init sequence must only abort on a negative return.
  if ! grep -A1 'j9_init_seq\[i\].len);' "$PANEL_PATCH" | grep -q 'if (ret < 0)'; then
    echo "panel driver treats the DCS byte count as an error and aborts the init sequence"
    fail=1
  fi
  # pre_enable runs from the last bridge to the first: without this flag the
  # panel's DCS commands go out before msm_dsi_host_enable() has powered the
  # host, and every transfer returns -EINVAL.
  grep -q 'prepare_prev_first = true' "$PANEL_PATCH" || { echo "panel driver does not request the DSI host to pre-enable first"; fail=1; }
  # The stock panel uses bl-dcs-big-endian: 0x51 carries MSB first, so a
  # standard little-endian DCS brightness write lands as a far lower value.
  grep -q 'brightness >> 8' "$PANEL_PATCH" || { echo "panel driver sends the DCS brightness little-endian"; fail=1; }
  # The stock sequence sends display-on after the video stream starts.
  if ! grep -A12 'static int j9_panel_enable' "$PANEL_PATCH" | grep -q 'mipi_dsi_dcs_set_display_on'; then
    echo "panel driver does not send display-on once the video stream runs"
    fail=1
  fi
fi
if [ -f patches/series ] && ! grep -q '0200-drm-panel-add-xiaomi-j9-38-0a-0a.patch' patches/series; then
  echo "series lacks the panel driver patch"
  fail=1
fi
[ -f configs/vangogh-display.config ] || { echo "missing: configs/vangogh-display.config"; fail=1; }
if [ -f configs/vangogh-display.config ]; then
  for sym in CONFIG_QCOM_OCMEM=y CONFIG_DRM_MSM=y CONFIG_DRM_MSM_DSI_7NM_PHY=y \
             CONFIG_REGULATOR_QCOM_LABIBB=y; do
    grep -q "^$sym\$" configs/vangogh-display.config || { echo "vangogh-display.config lacks $sym (DRM_MSM would be demoted to m)"; fail=1; }
  done
fi

# The AMOLED panel is dark without its ELVDD/ELVSS boosts (LAB/IBB on the PM8150L).
LABIBB_PATCH=patches/vangogh/0202-arm64-dts-qcom-pm8150l-add-labibb.patch
if [ ! -f "$LABIBB_PATCH" ]; then
  echo "missing: $LABIBB_PATCH"
  fail=1
else
  grep -q 'qcom,pmi8998-lab-ibb' "$LABIBB_PATCH" || { echo "LAB/IBB patch lacks the regulator node"; fail=1; }
  grep -q 'sc-err' "$LABIBB_PATCH" || { echo "LAB/IBB patch lacks the interrupt names"; fail=1; }
fi
if [ -f patches/series ] && ! grep -q '0202-arm64-dts-qcom-pm8150l-add-labibb.patch' patches/series; then
  echo "series lacks the LAB/IBB patch"
  fail=1
fi
if [ -f "$PANEL_PATCH" ]; then
  grep -q 'lab-supply = <&lab>' "$PANEL_PATCH" || { echo "panel node lacks lab-supply"; fail=1; }
  grep -q 'ibb-supply = <&ibb>' "$PANEL_PATCH" || { echo "panel node lacks ibb-supply"; fail=1; }
  grep -q 'regulator_get_optional(dev, "lab")' "$PANEL_PATCH" || { echo "panel driver does not handle the lab rail"; fail=1; }
  grep -q 'regulator_get_optional(dev, "ibb")' "$PANEL_PATCH" || { echo "panel driver does not handle the ibb rail"; fail=1; }
fi

# Task 8: FocalTech touch
TOUCH_PATCH=patches/vangogh/0201-arm64-dts-vangogh-touch.patch
if [ ! -f "$TOUCH_PATCH" ]; then
  echo "missing: $TOUCH_PATCH"
  fail=1
else
  grep -q 'focaltech,ft8719' "$TOUCH_PATCH" || { echo "touch patch lacks the FT8719 compatible"; fail=1; }
  grep -q 'touchscreen@38' "$TOUCH_PATCH" || { echo "touch patch lacks the touchscreen node"; fail=1; }
fi
if [ -f patches/series ] && ! grep -q '0201-arm64-dts-vangogh-touch.patch' patches/series; then
  echo "series lacks the touch patch"
  fail=1
fi
[ -f configs/vangogh-touch.config ] || { echo "missing: configs/vangogh-touch.config"; fail=1; }

# Task 5: initramfs and boot image packaging
for f in initramfs/init scripts/mkinitramfs.sh scripts/mkbootimg.sh configs/vangogh-usb.config; do
  [ -f "$f" ] || { echo "missing: $f"; fail=1; }
done
[ -f tools/mkbootimg.py ] || { echo "missing: tools/mkbootimg.py"; fail=1; }
if [ -f scripts/mkbootimg.sh ] && ! grep -q 'tools/mkbootimg.py' scripts/mkbootimg.sh; then
  echo "mkbootimg.sh does not use the vendored mkbootimg.py"
  fail=1
fi
for f in initramfs/init scripts/mkinitramfs.sh scripts/mkbootimg.sh; do
  [ -f "$f" ] && { sh -n "$f" || fail=1; }
done
if [ -f initramfs/init ] && ! grep -q '172.16.42.1' initramfs/init; then
  echo "initramfs/init lacks the USB network address"
  fail=1
fi
if [ -f initramfs/init ] && ! grep -q 'mkdir -p /dev/pts /run /tmp /newroot /etc /var/run' initramfs/init; then
  echo "initramfs/init does not create /etc and /var/run"
  fail=1
fi
if [ -f scripts/mkinitramfs.sh ] && ! grep -q 'initramfs-root/var/run' scripts/mkinitramfs.sh; then
  echo "mkinitramfs.sh does not create /etc and /var/run"
  fail=1
fi
if [ -f scripts/mkinitramfs.sh ] && ! grep -q 'alpine-minirootfs' scripts/mkinitramfs.sh; then
  echo "mkinitramfs.sh does not use the aarch64 Alpine minirootfs"
  fail=1
fi
if [ -f scripts/mkinitramfs.sh ] && ! grep -q 'cpio -o -H newc -R 0:0' scripts/mkinitramfs.sh; then
  echo "mkinitramfs.sh does not normalize cpio ownership"
  fail=1
fi
if [ -f scripts/mkbootimg.sh ] && ! grep -q -- '--header_version 2' scripts/mkbootimg.sh; then
  echo "mkbootimg.sh lacks the Android boot header v2"
  fail=1
fi

# Task 6: mainline boot flashing
for f in scripts/flash-boot.sh docs/bringup-log.md; do
  [ -f "$f" ] || { echo "missing: $f"; fail=1; }
done
if [ -f scripts/flash-boot.sh ]; then
  sh -n scripts/flash-boot.sh || fail=1
  grep -q 'erase dtbo' scripts/flash-boot.sh || { echo "flash-boot.sh does not erase dtbo"; fail=1; }
  grep -q 'vangogh' scripts/flash-boot.sh || { echo "flash-boot.sh lacks the product check"; fail=1; }
fi

exit "$fail"
