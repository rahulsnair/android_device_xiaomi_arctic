#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# Redmi A7 Pro / POCO C81 (Pro): arctic, Unisoc T7250 (ums9230 / qogirl6).
# Layout: vendor/odm from stock OS3.0.5.0.WBVINXM blobs; kernel, modules, dtbo, vendor_dlkm and
# system_dlkm built from source; vendor_boot built with Lineage recovery. Built: boot, init_boot, vendor_boot, dtbo, system, system_ext, product, vendor,
# odm, vendor_dlkm, system_dlkm, vbmeta and our chained vbmeta_* images (all in the OTA).

DEVICE_PATH := device/xiaomi/arctic

# Shipping API level: stock ro.product.first_api_level=36 (system); the vendor is frozen at 33
# (ro.board.first_api_level / ro.board.api_level, see BoardConfig.mk).
PRODUCT_SHIPPING_API_LEVEL := 36

# The stock A13 vendor/odm ELFs are 4K-aligned (kernel page size 4K); shipping level 36 would make
# check_elf demand 16K alignment of every prebuilt (D55: the blobs now have check_elf).
PRODUCT_CHECK_PREBUILT_MAX_PAGE_SIZE := false

# HIDL runtime for the A13 vendor (HIDL audio 7.1 etc.). AOSP adds these only when the shipping
# level is <= 34 (PRODUCT_PACKAGES_SHIPPING_API_LEVEL_34); stock system_ext ships them too.
PRODUCT_PACKAGES += \
    android.hidl.allocator@1.0-service \
    android.hidl.memory@1.0-impl \
    hwservicemanager

# Virtual A/B with compression (stock: userspace snapshots, xor, io_uring, batch writes)
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota/vabc_features.mk)
PRODUCT_VIRTUAL_AB_COMPRESSION_METHOD := lz4

# Generic ramdisk (init_boot) = stock init_boot content: first-stage init + snapuserd_ramdisk
# (+ snapuserd symlink, snapuserd.rc) + system/etc/ramdisk/build.prop. First-stage init prefers this
# snapuserd over the vendor_boot copy; needed to boot into a VABC snapshot after an OTA.
# Not generic_ramdisk.mk: it also adds toolbox_ramdisk, whose system/bin/{modprobe,getprop,setprop,
# getevent} links would override the vendor_boot ramdisk's toolbox links (stock doesn't do that).
PRODUCT_PACKAGES += \
    snapuserd_ramdisk \
    ramdisk-build.prop

# Emulated storage, FBE (fstab and encryption options come from the stock vendor ramdisk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/emulated_storage.mk)

# Dynamic partitions
PRODUCT_USE_DYNAMIC_PARTITIONS := true
PRODUCT_BUILD_SUPER_PARTITION := false

# A/B
AB_OTA_POSTINSTALL_CONFIG += \
    RUN_POSTINSTALL_system=true \
    POSTINSTALL_PATH_system=system/bin/otapreopt_script \
    FILESYSTEM_TYPE_system=erofs \
    POSTINSTALL_OPTIONAL_system=true

# (no checkpoint_gc: the stock vendor has none; it would be the only A16 binary in /vendor)
PRODUCT_PACKAGES += \
    otapreopt_script \
    update_engine \
    update_engine_sideload \
    update_verifier

# vendor_boot with Lineage recovery (see BoardConfig.mk). Vendor ramdisk = stock's first-stage
# fstab + first-stage modules (kernel.mk, BOOT_KERNEL_MODULES) + modules.load.recovery; the recovery
# files are merged into the same ramdisk. No debug variants (stock ships vendor_boot-debug, unused).
PRODUCT_BUILD_VENDOR_BOOT_IMAGE := true
PRODUCT_BUILD_DEBUG_BOOT_IMAGE := false
PRODUCT_BUILD_DEBUG_VENDOR_BOOT_IMAGE := false
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/rootdir/first_stage_ramdisk/fstab.arctic:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/fstab.arctic \
    $(DEVICE_PATH)/configs/modules/modules.load.recovery:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/lib/modules/modules.load.recovery \
    $(DEVICE_PATH)/recovery/root/init.recovery.arctic.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.arctic.rc

