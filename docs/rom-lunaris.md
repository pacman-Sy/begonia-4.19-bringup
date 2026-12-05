# Lunaris-AOSP begonia ROM analysis

ROM: `Lunaris-AOSP-begonia-UNOFFICIAL-3.12-VANILLA-2026091306.zip`
Source: https://sourceforge.net/projects/begoniadump/files/LunarisAosp/
Size: 1 878 811 347 bytes
SHA-256: `3391c9035f33d905cc3bf55fac2b4f687884e0d721b69c3cedbc5a2cf889d5d9`

## Zip contents

```
META-INF/com/android/metadata
META-INF/com/android/metadata.pb
system.new.dat.br
system.patch.dat
vendor.new.dat.br
vendor.patch.dat
META-INF/com/google/android/update-binary
META-INF/com/google/android/updater-script
boot.img
dtbo.img
install/bin/backuptool.functions
install/bin/backuptool.sh
recovery.img
system.transfer.list
vbmeta.img
vendor.transfer.list
META-INF/com/android/otacert
```

## Metadata

```
post-build=Redmi/begonia/begonia:11/RP1A.200720.011/V12.5.8.0.RGGMIXM:user/release-keys
post-build-incremental=26090952
post-sdk-level=36
post-security-patch-level=2026-09-01
post-timestamp=1789280314
pre-device=begonia
ota-type=BLOCK
```

The ROM is an Android 16 (SDK 36) userspace on the MIUI Android 11 vendor base.

## Boot image

`boot.img` is Android boot image header v2, 2048-byte pages,
`kernel_size=18320369`, `ramdisk_size=1689221`.
The kernel payload decompresses to an arm64 `Image` (44 603 464 bytes):

```
Linux version 4.14.356-openela-rc1-Suzakukernel-V2 (build-user@build-host)
(Android (14054515, +pgo, +bolt, +lto, +mlgo, based on r563880c)
Clang version 21.0.0) #1 SMP PREEMPT Sat Sep 12 12:50:41 UTC 2026
```

So the ROM ships a **4.14** kernel. The 4.19 bring-up replaces it.

## Vendor image extraction

The ROM ships a complete vendor image as a block OTA blob. Steps used:

```sh
unzip Lunaris...zip vendor.new.dat.br vendor.transfer.list -d lunaris/
brotli -d -k lunaris/vendor.new.dat.br
python3 sdat2img.py lunaris/vendor.transfer.list lunaris/vendor.new.dat lunaris/vendor.img
mkdir lunaris/vendor_fs
debugfs -R "rdump / $PWD/lunaris/vendor_fs" lunaris/vendor.img
```

`vendor.transfer.list` is v4 (Android Oreo+). `vendor.img` is a 1 610 612 736
byte ext4 image (label `vendor`, UUID `7f83d358-4f3f-5f02-921f-d31dee30bb89`),
995 MB used. Loop mounting is not available in the dev container, so `debugfs`
`rdump` is used to extract.

## Vendor image contents

- `ro.vendor.build.fingerprint=Redmi/begonia/begonia:11/RP1A.200720.011/V12.5.8.0.RGGMIXM:user/release-keys`
- `ro.vendor.build.version.release=16`, `ro.vendor.build.version.sdk=36`
  (the vendor partition itself is repacked by the ROM build)
- `ro.vendor.mediatek.version.release=alps-mp-r0.mp1.tc8sp-V1_xiaomi.mgr.r0mp1.k6889v1.64_P100`
- Empty `vendor_dlkm/` and `odm_dlkm/` placeholders (only `build.prop`)
- **No kernel modules** (`*.ko`) anywhere
- 23 files in `/vendor/firmware`: connectivity (`WIFI_RAM_CODE_soc1_0_2a_1.bin`,
  `WMT_SOC.cfg`, `BT_FW.cfg`, `soc1_0_*_hdr.bin`, `mt6631_fm_*`), touch
  (`NT36xxx_MP_Setting_Criteria_5920/5921.csv`, `gt9886_*`, `gt1151_*`,
  `FT8719_G7_TestINI.ini`) and audio (`tfa98xx.cnt`, `mono.cnt`)
- Init scripts still `insmod` `wmt_drv.ko`, `bt_drv.ko`, `gps_drv.ko`,
  `wlan_drv_${ro.vendor.wlan.gen}.ko`, `wmt_chrdev_wifi.ko`, `udc_lib.ko`,
  `fmradio_drv.ko` from `/vendor/lib/modules/`, which does not exist - the
  drivers are built into the kernel and the loads already fail on the stock
  ROM kernel too

## Vendor tree comparison

The `/vendor` content of `vendor_redmi_begonia` matches the ROM's vendor
image byte-for-byte except five files:

- `app/EmCamera/EmCamera.apk`
- `app/SoterService/SoterService.apk`
- `etc/vintf/manifest/android.hardware.biometrics.fingerprint@2.1-service.xml`
- `lib/libaedv.so`
- `lib64/libaedv.so`

These were synced from the ROM image into the vendor tree
(branch `begonia-4.19`).
