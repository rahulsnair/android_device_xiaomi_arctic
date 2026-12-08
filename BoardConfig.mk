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

# A/B. The OTA carries every slotted image we build (D44) except the top vbmeta: the first-stage
# modules in vendor_boot must match the kernel in boot, and a sideload installs to the other slot,
# which must be complete. Firmware partitions are never in the OTA (Workdir docs/SAFETY.md; slot a
# gets them via D45). The top vbmeta is never in the OTA either (D47-R, see AVB below): both slots
# keep the stock, Xiaomi-signed vbmeta.
AB_OTA_UPDATER := true
AB_OTA_PARTITIONS += \
    boot \
    dtbo \
    init_boot \
    odm \
    product \
    system \
    system_dlkm \
    system_ext \
    vbmeta_odm \
    vbmeta_product \
    vbmeta_system \
    vbmeta_system_ext \
    vbmeta_vendor \
    vendor \
    vendor_boot \
    vendor_dlkm

# Kernel (D34/D35/D37): full inline build from source (pure ACK 5.15.223 core + Unisoc/arctic
# modules/DTS + arctic.config, plus arctic-modules via TARGET_KERNEL_EXT_MODULES).
# The 11 sourceless Xiaomi HyperOS helpers are omitted from BOARD_VENDOR_KERNEL_MODULES_LOAD.
TARGET_KERNEL_SOURCE := kernel/xiaomi/arctic
TARGET_KERNEL_CONFIG := gki_defconfig arctic.config
TARGET_KERNEL_ADDITIONAL_FLAGS := KCFLAGS=-D__ANDROID_COMMON_KERNEL__
TARGET_KERNEL_EXT_MODULE_ROOT := kernel/xiaomi/arctic-modules
TARGET_KERNEL_EXT_MODULES := .
BOARD_KERNEL_IMAGE_NAME := Image
BOARD_USES_GENERIC_KERNEL_IMAGE := true
# dtbo.img built from the kernel source: kernel.mk builds the dtbs in DTBO_OBJ and packs only the
# arctic overlay (stock entry 0, id 0x610600) with mkdtboimg cfg_create (stock: 14 entries, the
# other 13 are Unisoc reference boards; the phone boots with androidboot.dtbo_idx=0).
BOARD_KERNEL_SEPARATED_DTBO := true
BOARD_DTBO_CFG := $(DEVICE_PATH)/configs/dtbo/dtbo.cfg

# Boot image layout (stock: header v4, pagesize 4096, os_version/os_patch_level 0).
# The offsets only matter for vendor_boot (the v4 boot header has no load addresses); stock
# vendor_boot: base 0, kernel 0x8000, ramdisk 0x5400000, tags 0x100, dtb 0x1f00000, board ''.
BOARD_BOOT_HEADER_VERSION := 4
BOARD_KERNEL_PAGESIZE := 4096
BOARD_KERNEL_BASE := 0x00000000
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION) --os_version 0 --os_patch_level 0
BOARD_MKBOOTIMG_ARGS += --kernel_offset 0x00008000 --ramdisk_offset 0x05400000
BOARD_MKBOOTIMG_ARGS += --tags_offset 0x00000100 --dtb_offset 0x01f00000

# vendor_boot (D44): built, with Lineage recovery inside. Like stock it holds ONE vendor ramdisk
# (type platform): first-stage fstab + modules for normal boot, and the recovery files merged in
# (BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT without a separate recovery fragment). There is
# no recovery partition. Offline gate before flashing: Workdir tools/compare-vendor-boot.sh.
# vendor cmdline must be exactly stock's "console=ttyS1,115200n8 bootconfig bootconfig": the
# build appends one "bootconfig" itself because BOARD_BOOTCONFIG is set.
BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT := true
BOARD_KERNEL_CMDLINE := console=ttyS1,115200n8 bootconfig
BOARD_BOOTCONFIG := androidboot.hardware=arctic
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery/recovery.fstab
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888

