# Bring-up log

Kernel base: Linux `v7.3-rc7`
Boot image: `out/boot.img` (kernel + initramfs + `sm7250-xiaomi-vangogh.dtb`)

## Attempt 1 — 2026-12-12 (failed)

- Image: the `ci-latest` boot.img built from `f459462` (before the config fix).
- Flash: `fastboot erase dtbo`, `fastboot flash boot out/boot.img` (19,524 KiB), reboot.
- Result: black screen, no COM port, no USB device, no fastboot/ADB/EDL. Stock
  restored afterwards; MIUI boots.
- Cause: the image was built with arm64 defconfig's tristate defaults, and the
  initramfs loads no modules. The APSS watchdog was unserviced (`QCOM_WDT=m`),
  the SM7250 USB HS PHY was absent (`PHY_QCOM_USB_SNPS_FEMTO_V2` unset, wrong
  `PHY_QCOM_USB_HS` selected instead), and PON/PSTORE were missing. A black
  screen alone was expected (`DRM_MSM=m`), but no USB device at all means the
  PHY never probed; the watchdog explains a silent hang/reset with no console.
- Fix: commit `e23c271` builds the watchdog, USB PHY, PON, SPMI temp/ADC and
  PSTORE into the kernel; `scripts/build-kernel.sh` now fails the build if any
  boot-critical driver resolves to `=m`.

## M1 — USB network + shell

- Date: `<fill>`
- Kernel commit: `<fill>`
- Flash command: `./scripts/flash-boot.sh` (erases `dtbo`, flashes `boot`, reboots)
- Host USB device: `<fill>` (`lsusb` / Device Manager)
- `ping 172.16.42.1`: `<pass/fail>`
  (the Alpine initramfs has no udhcpd; set a static `172.16.42.2/24` on the
  phone's USB network adapter unless a DHCP server is running)
- Console: telnet/ACM/SSH `<fill>`
- `uname -r`: `<fill>`
- `cat /sys/class/udc/*/state`: `<fill>` (expected `configured`)
- `dmesg | grep -i reserved`: `<fill>`
- `dmesg | grep -iE "ufs|dwc3|usb|smem"`: `<fill>`
- `cat /proc/meminfo | head -1`: `<fill>`
- Result: `<pass/fail>`

### Failure notes

If the device does not boot, restore stock and attach the previous-boot pstore
log here:

1. `./scripts/restore-stock.sh`
2. Copy `/sys/fs/pstore/*` from the initramfs if it came up, or read ramoops
   from the next boot.

## M2+ (display, touch, Wi-Fi, audio, modem)

(append entries as milestones are reached)
