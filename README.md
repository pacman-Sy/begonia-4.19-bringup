# begonia 4.19 bring-up

Bring-up of the Xiaomi Redmi Note 8 Pro (`begonia`, MediaTek MT6785) on the
4.19 kernel from the LineageOS 24.0 mt6785 tree.

## Repositories

| Repo | Purpose |
|---|---|
| [android_kernel_xiaomi_mt6785](https://github.com/pacman-Sy/android_kernel_xiaomi_mt6785) (`lineage-24.0-begonia`) | 4.19 kernel + begonia defconfig/DTS/LCM/charger drivers |
| [vendor_redmi_begonia](https://github.com/pacman-Sy/vendor_redmi_begonia) (`begonia-4.19`) | Vendor blob tree, synced with the Lunaris-AOSP vendor image |
| `begonia-4.19-bringup` (this repo) | Build scripts, CI, docs, ROM/vendor analysis |
| `begonia-handoff` (private) | Handoff notes and state for continuing the work |

## Target ROM

Lunaris-AOSP begonia UNOFFICIAL 3.12 VANILLA
(`Lunaris-AOSP-begonia-UNOFFICIAL-3.12-VANILLA-2026091306`):

- Android 16 userspace (`post-sdk-level=36`)
- Vendor: MIUI A11 base `V12.5.8.0.RGGMIXM` (`Redmi/begonia/begonia:11/...`)
- Kernel shipped by the ROM: `4.14.356-openela-rc1-Suzakukernel-V2`

The goal is to replace that 4.14 kernel with the 4.19 bring-up while keeping
the ROM's vendor/userspace.

## Build

Kernel (local):

```sh
./scripts/build-begonia.sh
```

Kernel (CI): `.github/workflows/build-kernel.yml` in the kernel repo, or
reuse the copy here.

## Docs

- `docs/kernel-bringup.md` - what the kernel branch adds, artifacts, gaps
- `docs/rom-lunaris.md` - ROM zip layout, vendor extraction, findings
- `docs/vendor.md` - vendor tree notes

## Scripts

- `scripts/build-begonia.sh` - kernel build
- `scripts/extract-rom.sh` - pull `vendor.img` out of the Lunaris ROM zip
- `scripts/upload-gofile.sh` - upload large artifacts to gofile

## CI artifacts

GitHub Actions artifacts are used for the kernel outputs (tens of MB). The
vendor image is ~1.6 GB and is uploaded to gofile instead (see
`.github/workflows/vendor-image.yml`).
