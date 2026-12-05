# begonia (Redmi Note 8 Pro / MT6785) on LineageOS 24.0

This branch forward-ports the Xiaomi Redmi Note 8 Pro (`begonia`) onto the
mt6785 **4.19** kernel tree (`lineage-24.0`). Upstream `LineageOS/android_kernel_xiaomi_mt6785`
only ever shipped begonia on 4.14 (`lineage-17.1`); no 4.19 branch in that
repo contains any begonia reference, so everything here is new.

## What this branch adds

| Path | Purpose |
|---|---|
| `arch/arm64/configs/begonia_defconfig` | Board config. Derived from the proven `rosemary_defconfig` and adjusted for begonia: `ARCH_MTK_PROJECT=begonia`, 1080x2340 LCM, NT36xxx SPI touch, simtray, dual-charger + SMB1351. |
| `arch/arm64/boot/dts/mediatek/begonia.dts` | `/plugin/` overlay on top of `mt6785.dts`. Carries the begonia charger/accdet/USB-C switch/consys/irtx/mtkfb pinctrl wiring, fingerprint on SPI0, NXP P61 on SPI1, SMB1351 on I2C8, simtray status GPIOs. |
| `arch/arm64/boot/dts/mediatek/begonia/cust.dtsi` | MTK DrvGen pinmux table lifted from the begonia 4.14 tree. |
| `drivers/misc/mediatek/lcm/begonia_fhd_nt36672a_dsi_vdo/` | NT36672A FHD DSI panel driver written against the **4.19** LCM API, carrying begonia's 4.14 init sequence. Registered three times in `mt65xx_lcm_list.c` so the LK `lcm_type` index (0/1/2) resolves for all three panel suppliers (tianma / csot / ebbg). |
| `drivers/power/supply/mediatek/charger/smb1351-charger.c` | Secondary charger (SMB1351) for the begonia dual-charge path, adapted from the 4.14 source to the 4.19 `power_supply` / `mtk_charger` API. |
| `scripts/build-begonia.sh` | Local build entry point. |
| `.github/workflows/build-begonia.yml` | CI build on `ubuntu-22.04` with `clang-14` + `aarch64-linux-gnu-`. |

## Build

```sh
./scripts/build-begonia.sh          # produces out/arch/arm64/boot/Image.gz-dtb + dtbs
```

Manual equivalent:

```sh
make O=out ARCH=arm64 \
  CC=clang-14 LD=ld.lld-14 AR=llvm-ar-14 NM=llvm-nm-14 \
  OBJCOPY=llvm-objcopy-14 OBJDUMP=llvm-objdump-14 STRIP=llvm-strip-14 \
  CLANG_TRIPLE=aarch64-linux-gnu- \
  CROSS_COMPILE=aarch64-linux-gnu- CROSS_COMPILE_ARM32=arm-linux-gnueabi- \
  begonia_defconfig

make O=out ARCH=arm64 ... Image.gz-dtb dtbs
```

## Artifacts

- `out/arch/arm64/boot/Image.gz-dtb` — kernel + appended `mt6785.dtb`
- `out/arch/arm64/boot/dts/mediatek/begonia.dtbo` — begonia board overlay
- `out/arch/arm64/boot/dts/mediatek/mt6785.dtb` — base DTB

## Device-side requirements

The kernel on its own does not boot a device. You also need a matching
vendor image and boot image payload:

- **Vendor image must be A11+/4.19-compatible.** The stock `lineage-17.1`
  vendor blob is 4.14-based and its HALs talk to a 4.14 kernel; loading this
  kernel against a 4.14 vendor will boot-loop. Either build a vendor image
  from a 4.19-based device tree, or use a plain AOSP-style ramdisk first.
- **Boot image layout** (`begonia`):
  - `kernel` = `Image.gz-dtb`
  - `dtbo` = `begonia.dtbo` + `mt6785.dtb` appended (or rely on LK-side
    DTBO partition if the bootloader is the stock one)
  - `cmdline` must set the panel: `lcm_type=0` for tianma, `1` for csot,
    `2` for ebbg. All three currently resolve to the same NT36672A driver.
- **AVB** must be disabled (`avb=0`, `verity=0`) if you're not signing.

## Known gaps

- **Camera** — the 4.19 mt6785 imgsensor directory only carries
  `gc02m1 / imx355 / imx519 / ov13b10 / ov64b40 / s5khm2`. Begonia's sensor
  set (`s5kgw1`, `gc5035`, `ov02a10`, `s5k3t1`, `gc2375`) is not present.
  Camera will fail to probe until those sensors are ported.
- **`ebbg` variant** — begonia's ebbg SKU uses an FT8719 panel, which is a
  different controller family. The current three-way alias sends NT36672A
  commands at it, so an ebbg unit will boot but won't light the panel.
  Port `ebbg_fhd_ft8719_dsi_vdo` against the 4.19 LCM API to cover it.
- **Touch on `ebbg`** — the NT36xxx SPI driver covers the NT36672A/TD4320
  touch on tianma/csot units. FT8719 units need the FocalTech driver enabled.
- **`camera_af_hw_node`** is commented out in the 4.19 `mt6785.dts`; the
  begonia DTS intentionally does not reference it and the camera dtsi is
  not included.

## Source references

- 4.14 begonia drivers/board files:
  `LineageOS/android_kernel_xiaomi_mt6785` @ `lineage-17.1`
- begonia 4.14 R-OSS reference:
  `MiCode/Xiaomi_Kernel_OpenSource` @ `begonia-r-oss`
- 4.19 base tree:
  `LineageOS/android_kernel_xiaomi_mt6785` @ `lineage-24.0`
