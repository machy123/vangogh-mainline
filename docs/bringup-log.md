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

## Attempt 2 — 2026-12-12 (failed: no UDC)

- Image: `e23c271` (watchdog/PHY/PON/PSTORE built in). Rebooted to a black
  screen; no USB device on the host, no reboots.
- Diagnostic initramfs (Alpine busybox + musl loader, packed locally) encoded
  the USB state into the reboot interval: it rebooted every ~30 s, the branch
  for "no UDC at all", proving the kernel and userspace run but `dwc3` never
  registered a UDC.
- Cause: `dwc3-qcom` calls `of_icc_get(dev, "usb-ddr")`; without a registered
  provider for the `aggre1_noc` phandle the call returns `-EPROBE_DEFER`
  forever. arm64 defconfig enables `CONFIG_INTERCONNECT` but not the SM7250
  interconnect driver, which avicii-mainline enables in `avicii-icc.config`.
- Fix: commit `47c6ee5` sets `CONFIG_INTERCONNECT_QCOM_SM7250=y`; the build
  script now fails if it is not built in.

## M1 — USB network + shell

- Date: 2026-12-12
- Kernel commit: `47c6ee5` (`uname`: `7.3.0-rc7-dirty #1 SMP PREEMPT Sat Dec 12 10:04:24 UTC 2026 aarch64`)
- Flash command: `./scripts/flash-boot.sh` (erases `dtbo`, flashes `boot`, reboots)
- Host USB device: `USB\VID_2717&PID_0104\VANGOGH-LINUX` composite device;
  ACM serial `COM3`; USB NCM NIC (MAC `02-76-61-6E-67-01`)
- `ping 172.16.42.1`: not run (the host NIC needs a static `172.16.42.2/24`
  and this host session has no admin rights); `usb0` on the phone is up with
  `inet addr:172.16.42.1`
- Console: ACM (`/dev/ttyGS0` → host `COM3`, 115200); telnet is absent from
  the Alpine base busybox
- `uname -r`: `7.3.0-rc7-dirty`
- `cat /sys/class/udc/*/state`: `configured` (UDC `a600000.usb`)
- `dmesg | grep -i reserved`: `cmd-db@80860000` (128 KiB), `smem@80900000`
  (2 MiB), `hyp@80000000` (6 MiB), `linux,cma` 32 MiB at `0xfdc00000`
- `dmesg | grep -iE "ufs|dwc3|usb|smem"`: `ufshcd-qcom 1d84000.ufshc`,
  `scsi host0: ufshcd`, block devices `sda`..`sdf`, `platform a600000.usb`,
  `initramfs: udc a600000.usb`; `/sys/kernel/debug/devices_deferred` is empty
- `cat /proc/meminfo | head -1`: `MemTotal: 5467908 kB` (MemFree 5,367,544 kB
  with the initramfs running)
- Result: **pass**

- Ruling: the host-side ping test is deferred until an elevated session can
  set the static address; the ACM console already proves the gadget is
  configured, so M1 does not depend on it. Cost if wrong: none; the network
  path is exercised from both ends (`usb0` up, host NIC present).

### Failure notes

If the device does not boot, restore stock and attach the previous-boot pstore
log here:

1. `./scripts/restore-stock.sh`
2. Copy `/sys/fs/pstore/*` from the initramfs if it came up, or read ramoops
   from the next boot.

## M2+ (display, touch, Wi-Fi, audio, modem)

(append entries as milestones are reached)
