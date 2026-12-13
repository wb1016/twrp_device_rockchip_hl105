# HL105 TWRP product definition (Omni 6.0 / TWRP 3.0.2-0).

$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base.mk)
$(call inherit-product, vendor/omni/config/common.mk)
$(call inherit-product, device/rockchip/hl105/device.mk)

PRODUCT_DEVICE := hl105
PRODUCT_NAME := omni_hl105
PRODUCT_BRAND := homelearn
PRODUCT_MODEL := HL105
PRODUCT_MANUFACTURER := HL105
