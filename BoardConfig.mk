#
# SPDX-License-Identifier: Apache-2.0
#
# Redmi A7 Pro / POCO C81 (Pro): arctic, Unisoc T7250 (ums9230 / qogirl6).
# "stock:" values are verified from OS3.0.5.0.WBVINXM (Workdir docs/DEVICE.md).

DEVICE_PATH := device/xiaomi/arctic
PREBUILT_PATH := device/xiaomi/arctic-prebuilts/images

# Architecture (stock: 2x Cortex-A75 + 6x Cortex-A55, zygote64_32)
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-2a-dotprod
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := generic
TARGET_CPU_VARIANT_RUNTIME := cortex-a75

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-2a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := generic
TARGET_2ND_CPU_VARIANT_RUNTIME := cortex-a55

# Platform
TARGET_BOARD_PLATFORM := ums9230
TARGET_BOOTLOADER_BOARD_NAME := arctic
TARGET_NO_BOOTLOADER := true

# API levels: frozen A13 vendor (stock ro.board.first_api_level=33). BOARD_API_LEVEL is set by the build.
BOARD_SHIPPING_API_LEVEL := 33

# A/B
AB_OTA_UPDATER := true
AB_OTA_PARTITIONS += \
    init_boot \
    product \
    system \
    system_ext \
    vbmeta_product \
    vbmeta_system

# Kernel (D6=A, Phase 6A/D31): Google certified GKI boot.img, never rebuilt here.
# Currently android13-5.15-2026-09_r6 = 5.15.211-android13-8-00076-gdafddb0e137a-ab16965219
# (ci.android.com build 16965219, kernel_aarch64 signed/certified-boot-img), verified on device
# with the stock vendor_boot/vendor_dlkm modules (Workdir tools/kmi-check.py CLEAN). The build
# replaces Google's AVB footer with our chained one (below).
TARGET_NO_KERNEL := true
BOARD_PREBUILT_BOOTIMAGE := $(PREBUILT_PATH)/boot.img
BOARD_PREBUILT_DTBOIMAGE := $(PREBUILT_PATH)/dtbo.img

# Boot image layout (stock: header v4, pagesize 4096)
BOARD_BOOT_HEADER_VERSION := 4
BOARD_KERNEL_PAGESIZE := 4096
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION)

# vendor_boot: not built (PRODUCT_BUILD_VENDOR_BOOT_IMAGE := false in device.mk). The phone keeps
# its vendor_boot (stock copy in arctic-prebuilts/images/vendor_boot.img): first-stage modules,
# fstab, DTB, recovery. Lineage recovery needs the vendor-ramdisk merge from the OrangeFox work
# first (Workdir tools/repack-vendor-boot.sh); until then OrangeFox vb14 stays on vendor_boot_b.
TARGET_NO_RECOVERY := true

# init_boot: built (generic ramdisk, Lineage first-stage init); stock init_boot is header v4
# Both are needed: BOARD_INIT_BOOT_HEADER_VERSION feeds soong's generated module, but the make rule
# that writes out/init_boot.img only passes BOARD_MKBOOTIMG_INIT_ARGS. Without it mkbootimg writes a
# header v0 image, the Unisoc bootloader misreads it, and both normal boot and recovery loop
# (lineage-1 flash, 2026-12-07).
BOARD_INIT_BOOT_HEADER_VERSION := 4
BOARD_MKBOOTIMG_INIT_ARGS += --header_version $(BOARD_INIT_BOOT_HEADER_VERSION)
BOARD_RAMDISK_USE_LZ4 := true

# Partitions (stock sizes, bytes)
BOARD_FLASH_BLOCK_SIZE := 262144
BOARD_BOOTIMAGE_PARTITION_SIZE := 104857600
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 104857600
BOARD_INIT_BOOT_IMAGE_PARTITION_SIZE := 8388608
BOARD_DTBOIMG_PARTITION_SIZE := 8388608

# Mount point for the Xiaomi blackbox partition (vendor fstab; stock system has /blackbox).
BOARD_ROOT_EXTRA_FOLDERS += blackbox

# Dynamic partitions (stock super 10200547328, group group_unisoc max 10190061568).
# mi_ext is not listed: it is deleted at install (stock vendor fstab would overlay Xiaomi apps
# from it onto /system and /product).
BOARD_SUPER_PARTITION_SIZE := 10200547328
BOARD_SUPER_PARTITION_GROUPS := group_unisoc
BOARD_GROUP_UNISOC_SIZE := 10190061568
BOARD_GROUP_UNISOC_PARTITION_LIST := \
    odm \
    product \
    system \
    system_dlkm \
    system_ext \
    vendor \
    vendor_dlkm

