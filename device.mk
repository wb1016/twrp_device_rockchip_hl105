LOCAL_PATH := device/rockchip/hl105

# HL105-specific props for the recovery ramdisk. `ro.adb.secure=1` is
# rewritten to 0 automatically by build/core/Makefile for recovery images;
# an -eng lunch sets ro.secure=0 and ro.debuggable=1.
# Do NOT set persist.sys.usb.config here: build/tools/post_process_props.py
# appends ",adb" when ro.debuggable=1, so setting it to `adb` produces the
# invalid `adb,adb`. Letting the build add `adb` alone is correct.
PRODUCT_DEFAULT_PROPERTY_OVERRIDES += \
    ro.adb.secure=0 \
    ro.sf.hwrotation=180 \
    ro.sf.fakerotation=true \
    sys.rkadb.root=1 \
    service.adb.root=1