# DTB inside vendor_boot, from the kernel source: a one-entry dt table like stock (configs/dtb).
BOARD_INCLUDE_DTB_IN_BOOTIMG := true
BOARD_DTB_CFG := $(DEVICE_PATH)/configs/dtb/dtb.cfg

# init_boot: built (generic ramdisk, Lineage first-stage init); stock init_boot is header v4
# Both are needed: BOARD_INIT_BOOT_HEADER_VERSION feeds soong's generated module, but the make rule
# that writes out/init_boot.img only passes BOARD_MKBOOTIMG_INIT_ARGS. Without it mkbootimg writes a
# header v0 image, the Unisoc bootloader misreads it, and both normal boot and recovery loop
# (lineage-1 flash, 2026-12-07).
BOARD_INIT_BOOT_HEADER_VERSION := 4
BOARD_MKBOOTIMG_INIT_ARGS += --header_version $(BOARD_INIT_BOOT_HEADER_VERSION)
BOARD_RAMDISK_USE_LZ4 := true

# First-stage modules in the vendor ramdisk (vb16 lists: stock minus the sourceless
# perf_helper/binder_prio). BOOT_KERNEL_MODULES = every module copied: modules.load.recovery (stock's
# 164, loaded by first-stage init) + modules.recovery.touch (5 touch drivers, recovery only, in no load
# list: init.recovery.arctic.rc modprobes them, see there). BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD =
# normal-boot modules.load (70, as stock). modules.load.recovery itself is installed by device.mk.
# The same .ko files stay in vendor_dlkm, as on stock.
BOOT_KERNEL_MODULES := $(strip $(shell cat $(DEVICE_PATH)/configs/modules/modules.load.recovery $(DEVICE_PATH)/configs/modules/modules.recovery.touch))
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD := $(strip $(shell cat $(DEVICE_PATH)/configs/modules/modules.load.vendor_boot))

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
# vendor_dlkm is built from source (Phase 6B/D34, modules + modules.load). system_dlkm is built
# too, without modules: kernel.mk needs a built system_dlkm when the partition exists, and stock's
# copy only held Google's zram/zsmalloc, which stock never loads (init.insmod.sh modprobes
# /vendor/lib/modules; the zram/zsmalloc it loads are the vendor_dlkm ones, kept there).
BOARD_VENDOR_KERNEL_MODULES_LOAD := \
    unisoc_userlog.ko \
    trusty.ko \
    trusty-pm.ko \
    trusty-log.ko \
    trusty-irq.ko \
    trusty-ipc.ko \
    trusty-virtio.ko \
    sprd_shm.ko \
    cfg80211.ko \
    sprd-bc1p2.ko \
    sprd_usbpinmux.ko \
    sprd_aphang.ko \
    sprd_flash_drv.ko \
    flash_ic_ocp8137.ko \
    flash_ic_ocp81375.ko \
    sprd_camsys_pw_domain.ko \
    unisoc_mm_emem.ko \
    sprd-dma.ko \
    system_heap.ko \
    unisoc-iommu.ko \
    ion_ipc_trusty.ko \
    cma_heap.ko \
    sprd-dmabuf.ko \
    sprd_sensor.ko \
    sprd_camera.ko \
    sprd_qvga_drv.ko \
    qvga_cxt_gc6163b_i.ko \
    qvga_st_sc080cs_ii.ko \
    qvga_cxt_sp0821_iii.ko \
    sprd_cpp.ko \
    apsys-dvfs.ko \
    mmdvfs.ko \
    unisoc_multi_control.ko \
    sprd-drm.ko \
    sprd-gsp.ko \
    sm5109.ko \
    sprd_cpu_cooling.ko \
    extcon-usb-gpio.ko \
    microarray_fp.ko \
    core.ko \
    gpio.ko \
    pinctrl.ko \
    mali_kbase.ko \
    sprd-vsp-pw-domain.ko \
    vpu.ko \
    jpg.ko \
    leds-sc27xx-bltc.ko \
    ledtrig-pattern.ko \
    pinctrl-sprd.ko \
    pinctrl-sprd-qogirl6.ko \
    spi-sprd.ko \
    pwm-sprd.ko \
    sc27xx_adc.ko \
    sc27xx-poweroff.ko \
    sc27xx_tsensor_thermal.ko \
    sprd_ddr_dvfs.ko \
    dmc_drv.ko \
    unisoc_last_kmsg.ko \
    cpufreq_userspace.ko \
    sprd_freq_limit.ko \
    sprd_bcl.ko \
    unisoc_wcn_bsp.ko \
    sprd_wlan_combo.ko \
    thermal-generic-adc.ko \
    sprd_virt_thm.ko \
    sprd_tcpm.ko \
    phy-sprd-commonphy.ko \
    phy-sprd-qogirl6.ko \
    battery_secret_manager.ko \
    acl16_slg2.ko \
    ds28e30.ko \
    sc27xx_typec.ko \
    sprd_battery_info.ko \
    sc27xx_fuel_gauge.ko \
    sc27xx_fuel_gauge_v2.ko \
    sprd_uid.ko \
    sprd_powerupcause.ko \
    lc_charger_class.ko \
    xm_smart_charger.ko \
    sgm41513-charger.ko \
    sc89601-charger.ko \
    upm691x-charger.ko \
    sprd-charger-manager.ko \
    sprd_typec_displayport.ko \
    sc27xx_pd.ko \
    sprd_map.ko \
    ims_bridge.ko \
    sprd_pmic_wdt.ko \
    xiaomi_touch.ko \
    lct_tp.ko \
    novatek_nt36528a_spi_ts.ko \
    td4160_spi.ko \
    chipone_icnl9916x_spi_ts.ko \
    musb_hdrc.ko \
    musb_sprd.ko \
    cpufreq_userspace.ko \
    sprd_cp_dvfs.ko \
    agdsp_pd.ko \
    audio-dsp-dump.ko \
    sprd_audio_usb_offload.ko \
    audio_mem.ko \
    sprd_apipe.ko \
    audio_sipc.ko \
    audio-pipe.ko \
    mcdt_hw_r2p0.ko \
    sprd_audcp_dvfs.ko \
    sprd_audcp_boot.ko \
    lct_audio_info.ko \
    snd-soc-sprd-pa-fs1815.ko \
    snd-soc-sprd-pa-aw87xxx.ko \
    snd-soc-sprd-codec-sc2730.ko \
    snd-soc-sprd-codec-sc2730-power.ko \
    snd-soc-sprd-codec-sc2730-power-dev.ko \
    snd-soc-sprd-dummy-codec.ko \
    snd-soc-sprd-pdm-r2p0.ko \
    sprd-platform-pcm-routing.ko \
    snd-soc-sprd-vbc-v4.ko \
    snd-soc-sprd-vbc-fe.ko \
    sprd-dmaengine-pcm.ko \
    sprd-compr-2stage-dma.ko \
    snd-soc-sprd-card.ko \
    sprdbt_tty.ko \
    sprd_fm.ko \
    unisoc_gnss_common_ctl_all.ko \
    unisoc_gnss_dbg.ko \
    unisoc_gnss_pmnotify_ctl.ko \
    mipiserdes_base.ko \
    ums9230_serdes.ko \
    sprd_coresight.ko \
    sprd_coresight-tmc.ko \
    sprd_coresight-funnel.ko \
    sprd_coresight-replicator.ko \
    sprd_coresight-etm4x.ko \
    sprd_coresight-apetb-ctrl.ko \
    sprd_coresight-apetb-main.ko \
    kts_sync.ko \
    unisoc_mm_reclaim.ko \
    zram.ko \
    zsmalloc.ko \
    unisoc_pnp.ko \
    cpumaxfreq.ko \
    unisoc_binder.ko \
    sla_core.ko \
    kprobe_iomonitor.ko \
    ntfs3.ko \
    flash_ic_aw3641.ko \
    fpc_fp.ko \
    goodix_fp.ko \
    silead_fp.ko \
    simtray.ko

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
# - top vbmeta: STOCK, never ours (D47-R, 2026-12-09). uboot hands the SHA-256 of the top vbmeta's
#   signing key to the Unisoc TEE as root of trust ("use vbmeta avb key" -> "uboot_set_root_of_trust"),
#   also when unlocked. With our key the TEE panics on every boot (tospanic). So vbmeta is not in
#   AB_OTA_PARTITIONS; the vbmeta.img built here is for avbtool checks only, never flash it.
#   Our chained images use our own key (D16): the unlocked bootloader accepts the chain key
#   mismatch under the stock vbmeta (verified with a testkey vbmeta_system in Phase 4, v0.5).
# - rollback index locations match the stock chain descriptors.
BOARD_AVB_ENABLE := true
# Soong only accepts in-tree key paths: keys is a git-ignored symlink to ~/.android-certs/arctic
# (create it with: ln -s ~/.android-certs/arctic device/xiaomi/arctic-prebuilts/keys).
ARCTIC_AVB_KEY := device/xiaomi/arctic-prebuilts/keys/avb/avb_arctic_rsa4096.pem
BOARD_AVB_KEY_PATH := $(ARCTIC_AVB_KEY)
BOARD_AVB_ALGORITHM := SHA256_RSA4096
BOARD_AVB_ROLLBACK_INDEX := 0
# Top vbmeta (built, not shipped, D47-R): stock's chains for boot, dtbo, init_boot, vendor_boot and the vbmeta_* images.
# Not mirrored: the modem chains (l_modem/l_ldsp/l_gdsp/pm_sys/l_agdsp; the vendor modem_control
# loads and verifies those images by their own footers, and target-files' vbmeta digest would need
# the stock modem images in the build), countrycode hash (per-device data), mi_ext (deleted).

