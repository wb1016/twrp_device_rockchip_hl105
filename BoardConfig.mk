# HL105 (homelearn) — Rockchip RK3288W education tablet.
# 9.4" 1280x800 MIPI-DSI panel, 2 GiB LPDDR2, 32 GiB eMMC.
#
# TWRP 3.0.2-0, built from the minimal-manifest-twrp Omni 6.0 tree
# (platform_manifest_twrp_omni, branch twrp-6.0).

DEVICE_PATH := device/rockchip/hl105
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery.fstab

# ---- architecture ----------------------------------------------------------
TARGET_ARCH := arm
TARGET_ARCH_VARIANT := armv7-a-neon
TARGET_CPU_ABI := armeabi-v7a
TARGET_CPU_ABI2 := armeabi
TARGET_CPU_VARIANT := generic
TARGET_CPU_VARIANT_RUNTIME := generic
ALLOW_MISSING_DEPENDENCIES := true

TARGET_BOOTLOADER_BOARD_NAME := rk30sdk
TARGET_BOARD_PLATFORM := rk3288
TARGET_NO_BOOTLOADER := true

# ---- panel -----------------------------------------------------------------
# Native portrait 800x1280; Android rotates it 180 degrees.
DEVICE_SCREEN_WIDTH := 800
DEVICE_SCREEN_HEIGHT := 1280
TARGET_SCREEN_DENSITY := 240

# ---- kernel / boot image ---------------------------------------------------
# The stock HL105 vendor 3.10 recovery kernel (zImage) is used verbatim.
# The RK3288 loader also needs the vendor RSCE `second` stage (kernel DTB +
# boot logos) and the Rockchip SHA-1 boot-image id, which the standard AOSP
# mkbootimg does not produce. tools/rk-mkbootimg.sh wraps mkbootimg, appends
# the RSCE stage and rewrites header.id, so out/target/product/hl105/recovery.img
# is directly flashable.
BOARD_BOOTIMG_HEADER_VERSION := 0
BOARD_KERNEL_BASE := 0x60000000
BOARD_KERNEL_OFFSET := 0x00408000
BOARD_RAMDISK_OFFSET := 0x02000000
BOARD_KERNEL_TAGS_OFFSET := 0x00088000
BOARD_SECOND_OFFSET := 0x00f00000
BOARD_KERNEL_PAGESIZE := 16384
BOARD_KERNEL_IMAGE_NAME := zImage
BOARD_KERNEL_CMDLINE := console=ttyFIQ0 androidboot.baseband=N/A androidboot.selinux=permissive androidboot.hardware=rk30board androidboot.console=ttyFIQ0 init=/init
TARGET_NO_KERNEL := false
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/kernel
TARGET_PREBUILT_RECOVERY_KERNEL := $(DEVICE_PATH)/kernel

BOARD_MKBOOTIMG_ARGS += --kernel_offset $(BOARD_KERNEL_OFFSET)
BOARD_MKBOOTIMG_ARGS += --ramdisk_offset $(BOARD_RAMDISK_OFFSET)
BOARD_MKBOOTIMG_ARGS += --tags_offset $(BOARD_KERNEL_TAGS_OFFSET)
BOARD_MKBOOTIMG_ARGS += --second_offset $(BOARD_SECOND_OFFSET)
BOARD_MKBOOTIMG_ARGS += --second $(DEVICE_PATH)/prebuilt/rk-rsce.img

# Recursive (=) on purpose: HOST_OUT_EXECUTABLES is defined after BoardConfig.mk
# is parsed. The wrapper receives the real mkbootimg path as its first argument.
BOARD_CUSTOM_MKBOOTIMG = $(DEVICE_PATH)/tools/rk-mkbootimg.sh $(HOST_OUT_EXECUTABLES)/mkbootimg

BOARD_BOOTIMAGE_PARTITION_SIZE := 33554432
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 33554432
BOARD_FLASH_BLOCK_SIZE := 131072
BOARD_SYSTEMIMAGE_PARTITION_TYPE := ext4
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_HAS_LARGE_FILESYSTEM := true
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true

# ---- recovery root files ---------------------------------------------------
# The vendor 3.10 kernel ships eMMC, DRM and panel helpers as loadable modules.
# The stock recovery init loads rk30xxnand_ko.ko (bootmode unknown) and
# drmboot.ko + lcd_sleep.ko (bootmode emmc). TWRP's init imports
# init.recovery.${ro.hardware}.rc instead, so load all three there.
# Without rk30xxnand_ko.ko, /dev/block/mmcblk0 never appears.
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/prebuilt/rk30xxnand_ko.ko:recovery/root/rk30xxnand_ko.ko \
    $(DEVICE_PATH)/prebuilt/drmboot.ko:recovery/root/drmboot.ko \
    $(DEVICE_PATH)/prebuilt/lcd_sleep.ko:recovery/root/lcd_sleep.ko

# ---- TWRP graphics ---------------------------------------------------------
# The Rockchip RK_FB vendor framebuffer works with RGB_565.
TW_THEME := portrait_hdpi
TARGET_RECOVERY_FORCE_PIXEL_FORMAT := "RGB_565"
TW_NO_SCREEN_BLANK := true
TW_SCREEN_BLANK_ON_BOOT := false
TW_EXTRA_LANGUAGES := false
TW_EXCLUDE_ENCRYPTED_BACKUPS := true
TW_USE_TOOLBOX := true
TW_MOUSE_TIMEOUT := 0
TW_INPUT_BLACKLIST := "hbtp_vm"

# Do NOT set TARGET_RECOVERY_INITRC or TW_EXCLUDE_DEFAULT_USB_INIT: TWRP
# 3.0.2's init.rc + init.recovery.usb.rc use the legacy
# /sys/class/android_usb/android0 gadget provided by the vendor 3.10 kernel.
