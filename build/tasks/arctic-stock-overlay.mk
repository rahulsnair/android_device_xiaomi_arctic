#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# Stock vendor/odm files whose path is also the install path of an AOSP module that blob modules
# cannot replace (module with a system variant, a prebuilt, or one whose other variants stay in
# make). soong writes an install rule for every module variant, so a second module cannot install
# there. These files are copied over the staged partition after every other install of that
# partition and before its image / file list / target-files are made.
# The copies are not make-installed files, so make never removes them: <stamp>.list records the
# copied paths, and the next run deletes the earlier copies that left the list (unless the build
# installed that path since; its install is newer than the record). check_vintf reads the staged
# tree, so a stale VINTF fragment would otherwise fail it.
# Lists: vendor repo extra-{vendor,odm}/overlay-files.mk.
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
	$$(hide) set -e; if [ -f $$@.list ]; then for f in $$$$(cat $$@.list); do \
	  case " $$(PRIVATE_FILES) " in *" $$$$f "*) continue;; esac; \
	  if [ -e "$$(PRIVATE_DST)/$$$$f" ] && [ ! "$$(PRIVATE_DST)/$$$$f" -nt $$@.list ]; then \
	    echo "arctic: removing stale overlay copy $$$$f"; rm -f "$$(PRIVATE_DST)/$$$$f"; \
	  fi; \
	done; fi
	$$(hide) set -e; for f in $$(PRIVATE_FILES); do \
	  mkdir -p "$$(PRIVATE_DST)/$$$$(dirname $$$$f)"; \
	  cp -f --remove-destination "$$(PRIVATE_SRC)/$$$$f" "$$(PRIVATE_DST)/$$$$f"; \
	done
	$$(hide) mkdir -p $$(dir $$@) && echo $$(PRIVATE_FILES) > $$@.list && touch $$@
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

# The images are built with --input-directory-filter-file <partition>_intermediates/file_list.txt
# (only make-installed files): add the copied files to those lists, or build_image leaves them out
# (only files make does not list already: build_image fails on a duplicate entry, e.g. NOTICE.xml.gz)
$(call intermediates-dir-for,PACKAGING,vendor)/file_list.txt: PRIVATE_FILES += $(filter-out \
  $(subst $(TARGET_OUT_VENDOR)/,,$(filter $(TARGET_OUT_VENDOR)/%,$(INTERNAL_VENDORIMAGE_FILES))),\
  $(ARCTIC_VENDOR_OVERLAY_FILES))
$(call intermediates-dir-for,PACKAGING,odm)/file_list.txt: PRIVATE_FILES += $(filter-out \
  $(subst $(TARGET_OUT_ODM)/,,$(filter $(TARGET_OUT_ODM)/%,$(INTERNAL_ODMIMAGE_FILES))),\
  $(ARCTIC_ODM_OVERLAY_FILES))

# check_vintf reads the staged partitions directly: run it after the copies (overlaid VINTF
# fragments)
arctic_overlay_stamps := $(strip $(foreach n,vendor odm,$(arctic_overlay_stamp_$(n))))
ifneq ($(arctic_overlay_stamps),)
$(addprefix $(call intermediates-dir-for,PACKAGING,check_vintf_all)/,\
  check_vintf_vendor.log check_vintf_odm.log check_vintf_compatible.log): $(arctic_overlay_stamps)
endif

endif