# vendor_boot: chained like stock (location 18), our key
BOARD_AVB_VENDOR_BOOT_KEY_PATH := $(ARCTIC_AVB_KEY)
BOARD_AVB_VENDOR_BOOT_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VENDOR_BOOT_ROLLBACK_INDEX := 0
BOARD_AVB_VENDOR_BOOT_ROLLBACK_INDEX_LOCATION := 18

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
# vbmeta_system_ext: system_dlkm + vendor_dlkm (custom, stock: location 3). Must be flashed with
# any built vendor_dlkm/system_dlkm, else dm-verity uses the stock digests.
BOARD_AVB_VBMETA_CUSTOM_PARTITIONS += system_ext
BOARD_AVB_VBMETA_SYSTEM_EXT := system_dlkm vendor_dlkm
BOARD_AVB_VBMETA_SYSTEM_EXT_KEY_PATH := $(ARCTIC_AVB_KEY)
BOARD_AVB_VBMETA_SYSTEM_EXT_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_SYSTEM_EXT_ROLLBACK_INDEX := 0
BOARD_AVB_VBMETA_SYSTEM_EXT_ROLLBACK_INDEX_LOCATION := 3
# AVB props as stock (vendor/odm stay A13 blobs; see the init_boot note below on version fields)
VENDOR_OS_VERSION := 13
ODM_OS_VERSION := 13
VENDOR_DLKM_OS_VERSION := 13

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

# dtbo: chained like stock (vbmeta_b chain descriptor, location 6), our key
BOARD_AVB_DTBO_KEY_PATH := $(ARCTIC_AVB_KEY)
BOARD_AVB_DTBO_ALGORITHM := SHA256_RSA4096
BOARD_AVB_DTBO_ROLLBACK_INDEX := 0
BOARD_AVB_DTBO_ROLLBACK_INDEX_LOCATION := 6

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
