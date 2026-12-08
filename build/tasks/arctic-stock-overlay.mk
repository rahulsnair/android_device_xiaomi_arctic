#
# SPDX-License-Identifier: Apache-2.0
#
# D5=B (Workdir PLAN.md D26): stock vendor/odm files whose path is also the install path of an
# AOSP module that blob modules cannot replace (module with a system variant, a prebuilt, or one
# whose other variants stay in make). soong writes an install rule for every module variant, so a
# second module cannot install there. These files are copied over the staged partition after every
# other install of that partition and before its image / file list / target-files are made.
# Lists: vendor repo extra-{vendor,odm}/overlay-files.mk (Workdir tools/gen-vendor-blobs.py).
# Included by build/make/core/Makefile after the image rules.

ifeq ($(TARGET_DEVICE),arctic)

# $(1): partition, $(2): staged dir, $(3): files list, $(4): files the stamp must follow,
# $(5): targets that must follow the stamp
define arctic-stock-overlay
arctic_overlay_stamp_$(1) := $$(call intermediates-dir-for,PACKAGING,arctic_stock_overlay)/$(1).stamp
$$(arctic_overlay_stamp_$(1)): PRIVATE_FILES := $(3)
$$(arctic_overlay_stamp_$(1)): PRIVATE_SRC := vendor/xiaomi/arctic/proprietary/$(1)
$$(arctic_overlay_stamp_$(1)): PRIVATE_DST := $(2)
$$(arctic_overlay_stamp_$(1)): $(4) $$(addprefix vendor/xiaomi/arctic/proprietary/$(1)/,$(3))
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
  $(INSTALLED_VENDORIMAGE_TARGET) $(INSTALLED_FILES_FILE_VENDOR) $(BUILT_TARGET_FILES_DIR)))
endif

ifneq ($(strip $(ARCTIC_ODM_OVERLAY_FILES)),)
$(eval $(call arctic-stock-overlay,odm,$(TARGET_OUT_ODM),$(ARCTIC_ODM_OVERLAY_FILES),\
  $(INTERNAL_ODMIMAGE_FILES),\
  $(INSTALLED_ODMIMAGE_TARGET) $(INSTALLED_FILES_FILE_ODM) $(BUILT_TARGET_FILES_DIR)))
endif

endif
