# Bring-up log

Kernel base: Linux `v7.3-rc7`
Boot image: `out/boot.img` (kernel + initramfs + `sm7250-xiaomi-vangogh.dtb`)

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
