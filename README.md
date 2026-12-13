# TWRP device tree — homelearn HL105 (Rockchip RK3288W)

TWRP 3.0.2-0 recovery for the **HL105**, a 9.4″ Android 6.0.1 education
tablet from homelearn. The build uses the stock vendor 3.10 recovery kernel
and produces an image that the stock Rockchip loader accepts directly.

## Device

| | |
|---|---|
| Model | HL105 (homelearn) |
| SoC | Rockchip RK3288W, 4× Cortex-A17, armv7 |
| RAM | 2 GiB LPDDR2 |
| Storage | 32 GiB eMMC (Samsung BJTD4R) |
| Display | 1280×800 MIPI-DSI, native portrait 800×1280 |
| Touch | Goodix GT9xx, Wacom EMR pen digitizer |
| PMIC | Ricoh RN5T619, Syr827/828 bucks |
| Wi-Fi / BT | AP6335 (BCM4339) |
| Stock OS | Android 6.0.1, kernel 3.10 |
| Recovery partition | 32 MiB, Rockchip `parameter` layout (no GPT) |

## Status

- TWRP GUI, MTP and **root adb** (`adb shell` → `uid=0(root)`).
- eMMC, internal storage, `by-name` partition mapping, reboot and poweroff.
- Backup/restore entries for `boot`, `recovery`, `resource`, `uboot`,
  `kernel`, `kpanic`, `backup`, `system` and `data`.
- The generated `recovery.img` carries the Rockchip boot-image SHA-1 and the
  vendor RSCE second stage, so it boots from the stock loader.
- Boot-tested on a real HL105 from the `boot` partition: 800×1280 TWRP GUI,
  touch, MTP/adb, eMMC and all 13 `by-name` partitions.
- Not supported: encrypted `/data` backups, microSD reliability (the slot is
  mechanically flaky on this unit).

## Build

The device tree targets the Team Win Recovery Project minimal Omni 6.0
manifest. Install `repo` first if needed:

```bash
mkdir -p ~/bin
curl https://storage.googleapis.com/git-repo-downloads/repo > ~/bin/repo
chmod a+x ~/bin/repo
export PATH=~/bin:$PATH
```

Then build:

```bash
mkdir twrp && cd twrp
repo init --depth=1 -u https://github.com/minimal-manifest-twrp/platform_manifest_twrp_omni.git -b twrp-6.0
repo sync -j$(nproc)
git clone git@github.com:wb1016/twrp_device_rockchip_hl105.git device/rockchip/hl105
. build/envsetup.sh; lunch omni_hl105-eng; mka recoveryimage
```

The output is:

```
out/target/product/hl105/recovery.img
```

### What the build does

The stock RK3288 `bootrk` loader does not accept the standard Android boot
image id, and it loads the device tree from an RSCE `second` stage rather than
from the `resource` partition. `BoardConfig.mk` therefore:

- appends `prebuilt/rk-rsce.img` as the `second` stage;
- sets the stock kernel/ramdisk/tags/second addresses;
- uses `tools/rk-mkbootimg.sh` as `BOARD_CUSTOM_MKBOOTIMG`.