# Touch in Lineage recovery: the panel drivers (novatek nt36528a, omnivision td4160, chipone icnl9916x
# + xiaomi_touch, lct_tp) are only in vendor_dlkm on stock, so stock recovery has no touch. Their .ko
# go into the vendor ramdisk (configs/modules/modules.recovery.touch, BoardConfig.mk) but into no load
# list: only one panel's driver binds and the others fail to load, which first-stage init treats as
# fatal (reboot to bootloader). init.recovery.arctic.rc modprobes them instead (failures non-fatal).
# Their firmware goes to the recovery ramdisk, where firmware_class.path /odm/firmware -> /vendor/odm/firmware.
ARCTIC_TOUCH_FW := \
    chipone_firmware.bin \
    novatek_ts_hx_fw.bin \
    novatek_ts_hx_mp.bin \
    novatek_ts_tianm_fw.bin \
    novatek_ts_tianm_mp.bin \
    omnivision_ts_truly_fw.img
PRODUCT_COPY_FILES += \
    $(foreach f,$(ARCTIC_TOUCH_FW),vendor/xiaomi/arctic/proprietary/odm/firmware/$(f):$(TARGET_COPY_OUT_RECOVERY)/root/vendor/odm/firmware/$(f))

# Health (AOSP default implementation; off-mode charging stays the stock Unisoc charge, health/)
PRODUCT_PACKAGES += \
    android.hardware.health-service.arctic

# Vibrator (LED-class vibrator_drv, stock effect table, vibrator/)
PRODUCT_PACKAGES += \
    android.hardware.vibrator-service.arctic

# Reboot escrow (AOSP default in its vendor APEX; /dev/block/pmem0 from ro.rebootescrow.device)
PRODUCT_PACKAGES += \
    com.android.hardware.rebootescrow

# USB (AOSP example + the stock Unisoc nodes, usb/)
PRODUCT_PACKAGES += \
    android.hardware.usb-service.arctic

# Boot control (AOSP AIDL default in its vendor APEX: libboot_control on misc, as the stock
# Unisoc HIDL HAL and our recovery)
PRODUCT_PACKAGES += \
    com.android.hardware.boot

# DRM ClearKey (AOSP vendor APEX; the stock binary was AOSP's own build)
PRODUCT_PACKAGES += \
    com.android.hardware.drm.clearkey

# Recovery HALs (AOSP): boot control on misc via libboot_control. The phone's misc uses the AOSP
# bootloader_control layout (magic BCAB at offset 2048) and the stock Unisoc bootctrl.default.so is
# libboot_control too, so both sides read/write the same slot data.
# Android uses the same AOSP HAL from com.android.hardware.boot. Health: fastbootd waits for it.
PRODUCT_PACKAGES += \
    android.hardware.boot-service.default_recovery \
    android.hardware.fastboot-service.example_recovery \
    android.hardware.health-service.example_recovery \
    fastbootd

# Screen
TARGET_SCREEN_HEIGHT := 1600
TARGET_SCREEN_WIDTH := 720

# Overlays (RRO): added from first-boot findings
PRODUCT_ENFORCE_RRO_TARGETS := *

# Stock device config (HyperOS product overlays): display cutout, corners, status bar, auto-brightness
# curve, power/telephony/Night Light/face messages, Wi-Fi tuning
# (stock HyperOS product overlays, overlay/Android.bp).
PRODUCT_PACKAGES += \
    ArcticFrameworksOverlay \
    ArcticSettingsOverlay \
    ArcticSystemUIOverlay \
    ArcticWifiOverlay

# Face unlock enrollment (FaceEnroll/Android.bp): Settings' own enroll screen evicts mifaced from
# the front camera; this one hands its preview surface to the face HAL instead.
PRODUCT_PACKAGES += \
    ArcticFaceEnroll \
    ArcticSettingsFaceEnrollOverlay

# Soong namespaces
PRODUCT_SOONG_NAMESPACES += \
    $(DEVICE_PATH)

# fstab (stock vendor fstab, cleaned: rootdir/etc/fstab.arctic)
PRODUCT_PACKAGES += \
    fstab.arctic

# Characteristics (stock ro.build.characteristics)
PRODUCT_CHARACTERISTICS := nosdcard

