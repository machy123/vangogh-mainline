# vangogh-mainline

Mainline Linux on the Xiaomi Mi 10 Lite Zoom / Mi 10 Youth Edition / 小米 10 青春版
(codename `vangogh`, Qualcomm SM7250 / Snapdragon 765G).

**Status: bring-up, not a daily driver.** No camera, fingerprint, or calls. See
`docs/design.md` for scope and `docs/acceptance.md` (created at M6) for current status.

## Layout

- `patches/` — vendored mainline patch stack and vangogh board patches
- `configs/` — kernel config fragments
- `initramfs/` — USB-network debug initramfs
- `scripts/` — build, packaging, firmware extraction, flash, rollback
- `tests/` — smoke tests for the repo scripts
- `docs/` — design, device baseline, bring-up log, firmware notes

## Build

The kernel is built in GitHub Actions (`.github/workflows/build.yml`) because the
local Windows machine is too slow for a full kernel build. Push to a public repo
and download the `vangogh-out` artifact.

First cloud build:

```sh
# create an empty public repository named vangogh-mainline on GitHub, then
git remote add origin https://github.com/<your-account>/vangogh-mainline.git
git push -u origin main
```

The `build` workflow uploads `Image.gz`, `sm7250-xiaomi-vangogh.dtb`,
`initramfs.cpio.gz` and `boot.img` as the `vangogh-out` artifact.

Local build (Linux/WSL2, optional):

```sh
./scripts/build-kernel.sh
```

## Flash (unlocked bootloader required)

```sh
# mainline boot (erases the stock dtbo; stock images are in stock/)
./scripts/flash-boot.sh

# rollback to stock MIUI
./scripts/restore-stock.sh
```

Only `boot`, `dtbo`, `vbmeta`, and `userdata` are ever flashed. `xbl`, `abl`,
`modemst*`, `persist`, and `super` are never touched.

## License

Kernel patches: GPL-2.0-only, matching the Linux kernel. Scripts and tools:
GPL-2.0-only. `tools/mkbootimg.py` is vendored from AOSP and remains
Apache-2.0 (its header is preserved).
