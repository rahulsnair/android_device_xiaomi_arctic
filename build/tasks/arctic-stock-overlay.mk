#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# D5=B (Workdir PLAN.md D26): stock vendor/odm files whose path is also the install path of an
# AOSP module that blob modules cannot replace (module with a system variant, a prebuilt, or one
# whose other variants stay in make). soong writes an install rule for every module variant, so a
# second module cannot install there. These files are copied over the staged partition after every
# other install of that partition and before its image / file list / target-files are made.
# Lists: vendor repo extra-{vendor,odm}/overlay-files.mk (Workdir tools/gen-vendor-blobs.py).
# Also the patched stock files of this tree (patched/<partition>/: vendor fstab, odm SKU VINTF manifests without
# the instances the vendor manifests declare, Workdir tools/gen-odm-vintf.py).
# Included by build/make/core/Makefile after the image rules.

ifeq ($(TARGET_DEVICE),arctic)

# $(1): stamp name, $(2): staged dir, $(3): files list, $(4): files the stamp must follow,
# $(5): targets that must follow the stamp, $(6): source dir
define arctic-stock-overlay
arctic_overlay_stamp_$(1) := $$(call intermediates-dir-for,PACKAGING,arctic_stock_overlay)/$(1).stamp
$$(arctic_overlay_stamp_$(1)): PRIVATE_FILES := $(3)
$$(arctic_overlay_stamp_$(1)): PRIVATE_SRC := $(6)
$$(arctic_overlay_stamp_$(1)): PRIVATE_DST := $(2)
$$(arctic_overlay_stamp_$(1)): $(4) $$(addprefix $(6)/,$(3))
	@echo "arctic: copying $$(words $$(PRIVATE_FILES)) stock files over the staged $(1)"
	$$(hide) set -e; for f in $$(PRIVATE_FILES); do \
	  mkdir -p "$$(PRIVATE_DST)/$$$$(dirname $$$$f)"; \
	  cp -f --remove-destination "$$(PRIVATE_SRC)/$$$$f" "$$(PRIVATE_DST)/$$$$f"; \
	done
	$$(hide) mkdir -p $$(dir $$@) && touch $$@
$(5): $$(arctic_overlay_stamp_$(1))
endef

-include vendor/xiaomi/arctic/extra-vendor/overlay-files.mk
-include vendor/xiaomi/arctic/extra-odm/overlay-files.mk

ifneq ($(strip $(ARCTIC_VENDOR_OVERLAY_FILES)),)
$(eval $(call arctic-stock-overlay,vendor,$(TARGET_OUT_VENDOR),$(ARCTIC_VENDOR_OVERLAY_FILES),\
  $(filter-out $(vendor_linker_config_file),$(INTERNAL_VENDORIMAGE_FILES)),\
  $(INSTALLED_VENDORIMAGE_TARGET) $(INSTALLED_FILES_FILE_VENDOR) $(BUILT_TARGET_FILES_DIR),\
  vendor/xiaomi/arctic/proprietary/vendor))
endif

ifneq ($(strip $(ARCTIC_ODM_OVERLAY_FILES)),)
$(eval $(call arctic-stock-overlay,odm,$(TARGET_OUT_ODM),$(ARCTIC_ODM_OVERLAY_FILES),\
  $(INTERNAL_ODMIMAGE_FILES),\
  $(INSTALLED_ODMIMAGE_TARGET) $(INSTALLED_FILES_FILE_ODM) $(BUILT_TARGET_FILES_DIR),\
  vendor/xiaomi/arctic/proprietary/odm))
endif

# Patched stock vendor files (patched/vendor/: fstab.arctic without the mi_ext/pangu overlays and
# the formattable /cache, Workdir D25 step 4). After the vendor overlay copy: same staged dir.
ARCTIC_VENDOR_PATCHED_FILES := $(patsubst device/xiaomi/arctic/patched/vendor/%,%,\
  $(shell find device/xiaomi/arctic/patched/vendor -type f 2>/dev/null))
ifneq ($(strip $(ARCTIC_VENDOR_PATCHED_FILES)),)
$(eval $(call arctic-stock-overlay,vendor_patched,$(TARGET_OUT_VENDOR),$(ARCTIC_VENDOR_PATCHED_FILES),\
  $(filter-out $(vendor_linker_config_file),$(INTERNAL_VENDORIMAGE_FILES)) $(arctic_overlay_stamp_vendor),\
  $(INSTALLED_VENDORIMAGE_TARGET) $(INSTALLED_FILES_FILE_VENDOR) $(BUILT_TARGET_FILES_DIR),\
  device/xiaomi/arctic/patched/vendor))
endif

ARCTIC_ODM_PATCHED_FILES := $(patsubst device/xiaomi/arctic/patched/odm/%,%,\
  $(wildcard device/xiaomi/arctic/patched/odm/etc/vintf/*.xml))
ifneq ($(strip $(ARCTIC_ODM_PATCHED_FILES)),)
$(eval $(call arctic-stock-overlay,odm_patched,$(TARGET_OUT_ODM),$(ARCTIC_ODM_PATCHED_FILES),\
  $(INTERNAL_ODMIMAGE_FILES),\
  $(INSTALLED_ODMIMAGE_TARGET) $(INSTALLED_FILES_FILE_ODM) $(BUILT_TARGET_FILES_DIR),\
  device/xiaomi/arctic/patched/odm))
endif

# The images are built with --input-directory-filter-file <partition>_intermediates/file_list.txt
# (only make-installed files): add the copied files to those lists, or build_image leaves them out
# (only files make does not list already: build_image fails on a duplicate entry, e.g. NOTICE.xml.gz)
$(call intermediates-dir-for,PACKAGING,vendor)/file_list.txt: PRIVATE_FILES += $(filter-out \
  $(subst $(TARGET_OUT_VENDOR)/,,$(filter $(TARGET_OUT_VENDOR)/%,$(INTERNAL_VENDORIMAGE_FILES))),\
  $(ARCTIC_VENDOR_OVERLAY_FILES) $(ARCTIC_VENDOR_PATCHED_FILES))
$(call intermediates-dir-for,PACKAGING,odm)/file_list.txt: PRIVATE_FILES += $(filter-out \
  $(subst $(TARGET_OUT_ODM)/,,$(filter $(TARGET_OUT_ODM)/%,$(INTERNAL_ODMIMAGE_FILES))),\
  $(ARCTIC_ODM_OVERLAY_FILES) $(ARCTIC_ODM_PATCHED_FILES))

# check_vintf reads the staged partitions directly: run it after the copies (overlaid VINTF
# fragments, patched odm SKU manifests)
arctic_overlay_stamps := $(strip $(foreach n,vendor vendor_patched odm odm_patched,$(arctic_overlay_stamp_$(n))))
ifneq ($(arctic_overlay_stamps),)
$(addprefix $(call intermediates-dir-for,PACKAGING,check_vintf_all)/,\
  check_vintf_vendor.log check_vintf_odm.log check_vintf_compatible.log): $(arctic_overlay_stamps)
endif

endif
