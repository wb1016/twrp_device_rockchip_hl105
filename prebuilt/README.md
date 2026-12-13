# Prebuilt HL105 binaries

These files are taken from the stock HL105 Android 6.0.1 recovery image
(`recovery` partition). They are vendor binaries; the corresponding kernel
source is not public. Keep them in sync with the kernel: the modules are
built for the exact stock 3.10 kernel in `../kernel`.

| File | Size (bytes) | SHA-256 |
|---|---:|---|
| `../kernel` (zImage) | 7331896 | `68af5f8638249dd69d859366c06148c8ce7eab0798aaa58f9b3254f3536f5ea0` |
| `drmboot.ko` | 12233 | `44830d10b5d5e6a1ea25552568d62e98edbe00257fdb64d1839e13971f1a9421` |
| `lcd_sleep.ko` | 120280 | `dc02a8a59724b4049b48fae8a2db3173fdf894cc95e7d1cd8bbf24f469864bae` |
| `rk30xxnand_ko.ko` | 148936 | `38fb8cbff3c88b83736be5c38e0accbeee4acb797c2ea607bef1a7ac8d7b9492` |
| `rk-rsce.img` | 326144 | `b571ae95907172301ab01ba815be9a75db30c2bed6766d7cebc8a789f92d6e22` |

`rk-rsce.img` is the 326,144-byte RSCE `second` stage from the stock
recovery image. It contains the vendor `rk-kernel.dtb` and the boot logos.
The RK3288 loader reads the device tree from this stage, not from the
`resource` partition, so omitting it produces an image that cannot boot.

The stock `kernel` is a Linux 3.10 zImage for the RK3288W (4x Cortex-A17,
armv7). It is loaded at `0x02000000` by the loader; the address fields in
the Android header are ignored by `bootrk`.
