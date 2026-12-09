#!/bin/bash
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# VNDK v33 copies of the libs whose A16 build lost symbols the stock A13 blobs import, renamed to
# <lib>-v33.so (as hardware/lineage/compat/vndk/copy_libs.py does). Run from the device tree.
set -euo pipefail
TOP=$(cd ../../.. && pwd)
PATCHELF=$TOP/prebuilts/extract-tools/linux-x86/bin/patchelf-0_9
V33=$TOP/prebuilts/vndk/v33/arm64
# libstagefright_bufferqueue_helper: GraphicBufferSource::getHGraphicBufferProducer() (V2_0) is
# gone in A16; the stock 32-bit libcodec2_hidl@1.0/1.1 (codec2 service) import it.
for arch in arm; do
  for lib in libstagefright_bufferqueue_helper; do
    dst=compat/v33/$arch/$lib-v33.so
    cp "$V33/arch-$arch-armv8-a/shared/vndk-core/$lib.so" "$dst"
    "$PATCHELF" --set-soname "$lib-v33.so" "$dst"
  done
done
