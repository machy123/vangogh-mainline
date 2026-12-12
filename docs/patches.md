# Patch provenance

Kernel base: Linux `v7.3-rc7` (torvalds/linux).

Upstream stack vendored from **lazybrar/avicii-mainline**:

- Repository: <https://github.com/lazybrar/avicii-mainline>
- License: GPL-2.0-only (see the repository `LICENSE`)
- `patches/upstream/COMMITS.txt` records the original commit list
- Downloaded by `scripts/fetch-patches.sh`; checksums in `patches/upstream/SHA256SUMS`

## Applied in `patches/series`

| Patch | Purpose |
|---|---|
| 01-bindings.patch | DT bindings |
| 02-clk.patch | SM7250 clock controllers |
| 03-pinctrl.patch | SM7250 TLMM |
| 04-interconnect.patch | RPMh interconnect |
| 05-soc-pm.patch | SoC power management |
| 06-ufs.patch | UFS |
| 07-display.patch | DPU/DSI display |
| 08-iommu.patch | apps SMMU |
| 09-power.patch | power domains |
| 11-remoteproc.patch | ADSP/modem remoteproc |
| 13-media.patch | media/venus (may be dropped if it breaks the build) |
| 14-dts.patch | SM7250 SoC dtsi, PM7250B charger node and DTS Makefile (the avicii board DTS in this patch is unused) |

## Not applied (board-specific, kept as references)

- `10-touch.patch` — OnePlus Nord Goodix GT9886. vangogh uses FocalTech.
- `12-audio.patch` — OnePlus Nord TFA9874. vangogh uses WCD938x + CS35L41.

`14-dts.patch` also adds `sm7250-oneplus-avicii.dts`; it is not built by this
project (we build only `qcom/sm7250-xiaomi-vangogh.dtb`), but it carries the
`sm7250.dtsi` SoC description we depend on.

`13-media.patch` was kept because venus does not affect boot; if it fails to
apply or compile, drop it from `patches/series` and record the reason here.

## Vangogh patches (this project)

| Patch | Purpose |
|---|---|
| `0100-arm64-dts-qcom-add-xiaomi-vangogh.patch` | Minimal M1 board DTS: regulators, UFS, USB gadget, ramoops/CMA |
| `0200-drm-panel-add-xiaomi-j9-38-0a-0a.patch` | Panel driver, Kconfig/Makefile and the DTS nodes that enable display; powers the panel's LAB/IBB (ELVDD/ELVSS) rails |
| `0201-arm64-dts-vangogh-touch.patch` | FocalTech FT8719 touch on i2c1 |
| `0202-arm64-dts-qcom-pm8150l-add-labibb.patch` | PM8150L AMOLED LAB/IBB regulators (ab@de00, ibb@dc00) via the mainline `qcom,pmi8998-lab-ibb` driver; the panel is black without them |

`0200` and `0201` carry the DTS changes instead of editing `0100`: once a patch
is in the series, editing it would invalidate every later patch context.
Reserved-memory carveouts come from `sm7250.dtsi`; the board DTS only adds
`ramoops` and the CMA pool through `&reserved_memory`, so no label is defined
twice.