# vendor + odm are built (D5=B, Workdir PLAN.md D26) from the stock files in vendor/xiaomi/arctic.
# The D5=A stock images stay in arctic-prebuilts as the fallback.
# Kernel modules stay prebuilt (stock images, byte-identical) until Phase 6.
BOARD_PREBUILT_VENDOR_DLKMIMAGE := $(PREBUILT_PATH)/vendor_dlkm.img
BOARD_PREBUILT_SYSTEM_DLKMIMAGE := $(PREBUILT_PATH)/system_dlkm.img

# Filesystems (stock: logical partitions erofs, data f2fs)
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_SYSTEM_EXTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_PRODUCTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_ODMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDOR_DLKMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_SYSTEM_DLKMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs
BOARD_USES_METADATA_PARTITION := true
TARGET_USERIMAGES_USE_F2FS := true
TARGET_USERIMAGES_USE_EXT4 := true

TARGET_COPY_OUT_VENDOR := vendor
TARGET_COPY_OUT_ODM := odm
TARGET_COPY_OUT_PRODUCT := product
TARGET_COPY_OUT_SYSTEM_EXT := system_ext
TARGET_COPY_OUT_VENDOR_DLKM := vendor_dlkm
TARGET_COPY_OUT_SYSTEM_DLKM := system_dlkm

# Display
TARGET_SCREEN_DENSITY := 320

# AVB (Workdir docs/DEVICE.md "AVB / custom system rules"):
# - never ship vbmeta flags (disable-verity/verification loops this bootloader);
# - stock vbmeta_b stays (Xiaomi key). Our chained images use our own key (D16): the unlocked
#   bootloader accepts the chain key mismatch (verified with a testkey vbmeta_system in Phase 4).
# - rollback index locations match the stock chain descriptors.
BOARD_AVB_ENABLE := true
# Soong only accepts in-tree key paths: keys is a git-ignored symlink to ~/.android-certs/arctic
# (create it with: ln -s ~/.android-certs/arctic device/xiaomi/arctic-prebuilts/keys).
ARCTIC_AVB_KEY := device/xiaomi/arctic-prebuilts/keys/avb/avb_arctic_rsa4096.pem
BOARD_AVB_KEY_PATH := $(ARCTIC_AVB_KEY)
BOARD_AVB_ALGORITHM := SHA256_RSA4096
BOARD_AVB_ROLLBACK_INDEX := 0

# vbmeta_system: system + system_ext (stock: location 2)
BOARD_AVB_VBMETA_SYSTEM := system system_ext
BOARD_AVB_VBMETA_SYSTEM_KEY_PATH := $(ARCTIC_AVB_KEY)
BOARD_AVB_VBMETA_SYSTEM_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX := 0
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX_LOCATION := 2

# vbmeta_product: product (stock: location 5)
BOARD_AVB_VBMETA_CUSTOM_PARTITIONS := product
BOARD_AVB_VBMETA_PRODUCT := product
BOARD_AVB_VBMETA_PRODUCT_KEY_PATH := $(ARCTIC_AVB_KEY)
BOARD_AVB_VBMETA_PRODUCT_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_PRODUCT_ROLLBACK_INDEX := 0
BOARD_AVB_VBMETA_PRODUCT_ROLLBACK_INDEX_LOCATION := 5

# vbmeta_vendor: vendor (stock: location 4; native build support), vbmeta_odm: odm (custom, stock: location 7)
BOARD_AVB_VBMETA_CUSTOM_PARTITIONS += odm
BOARD_AVB_VBMETA_VENDOR := vendor
BOARD_AVB_VBMETA_VENDOR_KEY_PATH := $(ARCTIC_AVB_KEY)
BOARD_AVB_VBMETA_VENDOR_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_VENDOR_ROLLBACK_INDEX := 0
BOARD_AVB_VBMETA_VENDOR_ROLLBACK_INDEX_LOCATION := 4
BOARD_AVB_VBMETA_ODM := odm
BOARD_AVB_VBMETA_ODM_KEY_PATH := $(ARCTIC_AVB_KEY)
BOARD_AVB_VBMETA_ODM_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_ODM_ROLLBACK_INDEX := 0
BOARD_AVB_VBMETA_ODM_ROLLBACK_INDEX_LOCATION := 7
# AVB props as stock (vendor/odm stay A13 blobs; see the init_boot note below on version fields)
VENDOR_OS_VERSION := 13
ODM_OS_VERSION := 13

# boot: chained (stock: location 1), same version fields as stock boot (see init_boot note)
BOARD_AVB_BOOT_KEY_PATH := $(ARCTIC_AVB_KEY)
BOARD_AVB_BOOT_ALGORITHM := SHA256_RSA4096
BOARD_AVB_BOOT_ROLLBACK_INDEX := 0
BOARD_AVB_BOOT_ROLLBACK_INDEX_LOCATION := 1
BOOT_OS_VERSION := 13

