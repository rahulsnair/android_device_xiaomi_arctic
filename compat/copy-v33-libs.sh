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
copy() {  # arch lib
  mkdir -p "compat/v33/$1"
  dst=compat/v33/$1/$2-v33.so
  cp "$V33/arch-$1-armv8-a/shared/vndk-core/$2.so" "$dst"
  "$PATCHELF" --set-soname "$2-v33.so" "$dst"
}
copy arm libstagefright_bufferqueue_helper
# libui: A16's GraphicBuffer grew from ~0x100 to ~0xd30 bytes; stock blobs allocate GraphicBuffer
# objects themselves (new GraphicBuffer) -> the A16 constructor overran the heap (camera provider
# crashes on p8d-4). All stock libui users, and the v33 bqhelper, get the v33 libui.
for arch in arm arm64; do
  copy $arch libui
  "$PATCHELF" --replace-needed libbase.so libbase-v33.so compat/v33/$arch/libui-v33.so
done
"$PATCHELF" --replace-needed libui.so libui-v33.so compat/v33/arm/libstagefright_bufferqueue_helper-v33.so
"$PATCHELF" --replace-needed libstagefright_foundation.so libstagefright_foundation-v33.so compat/v33/arm/libstagefright_bufferqueue_helper-v33.so
# libtinyxml2: A16's newer tinyxml2 changed the class layout; stock users crash parsing XML
# (enhance.unisoc.so VersionXmlParser, cplog_svc-service: null deref on p8d)
copy arm libtinyxml2
copy arm64 libtinyxml2
# libssl: BoringSSL changed struct layouts (ASN1_ITEM 56 -> 48 bytes); stock libcrypto users go to
# libcrypto-v33 (hardware/lineage/compat), so their libssl must use it too
for arch in arm arm64; do
  copy $arch libssl
  "$PATCHELF" --replace-needed libcrypto.so libcrypto-v33.so compat/v33/$arch/libssl-v33.so
done
