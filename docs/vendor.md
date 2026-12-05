# Vendor tree notes (`vendor_redmi_begonia`)

Source: [WuXing90/vendor_redmi_begonia](https://github.com/WuXing90/vendor_redmi_begonia)
(`avium-16.2`, fork `pacman-Sy/vendor_redmi_begonia`, branch `begonia-4.19`).

## Structure

- `Android.bp` - `dex_import` targets for the prebuilt framework jars
- `BoardConfigVendor.mk` - empty
- `begonia-vendor.mk` - `PRODUCT_COPY_FILES` installing blobs into
  `/vendor`, `/system`, `/system_ext`, `/product`
- `proprietary/` - the blobs (912 MB checkout)

No `Android.mk` module builds kernel code; there are no `.ko` files and no
`/vendor/lib/modules` directory. The kernel is monolithic.

## Kernel coupling (4.19)

### Init scripts loading modules

| File | Module | 4.19 status |
|---|---|---|
| `proprietary/vendor/etc/init/init.wmt_drv.rc` | `wmt_drv.ko` | built-in (`CONFIG_MTK_COMBO=y`) |
| `.../init.bt_drv.rc` | `bt_drv.ko` | built-in (`CONFIG_MTK_COMBO_BT=y`) |
| `.../init.fmradio_drv.rc` | `fmradio_drv.ko` | built-in (`CONFIG_MTK_FMRADIO=y`) |
| `.../init.gps_drv.rc` | `gps_drv.ko` | built-in (`CONFIG_MTK_COMBO_GPS=y`) |
| `.../init.wlan_drv.rc` | `wmt_chrdev_wifi.ko`, `wlan_drv_${ro.vendor.wlan.gen}.ko` | built-in (`CONFIG_MTK_COMBO_WIFI=y`) |
| `.../init.udc_lib.rc` | `udc_lib.ko` | built-in (`udc.o`, ECCCI) |
| `.../init.cccimdinit.rc` | `ccci.ko`, `ccci_plat.ko` | commented out already |

`ro.vendor.wlan.gen` is not set anywhere in the tree; the `insmod` expands
to `wlan_drv_.ko` and fails. Same for the others - they already fail on the
stock Lunaris kernel, so they are left as-is (harmless) unless a full module
build is adopted.

### Firmware consumed by 4.19 drivers

All under `proprietary/vendor/firmware/`:

- gen4m / WMT: `WIFI_RAM_CODE_soc1_0_2a_1.bin`, `WMT_SOC.cfg`,
  `soc1_0_ram_wifi_2a_1_hdr.bin`, `soc1_0_ram_bt_1a_1_hdr.bin`,
  `soc1_0_ram_bt_2a_1_hdr.bin`, `soc1_0_ram_mcu_2a_1_hdr.bin`,
  `soc1_0_patch_mcu_2a_1_hdr.bin`, `wifi.cfg`, `txpowerctrl.cfg`
- BT: `BT_FW.cfg`
- FM: `fm_cust.cfg`, `mt6631_fm_v1_patch.bin`, `mt6631_fm_v1_coeff.bin`
- Audio amp: `tfa98xx.cnt`, `mono.cnt`
- Touch factory data: `NT36xxx_MP_Setting_Criteria_5920.csv`,
  `NT36xxx_MP_Setting_Criteria_5921.csv`, `gt9886_*`, `gt1151_*`,
  `FT8719_G7_TestINI.ini`

### Panel XMLs

`*_lcm_drv_mi.xml` in `/vendor/etc` are read by
`displayfeature.default.so`, which looks up `<panel name>_mi.xml` where the
panel name comes from `/sys/.../fb0/.../panel_info`
(`panel_name=<LCM driver name>`). The kernel LCM driver name must therefore
match the XML base name (`tianma_fhd_nt36672a_dsi_vdo_lcm_drv`, ...).

### Sysfs/proc writes that have no 4.19 provider

These init writes will fail (they are not fatal):

- `/sys/kernel/debug/fpsgo/fstb/fpsgo_status` (nwk_opt service)
- `/proc/sys/net/optr` (netdagent)
- `/sys/class/power_supply/bms/soh` (batteryd)
- `/sys/devices/virtual/graphics/fb0/hist_event` (displayfeature)
- `/proc/bootprof` (microtrust)
- `/sys/class/dual_role_usb/*` (usb service) - verify the mt6360 Type-C
  driver exposes the same class

### DC dimming / display param

`/sys/devices/platform/mtkfb/disp_param` exists in the 4.19 tree
(`dev_attr_disp_param` in `drivers/misc/mediatek/video/mt6785/videox/mtkfb.c`),
routed to `lcm_drv->set_disp_param` via `panel_set_disp_param.c`
(`CONFIG_ADB_WRITE_PARAM_FEATURE=y`).
