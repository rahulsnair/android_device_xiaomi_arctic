#
# SPDX-License-Identifier: Apache-2.0
#
# D5=B (Workdir PLAN.md D26): stock vendor files whose path is also the install path of an AOSP
# module with a system variant (vendor_available HIDL/AIDL libs, libtinyalsa, ...). soong writes
# an install rule for every module variant, so a second module cannot install there, and a vendor
# prebuilt cannot replace a module that also has a system variant ("partition is different").
# These files are copied over the staged vendor tree after every other vendor install and before
# vendor.img / the vendor file list are made. List: vendor repo extra-vendor/overlay-files.mk
# (Workdir tools/gen-vendor-blobs.py). Included by build/make/core/Makefile after the image rules.

ifeq ($(TARGET_DEVICE),arctic)
-include vendor/xiaomi/arctic/extra-vendor/overlay-files.mk
ifneq ($(strip $(ARCTIC_VENDOR_OVERLAY_FILES)),)
arctic_overlay_src := vendor/xiaomi/arctic/proprietary/vendor
arctic_overlay_stamp := $(call intermediates-dir-for,PACKAGING,arctic_stock_overlay)/vendor.stamp
$(arctic_overlay_stamp): PRIVATE_FILES := $(ARCTIC_VENDOR_OVERLAY_FILES)
$(arctic_overlay_stamp): PRIVATE_SRC := $(arctic_overlay_src)
$(arctic_overlay_stamp): PRIVATE_DST := $(TARGET_OUT_VENDOR)
$(arctic_overlay_stamp): $(filter-out $(vendor_linker_config_file),$(INTERNAL_VENDORIMAGE_FILES)) \
        $(addprefix $(arctic_overlay_src)/,$(ARCTIC_VENDOR_OVERLAY_FILES))
	@echo "arctic: copying $(words $(PRIVATE_FILES)) stock files over the staged vendor"
	$(hide) set -e; for f in $(PRIVATE_FILES); do \
	  mkdir -p "$(PRIVATE_DST)/$$(dirname $$f)"; \
	  cp -f --remove-destination "$(PRIVATE_SRC)/$$f" "$(PRIVATE_DST)/$$f"; \
	done
	$(hide) mkdir -p $(dir $@) && touch $@

$(INSTALLED_VENDORIMAGE_TARGET) $(INSTALLED_FILES_FILE_VENDOR) $(BUILT_TARGET_FILES_DIR): $(arctic_overlay_stamp)
endif
endif