# IMS (VoLTE/VoWiFi): stock Unisoc IMS stack as prebuilts (vendor/xiaomi/arctic; Unisoc
# framework calls patched out in extract-files.py). The vendor half (IMS radio AIDL HAL, overlays
# setting config_ims_mmtel_package=com.spreadtrum.ims) is the stock vendor.
# Needs com.unisoc.ims, com.spreadtrum.ims.srmi and vendor.unisoc.hardware.radio.ims in
# build/soong scripts/check_boot_jars/package_allowed_list.txt.
# unisoc_ims_common calls TelephonyMetrics (gone in Android 16) on every IMS RIL response.
$(call inherit-product, hardware/lineage/compat/frameworks/compat.mk)

$(call inherit-product, vendor/xiaomi/arctic/arctic-vendor.mk)

# vendor + odm = every stock file (vendor/xiaomi/arctic). The repo's
# extra-*/ adds the stock symlinks and the files installed by prebuilt_any (apk, jar, vintf, odex).
$(call inherit-product, vendor/xiaomi/arctic/extra-vendor/extra.mk)
$(call inherit-product, vendor/xiaomi/arctic/extra-odm/extra.mk)

# Keep the AOSP/Lineage default vendor HALs/rild out of /vendor, next to the stock ones (see
# Android.bp). No VNDK APEX (PLAN.md D55): the stock blobs load the A16 vendor variants of the
# former VNDK libs from /vendor/lib*, which the blob modules pull in as shared_libs.
PRODUCT_PACKAGES += \
    arctic_vendor_base_overrides

# /vendor/etc/mkshrc of the stock /vendor/bin/sh (identical to AOSP's; shell_and_utilities_vendor,
# which would bring it, is overridden in Android.bp)
PRODUCT_PACKAGES += \
    mkshrc_vendor

# Former VNDK libs needed only by stock blobs without soong deps (-v33 stock libs and blobs
# replacing an AOSP module, D55); found by Workdir tools/check-vendor-needed.py on build p8d
PRODUCT_PACKAGES += \
    android.hardware.graphics.bufferqueue@1.0.vendor \
    android.hardware.graphics.bufferqueue@2.0.vendor \
    android.hardware.keymaster-V3-ndk.vendor \
    android.hardware.media.bufferpool@2.0.vendor \
    android.hardware.media.omx@1.0.vendor \
    android.hardware.media@1.0.vendor \
    android.hardware.nfc-V1-ndk.vendor \
    android.hardware.renderscript@1.0.vendor \
    android.hardware.security.rkp-V2-ndk.vendor \
    android.hardware.sensors-V1-ndk.vendor \
    android.hardware.wifi.supplicant-V1-ndk.vendor \
    android.hidl.safe_union@1.0.vendor \
    libminijail.vendor \
    libradio_metadata.vendor \
    libstagefright_bufferqueue_helper-v33 \
    libcrypto-v33 \
    libssl-v33 \
    libtinyxml2-v33 \
    libui-v33 \
    libstagefright_foundation-v33.vendor \
    libstagefright_omx.vendor \
    libstagefright_xmlparser.vendor

# AOSP adds vndservice only for shipping level <= 29; the stock vendor had it
PRODUCT_PACKAGES += \
    vndservice

# Stock vendor_dlkm module loading config + bootmode load lists (init.insmod.sh reads these via
# /vendor/lib/modules -> /vendor_dlkm/lib/modules; kernel.mk generates modules.load/dep/alias/softdep).
# Display: stock product brightness map + high-brightness mode (product wins over vendor)
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/configs/displayconfig/display_id_4619827259835644672.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/displayconfig/display_id_4619827259835644672.xml

PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/configs/modules/init.insmod.cfg:$(TARGET_COPY_OUT_VENDOR_DLKM)/lib/modules/init.insmod.cfg \
    $(DEVICE_PATH)/configs/modules/modules.load.cali:$(TARGET_COPY_OUT_VENDOR_DLKM)/lib/modules/modules.load.cali \
    $(DEVICE_PATH)/configs/modules/modules.load.charger:$(TARGET_COPY_OUT_VENDOR_DLKM)/lib/modules/modules.load.charger
