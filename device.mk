#
# SPDX-License-Identifier: Apache-2.0
#
# Redmi A7 Pro / POCO C81 (Pro): arctic, Unisoc T7250 (ums9230 / qogirl6).
# Layout (Workdir PLAN.md): vendor/odm from stock OS3.0.5.0.WBVINXM blobs (D5=B); kernel, modules,
# dtbo, vendor_dlkm and system_dlkm built from source (D34, D38); vendor_boot built with Lineage
# recovery (D44). Built: boot, init_boot, vendor_boot, dtbo, system, system_ext, product, vendor,
# odm, vendor_dlkm, system_dlkm, vbmeta and our chained vbmeta_* images (all in the OTA).

DEVICE_PATH := device/xiaomi/arctic

# Shipping API level: stock ro.product.first_api_level=36 (system); the vendor is frozen at 33
# (ro.board.first_api_level / ro.board.api_level, see BoardConfig.mk).
PRODUCT_SHIPPING_API_LEVEL := 36

# VNDK v33 apex for the A13 vendor (stock vendor ro.vndk.version=33). Without it no vendor HAL can
# load its VNDK libs: lineage-1 hung at the boot control HAL (vold waiting forever, no adb).
# Stock system ships com.android.vndk.v30-v34; AOSP's gsi_release.mk does the same (31-34).
PRODUCT_EXTRA_VNDK_VERSIONS := 33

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

# vendor_boot with Lineage recovery (D44, see BoardConfig.mk). Vendor ramdisk = stock's first-stage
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

# Recovery HALs (AOSP): boot control on misc via libboot_control. The phone's misc uses the AOSP
# bootloader_control layout (magic BCAB at offset 2048) and the stock Unisoc bootctrl.default.so is
# libboot_control too (Workdir docs/LOG.md 2026-12-08), so both sides read/write the same slot data.
# Android keeps the stock vendor HIDL boot HAL. Health: fastbootd waits for it (OrangeFox finding).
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

# Characteristics (stock ro.build.characteristics)
PRODUCT_CHARACTERISTICS := nosdcard

# IMS (VoLTE/VoWiFi): stock Unisoc IMS stack as prebuilts (vendor/xiaomi/arctic, Workdir
# docs/IMS-PLAN.md) + shim classes Lineage's boot classpath lacks. The vendor half (IMS radio
# AIDL HAL, overlays setting config_ims_mmtel_package=com.spreadtrum.ims) is the stock vendor.
# Needs the build/soong boot-jar allowlist patch (Workdir D18).
PRODUCT_PACKAGES += \
    arctic-ims-shim

PRODUCT_BOOT_JARS += \
    system_ext:arctic-ims-shim

$(call inherit-product, vendor/xiaomi/arctic/arctic-vendor.mk)

# D5=B (Workdir PLAN.md D26): vendor + odm = every stock file (vendor/xiaomi/arctic). The repo's
# extra-*/ adds the stock symlinks and the files installed by prebuilt_any (apk, jar, vintf, odex).
$(call inherit-product, vendor/xiaomi/arctic/extra-vendor/extra.mk)
$(call inherit-product, vendor/xiaomi/arctic/extra-odm/extra.mk)

# Keep the AOSP/Lineage default vendor modules out of /vendor: they would add A16 builds of
# libutils/libbase/libc++/libhidlbase... to /vendor/lib*, shadowing the VNDK v33 libs the stock
# blobs use, plus default HALs/rild next to the stock ones (see Android.bp).
PRODUCT_PACKAGES += \
    arctic_vendor_base_overrides

# Stock vendor_dlkm module loading config + bootmode load lists (init.insmod.sh reads these via
# /vendor/lib/modules -> /vendor_dlkm/lib/modules; kernel.mk generates modules.load/dep/alias/softdep).
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/configs/modules/init.insmod.cfg:$(TARGET_COPY_OUT_VENDOR_DLKM)/lib/modules/init.insmod.cfg \
    $(DEVICE_PATH)/configs/modules/modules.load.cali:$(TARGET_COPY_OUT_VENDOR_DLKM)/lib/modules/modules.load.cali \
    $(DEVICE_PATH)/configs/modules/modules.load.charger:$(TARGET_COPY_OUT_VENDOR_DLKM)/lib/modules/modules.load.charger

# v0.5 release signing, part 2 (Workdir PLAN.md D41): modules that name their own in-tree AOSP
# certificate keep it even with release keys (D40). Point them at certs/Android.bp: the APEX
# containers (VNDK APEXes use the com.android.vndk pseudo name) and the APKs inside APEXes.
# Only with the release keys present (vendor/lineage-priv/keys/keys.mk, D40).
ifneq ($(wildcard vendor/lineage-priv/keys/keys.mk),)
ARCTIC_RELEASE_APEXES := \
    com.android.adbd \
    com.android.adservices \
    com.android.appsearch \
    com.android.art \
    com.android.bt \
    com.android.cellbroadcast \
    com.android.configinfrastructure \
    com.android.conscrypt \
    com.android.crashrecovery \
    com.android.devicelock \
    com.android.extservices \
    com.android.healthfitness \
    com.android.i18n \
    com.android.ipsec \
    com.android.media \
    com.android.media.swcodec \
    com.android.mediaprovider \
    com.android.neuralnetworks \
    com.android.nfcservices \
    com.android.ondevicepersonalization \
    com.android.os.statsd \
    com.android.permission \
    com.android.profiling \
    com.android.resolv \
    com.android.rkpd \
    com.android.runtime \
    com.android.scheduling \
    com.android.sdkext \
    com.android.telephonycore \
    com.android.tethering \
    com.android.tzdata \
    com.android.uprobestats \
    com.android.uwb \
    com.android.virt \
    com.android.vndk \
    com.android.wifi
PRODUCT_CERTIFICATE_OVERRIDES += \
    $(foreach a,$(ARCTIC_RELEASE_APEXES),$(a):arctic.$(a).certificate) \
    ServiceWifiResources:arctic.com.android.wifi.resources.certificate \
    WifiDialog:arctic.com.android.wifi.dialog.certificate \
    OsuLogin:arctic.com.android.hotspot2.osulogin.certificate \
    ServiceUwbResources:arctic.com.android.uwb.resources.certificate \
    ServiceConnectivityResources:arctic.com.android.connectivity.resources.certificate \
    SafetyCenterResources:arctic.com.android.safetycenter.resources.certificate \
    AdServicesApk:arctic.com.android.adservices.api.certificate \
    FederatedCompute:arctic.com.android.federatedcompute.certificate \
    HealthConnectController:arctic.com.android.healthconnect.controller.certificate \
    HealthConnectBackupRestore:arctic.com.android.health.connect.backuprestore.certificate \
    com.android.appsearch.apk:arctic.com.android.appsearch.apk.certificate
# @BLUETOOTH in plat_mac_permissions.xml (system/sepolicy keys.conf) comes from
# MAINLINE_BLUETOOTH_SEPOLICY_DEV_CERTIFICATES, which stays on the in-tree TEST dir unless set (only
# com.google.android.bt follows the default cert). v0.5 run 1: Bluetooth.apk signed with our
# bluetooth key got seinfo "default" -> zygote abort on every com.android.bluetooth start.
PRODUCT_MAINLINE_BLUETOOTH_SEPOLICY_DEV_CERTIFICATES := vendor/lineage-priv/keys
endif