# init_boot: chained (stock: location 8)
BOARD_AVB_INIT_BOOT_KEY_PATH := $(ARCTIC_AVB_KEY)
BOARD_AVB_INIT_BOOT_ALGORITHM := SHA256_RSA4096
BOARD_AVB_INIT_BOOT_ROLLBACK_INDEX := 0
BOARD_AVB_INIT_BOOT_ROLLBACK_INDEX_LOCATION := 8
# Version fields as in the stock init_boot (and stock boot): AVB props carry the A13 vendor values,
# mkbootimg header os_version/os_patch_level are 0. We don't know which of these the Unisoc lk hands
# to KeyMint, so never present a newer OS/SPL than stock: an SPL bump that the TEE stores would make
# a later return to the stock init_boot a downgrade (keystore/FBE keys unusable).
INIT_BOOT_OS_VERSION := 13
INIT_BOOT_SECURITY_PATCH := 2026-03-05
BOARD_MKBOOTIMG_INIT_ARGS += --os_version 0 --os_patch_level 0

# Security patch levels: platform comes from Lineage; vendor = stock blobs. boot keeps the stock
# boot AVB value (not the GKI date) for the same KeyMint reason as init_boot; raise it only together
# with a data wipe (v0.5 release keys).
VENDOR_SECURITY_PATCH := 2026-03-05
BOOT_SECURITY_PATCH := 2026-03-05

# SELinux vendor + odm policy (D5=B): generated from the stock vendor/odm_sepolicy.cil by Workdir
# tools/regen-vendor-sepolicy.sh (platform 33.0 references translated with the 33.0 compat mapping;
# BOARD_SEPOLICY_VERS is fixed to the platform version in A16). rules/ = one file per source domain.
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor $(DEVICE_PATH)/sepolicy/vendor/rules
BOARD_ODM_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/odm $(DEVICE_PATH)/sepolicy/odm/rules
# Hand-written fixes on top of the generated policy (A16 denials, see sepolicy/vendor-fixes/README.txt).
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor-fixes

# SELinux system_ext policy.
# Unisoc/Xiaomi system_ext public types the stock vendor policy expects (generated, see
# sepolicy/system_ext/public/unisoc_types.te) + their frozen API-33 copy for the mapping.
SYSTEM_EXT_PUBLIC_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/system_ext/public
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/system_ext/private
# Unisoc IMS (ims_bridged, IMS binder services), hand-written; private/ is generated.
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/system_ext/ims
# Stock system-side property labels the stock vendor reads (else default_prop denials).
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/system_ext/stock-props
BOARD_SYSTEM_EXT_SEPOLICY_PREBUILT_DIRS += $(DEVICE_PATH)/sepolicy/system_ext

# VINTF (D5=B): stock vendor manifest (minus its <sepolicy> 33.0: assemble_vintf adds ours; minus
# camera.provider@2.4, vendor.sprd.hardware.enhance/network, which stock fragments also declare:
# A16 libvintf rejects the cross-file duplicates) and device compatibility matrix, target FCM
# level 7. Fragments (etc/vintf/manifest/*.xml) are blobs; the odm SKU manifests are patched copies
# (patched/odm, Workdir tools/gen-odm-vintf.py) installed by build/tasks/arctic-stock-overlay.mk.
DEVICE_MANIFEST_FILE := $(DEVICE_PATH)/configs/vintf/manifest.xml
DEVICE_MATRIX_FILE := $(DEVICE_PATH)/configs/vintf/compatibility_matrix.xml
# The stock vendor HALs (vendor.sprd/unisoc/xiaomi/nxp, com.fingerprints) must be named by a
# framework matrix; stock shipped them on the system side (Workdir tools/gen-device-fcm.py).
DEVICE_FRAMEWORK_COMPATIBILITY_MATRIX_FILE += $(DEVICE_PATH)/configs/vintf/framework_compatibility_matrix.xml

# Graphics (stock ro.hwui.use_vulkan=true)
TARGET_USES_VULKAN := true

# Properties. vendor.prop / odm.prop: stock vendor/odm build.prop minus what the build generates
# (Workdir tools/gen-vendor-props.py); vendor.prop keeps the stock ro.board.api_level=33.
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/system.prop
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop
TARGET_ODM_PROP += $(DEVICE_PATH)/odm.prop

# Proprietary (vendor/xiaomi/arctic, generated by extract-files.py)
-include vendor/xiaomi/arctic/BoardConfigVendor.mk
