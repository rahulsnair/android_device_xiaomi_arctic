#
# Copyright (C) 2026 The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# Redmi A7 Pro / POCO C81 (Pro): arctic, Unisoc T7250 (ums9230 / qogirl6).
# Layout: vendor/odm from stock OS3.0.5.0.WBVINXM blobs; kernel, modules, dtbo, vendor_dlkm and
# system_dlkm built from source; vendor_boot built with Lineage recovery. Built: boot, init_boot,
# vendor_boot, dtbo, system, system_ext, product, vendor, odm, vendor_dlkm, system_dlkm, vbmeta and
# our chained vbmeta_* images (all in the OTA except the top vbmeta, see BoardConfig.mk).

DEVICE_PATH := device/xiaomi/arctic

# Shipping API level: stock ro.product.first_api_level=36 (system); the vendor is frozen at 33
# (ro.board.first_api_level / ro.board.api_level, see BoardConfig.mk).
PRODUCT_SHIPPING_API_LEVEL := 36

# The stock A13 vendor/odm ELFs are 4K-aligned (kernel page size 4K); shipping level 36 would make
# check_elf demand 16K alignment of every prebuilt (the blobs have check_elf).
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
    FILESYSTEM_TYPE_system=ext4 \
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

# PowerHAL configs (configs/power/)
PRODUCT_PACKAGES += \
    power_adpf_config.xml \
    power_resource_file_info.xml \
    power_scene_config.xml

# Health (AOSP default implementation with its off-mode charger, health/)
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
# fastbootd itself comes from vendor/lineage/config/common.mk.
PRODUCT_PACKAGES += \
    android.hardware.boot-service.default_recovery \
    android.hardware.fastboot-service.example_recovery \
    android.hardware.health-service.example_recovery

# Screen
TARGET_SCREEN_HEIGHT := 1600
TARGET_SCREEN_WIDTH := 720

# Overlays (RRO)
PRODUCT_ENFORCE_RRO_TARGETS := *

# Stock device config (HyperOS product overlays): display cutout, corners, status bar, auto-brightness
# curve, power/telephony/Night Light, Wi-Fi tuning
# (stock HyperOS product overlays, overlay/Android.bp).
PRODUCT_PACKAGES += \
    ArcticFrameworksOverlay \
    ArcticSettingsOverlay \
    ArcticSystemUIOverlay \
    ArcticWifiOverlay

# Soong namespaces
PRODUCT_SOONG_NAMESPACES += \
    $(DEVICE_PATH)

# Rootdir (fstab, ueventd, board init scripts)
PRODUCT_PACKAGES += \
    charge.rc \
    fstab.arctic \
    fstab.cali \
    fstab.charge_mode \
    fstab.enableswap \
    init.arctic.rc \
    init.arctic.usb.rc \
    init.cali.rc \
    init.ram.gms.rc \
    init.ram.rc \
    init.socmodel.rc \
    init.storage.rc \
    init.unisoc.rc \
    init.zramwb.rc \
    swappiness.sh \
    ueventd.arctic.rc

# Characteristics (stock ro.build.characteristics)
PRODUCT_CHARACTERISTICS := nosdcard

# IMS (VoLTE/VoWiFi): stock Unisoc IMS stack as prebuilts (vendor/xiaomi/arctic; Unisoc
# framework calls patched out in extract-files.py). The vendor half (IMS radio AIDL HAL, overlays
# setting config_ims_mmtel_package=com.spreadtrum.ims) is the stock vendor.
# Needs com.unisoc.ims, com.spreadtrum.ims.srmi and vendor.unisoc.hardware.radio.ims in
# build/soong scripts/check_boot_jars/package_allowed_list.txt.
# unisoc_ims_common calls TelephonyMetrics (gone in Android 16) on every IMS RIL response.
$(call inherit-product, hardware/lineage/compat/frameworks/compat.mk)

# vendor + odm from the stock files (vendor/xiaomi/arctic, extract-files.py)
$(call inherit-product, vendor/xiaomi/arctic/arctic-vendor.mk)

# Keep the AOSP rild stack out (stock urild, see Android.bp). No VNDK APEX: the stock blobs load
# the A16 vendor variants of the former VNDK libs from /vendor/lib*, which the blob modules pull
# in as shared_libs.
PRODUCT_PACKAGES += \
    arctic_vendor_base_overrides \
    arctic_vendor_firmware_tsx_data

# AOSP builds of HALs the stock vendor shipped as A13 copies: HIDL audio 7.1 (+ r_submix, usb),
# composer 2.4 passthrough (stock hwcomposer module), OMX (stock codecs), sensors multihal (stock
# sub-HALs from hals.conf)
PRODUCT_PACKAGES += \
    android.hardware.audio.service \
    android.hardware.audio@7.1-impl \
    android.hardware.audio.effect@7.0-impl \
    audio.r_submix.default \
    audio.usb.default \
    android.hardware.graphics.composer@2.4-service \
    android.hardware.media.omx@1.0-service \
    android.hardware.sensors-service.multihal