The wrapper runs the real `mkbootimg`, page-aligns the declared ramdisk size
(the loader's SHA engine hashes whole 32-bit words) and writes the Rockchip
SHA-1 into `header.id`. The resulting image is directly flashable — no manual
repacking step is required.

### Requirements

TWRP 6.0 is an old tree. A Linux x86_64 host with OpenJDK 8, ~40 GB free
disk and 8 GB RAM is recommended. On newer distributions the prebuilt host
tools may need the legacy `libncurses5`/`libtinfo5` libraries. The build is
also sensitive to the host Python version; use the same environment that
builds other `twrp-6.0` trees.

## Flash

> Keep a dump of the current `recovery` and `boot` partitions before flashing.
> This image replaces **recovery** only.

### From TWRP (safest)

```bash
adb push out/target/product/hl105/recovery.img /tmp/recovery.img
adb shell 'dd if=/tmp/recovery.img of=/dev/block/platform/ff0f0000.rksdmmc/by-name/recovery bs=4096; sync'
adb reboot recovery
```

### From the Rockchip loader

With the tablet in loader (rockusb) mode:

```bash
rkdeveloptool wl 163840 out/target/product/hl105/recovery.img
```

`163840` (0x28000) is the recovery LBA on units with the current +0x2000
parameter map. Units with the older unshifted map use `155648` (0x26000).
Verify the map before writing; using the wrong LBA overwrites `boot` or
`backup`.

### Booting from the `boot` partition

The same image also starts from `boot` (tested on hardware), which is useful
when the `recovery` partition is occupied by another system. Flash it to the
`boot` by-name path instead:

```bash
adb push out/target/product/hl105/recovery.img /tmp/twrp.img
adb shell 'dd if=/tmp/twrp.img of=/dev/block/platform/ff0f0000.rksdmmc/by-name/boot bs=4096; sync'
```

This replaces the normal power-on image, so keep a dump of the original
`boot` partition for rollback.

## Partition map

The live map on this unit, as exposed by the vendor kernel's `by-name`
symlinks:

| pN | LBA | Size | Name | Notes |
|---|---|---|---|---|
| p1 | `0x4000` | 4 MiB | `uboot` | stale parameter copy |
| p2 | `0x6000` | 4 MiB | `misc` | BCB |
| p3 | `0x8000` | 16 MiB | `resource` | RSCE logos + kernel DTB copy |
| p4 | `0x10000` | 16 MiB | `kernel` | vendor kernel partition |
| p5 | `0x18000` | 32 MiB | `boot` | Android boot image |
| p6 | `0x28000` | 32 MiB | `recovery` | this image |
| p7 | `0x38000` | 52 MiB | `backup` | stock loader archive |
| p8 | `0x52000` | 128 MiB | `cache` | ext4 |
| p9 | `0x92000` | 4 MiB | `kpanic` | persistent kernel log target |
| p10 | `0x94000` | 1.5 GiB | `system` | ext4 |
| p11 | `0x394000` | 16 MiB | `metadata` | |
| p12 | `0x59c000` | 64 MiB | `radical_update` | |
| p13 | `0x5bc000` | 26.25 GiB | `userdata` | ext4 |

The active Rockchip `parameter` block is at LBA `0x2000` (4 MiB) and is not
exposed as a named partition. Never use hard-coded `mmcblk0pN` numbers in
scripts; always use the `by-name` path.

## Files

| Path | Purpose |
|---|---|
| `BoardConfig.mk` | board, kernel, TWRP and boot-image settings |
| `device.mk` | recovery properties (root adb, 180° rotation) |
| `omni_hl105.mk` | product definition (`omni_hl105-eng`) |
| `recovery.fstab` | `by-name` mount/backup map |
| `recovery/root/init.recovery.rk30board.rc` | loads vendor eMMC/DRM/panel modules, starts adbd |
| `kernel` | stock vendor 3.10 recovery zImage |
| `prebuilt/*.ko` | stock eMMC/DRM/panel kernel modules |
| `prebuilt/rk-rsce.img` | stock RSCE `second` stage (vendor DTB + logos) |
| `tools/rk-mkbootimg.sh` | Rockchip id/RSCE wrapper around `mkbootimg` |

See `prebuilt/README.md` for SHA-256 hashes of the vendor binaries.

## Credits

- [Team Win Recovery Project](https://twrp.me/) and OmniROM for TWRP 3.0.2-0.
- [minimal-manifest-twrp](https://github.com/minimal-manifest-twrp) for the
  `twrp-6.0` build manifest.
- The stock HL105 recovery image supplied the vendor kernel, modules and RSCE
  second stage. Those binaries remain the property of their original owners.

Flash at your own risk. This device tree is an unofficial community port and
is not affiliated with homelearn or Rockchip.