# Stock copies of AOSP libs kept as <name>-v33.so (no ABI promise from A13 to A16): their stock
# users load them by that name (extract-files.py)
PRODUCT_PACKAGES += \
    android.hardware.audio.common-util-v33 \
    android.hardware.audio.common@7.0-util-v33 \
    android.hardware.audio@7.0-util-v33 \
    android.hardware.sensors@2.0-ScopedWakelock-v33 \
    audioclient-types-aidl-cpp-v33 \
    av-types-aidl-cpp-v33 \
    camera.device@3.2-impl-v33 \
    camera.device@3.3-impl-v33 \
    camera.device@3.4-impl-v33 \
    camera.device@3.5-impl-v33 \
    framework-permission-aidl-cpp-v33 \
    lib_android_keymaster_keymint_utils-v33 \
    libalsautils-v33 \
    libaudioclient_aidl_conversion-v33 \
    libaudiofoundation-v33 \
    libavservices_minijail-v33 \
    libbluetooth_audio_session_aidl-v33 \
    libcodec2_hidl@1.0-v33 \
    libcodec2_hidl@1.1-v33 \
    libcodec2_hidl_plugin-v33 \
    libcodec2_vndk-v33 \
    libcppbor_external-v33 \
    libcppcose_rkp-v33 \
    libdrm-v33 \
    libkeymaster_messages-v33 \
    libkeymaster_portable-v33 \
    libkeymint-v33 \
    libkeystore-engine-wifi-hidl-v33 \
    libkeystore-wifi-hidl-v33 \
    libmemunreachable-v33 \
    libpuresoftkeymasterdevice-v33 \
    libsfplugin_ccodec_utils-v33 \
    libshmemcompat-v33 \
    libshmemutil-v33 \
    libsoft_attestation_cert-v33 \
    libstagefright_bufferpool@2.0.1-v33 \
    libtensorflowlite_c-v33 \
    libtextclassifier_hash-v33 \
    libtinyalsa-v33 \
    libvpx-v33 \
    nfc_nci_nxp_snxxx-v33 \
    shared-file-region-aidl-cpp-v33

# A16 vendor variants of the AOSP libs the stock vendor carried A13 copies of (frozen HIDL/AIDL
# interfaces, stable C ABIs, effect plugins), at the stock bitness; nothing depends on them by soong deps
PRODUCT_PACKAGES += \
    android.frameworks.cameraservice.common@2.0.vendor \
    android.frameworks.cameraservice.device@2.0.vendor \
    android.frameworks.cameraservice.device@2.1.vendor \
    android.frameworks.cameraservice.service@2.0.vendor \
    android.frameworks.cameraservice.service@2.1.vendor \
    android.frameworks.cameraservice.service@2.2.vendor \
    android.frameworks.sensorservice@1.0.vendor \
    android.hardware.audio.common@5.0.vendor \
    android.hardware.audio.common@7.0-enums.vendor \
    android.hardware.audio.common@7.0.vendor \
    android.hardware.audio.common@7.1-enums.vendor \
    android.hardware.audio.effect@7.0.vendor \
    android.hardware.audio@7.0.vendor \
    android.hardware.audio@7.1.vendor \
    android.hardware.biometrics.common-V2-ndk.vendor:64 \
    android.hardware.biometrics.fingerprint-V2-ndk.vendor:64 \
    android.hardware.bluetooth.audio@2.0.vendor \
    android.hardware.bluetooth.audio@2.1.vendor \
    android.hardware.bluetooth@1.0.vendor:64 \
    android.hardware.bluetooth@1.1.vendor:64 \
    android.hardware.boot@1.0.vendor \
    android.hardware.boot@1.1.vendor \
    android.hardware.boot@1.2.vendor \
    android.hardware.broadcastradio@1.0.vendor \
    android.hardware.broadcastradio@2.0.vendor:64 \
    android.hardware.camera.common@1.0.vendor \
    android.hardware.camera.device@1.0.vendor \
    android.hardware.camera.device@3.2.vendor \
    android.hardware.camera.device@3.3.vendor \
    android.hardware.camera.device@3.4.vendor \
    android.hardware.camera.device@3.5.vendor \
    android.hardware.camera.device@3.6.vendor \
    android.hardware.camera.device@3.7.vendor:64 \
    android.hardware.camera.metadata@3.2.vendor:64 \
    android.hardware.camera.metadata@3.3.vendor:64 \
    android.hardware.camera.metadata@3.4.vendor:64 \
    android.hardware.camera.metadata@3.5.vendor:64 \
    android.hardware.camera.metadata@3.6.vendor:64 \
    android.hardware.camera.provider@2.4.vendor \
    android.hardware.camera.provider@2.5.vendor:64 \
    android.hardware.camera.provider@2.6.vendor:64 \
    android.hardware.camera.provider@2.7.vendor:64 \
    android.hardware.cas.native@1.0.vendor \
    android.hardware.cas@1.0.vendor \
    android.hardware.cas@1.1.vendor:32 \
    android.hardware.gatekeeper@1.0.vendor:64 \
    android.hardware.graphics.allocator-V1-ndk.vendor \
    android.hardware.graphics.common-V3-ndk.vendor \
    android.hardware.graphics.composer@2.1.vendor:64 \
    android.hardware.graphics.composer@2.2.vendor:64 \
    android.hardware.graphics.composer@2.3.vendor:64 \
    android.hardware.graphics.composer@2.4.vendor:64 \
    android.hardware.keymaster@3.0.vendor:64 \
    android.hardware.keymaster@4.0.vendor:64 \
    android.hardware.media.c2@1.0.vendor:32 \
    android.hardware.media.c2@1.1.vendor:32 \
    android.hardware.neuralnetworks-V4-ndk.vendor:64 \
    android.hardware.neuralnetworks@1.0.vendor:64 \
    android.hardware.neuralnetworks@1.1.vendor:64 \
    android.hardware.neuralnetworks@1.2.vendor:64 \
    android.hardware.neuralnetworks@1.3.vendor:64 \
    android.hardware.nfc@1.0.vendor \
    android.hardware.nfc@1.1.vendor \
    android.hardware.radio.deprecated@1.0.vendor \
    android.hardware.radio@1.0.vendor \
    android.hardware.radio@1.1.vendor \
    android.hardware.radio@1.2.vendor \
    android.hardware.secure_element@1.0.vendor \
    android.hardware.security.keymint-V1-ndk.vendor:64 \
    android.hardware.sensors@1.0.vendor \
    android.hardware.sensors@2.0.vendor \
    android.hardware.sensors@2.1.vendor \
    android.hardware.thermal@1.0.vendor \
    android.hardware.thermal@2.0.vendor \
    android.hardware.weaver-V2-ndk.vendor:64 \
    android.hardware.wifi@1.0.vendor:64 \
    android.hardware.wifi@1.1.vendor:64 \
    android.hardware.wifi@1.2.vendor:64 \
    android.hardware.wifi@1.3.vendor:64 \
    android.hardware.wifi@1.4.vendor:64 \
    android.hardware.wifi@1.5.vendor:64 \
    android.hardware.wifi@1.6.vendor:64 \
    android.hidl.allocator@1.0.vendor \
    android.hidl.memory.block@1.0.vendor \
    android.media.audio.common.types-V1-cpp.vendor \
    android.system.keystore2-V1-ndk.vendor:64 \
    android.system.wifi.keystore@1.0.vendor:64 \
    libhidltransport.vendor \
    libhwbinder.vendor \
    libprotobuf-cpp-full-3.9.1-vendorcompat \
    libprotobuf-cpp-lite-3.9.1-vendorcompat \
    libtrusty.vendor \
    vendor.nxp.nxpese@1.0.vendor:64 \
    vendor.nxp.nxpnfc_aidl-V1-ndk.vendor:64

# Former VNDK / AIDL libs needed by DISABLE_DEPS overrides, lib_fixup_remove blobs, or dlopen
PRODUCT_PACKAGES += \
    android.hardware.security.rkp-V2-ndk.vendor \
    android.hardware.wifi.supplicant-V1-ndk.vendor \
    libcrypto-v33 \
    libssl-v33 \
    libtinyxml2-v33 \
    libui-v33 \
    libstagefright_foundation-v33.vendor

# AOSP adds vndservice and vndservicemanager only for shipping level <= 29; the stock vendor
# has both (vendor binder services)
PRODUCT_PACKAGES += \
    vndservice \
    vndservicemanager

# FM radio (sprd_fm /dev/fm ioctls via libfmjni-sprd-srcs; audio via RADIO_TUNER)
PRODUCT_PACKAGES += \
    FMRadio

# Display: stock product brightness map + high-brightness mode (product wins over vendor)
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/configs/displayconfig/display_id_4619827259835644672.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/displayconfig/display_id_4619827259835644672.xml

# Stock vendor_dlkm module loading config + bootmode load lists (init.insmod.sh reads these via
# /vendor/lib/modules -> /vendor_dlkm/lib/modules; kernel.mk generates modules.load/dep/alias/softdep).
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/configs/modules/init.insmod.cfg:$(TARGET_COPY_OUT_VENDOR_DLKM)/lib/modules/init.insmod.cfg \
    $(DEVICE_PATH)/configs/modules/modules.load.cali:$(TARGET_COPY_OUT_VENDOR_DLKM)/lib/modules/modules.load.cali \
    $(DEVICE_PATH)/configs/modules/modules.load.charger:$(TARGET_COPY_OUT_VENDOR_DLKM)/lib/modules/modules.load.charger
