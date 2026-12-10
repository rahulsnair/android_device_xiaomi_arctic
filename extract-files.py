#!/usr/bin/env -S PYTHONPATH=../../../tools/extract-utils python3
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

import os
from functools import partial

from extract_utils.fixups_blob import (
    blob_fixup,
    blob_fixups_user_type,
)
from extract_utils.fixups_lib import (
    lib_fixup_remove,
    lib_fixups,
    lib_fixups_user_type,
)
from extract_utils.main import (
    ExtractUtils,
    ExtractUtilsModule,
)
from extract_utils.makefiles import (
    MakefilesCtx,
    ProductPackagesCtx,
)


def add_user_root(*services: str) -> blob_fixup:
    # Stock services without a user line run as root; A16's host_init_verifier
    # rejects that implicit root, so state it (after the service line and its
    # \ continuations; idempotent, as extraction may reuse a fixed-up copy).
    names = '|'.join(services)
    return blob_fixup().regex_replace(
        rf'(?m)^(service (?:{names}) (?:[^\n]*\\\n)*[^\n]*(?<!\\)\n)'
        r'(?!    user root\n)',
        r'\1    user root\n',
    )


def lib_fixup_arctic_suffix(lib: str, *args, **kwargs) -> str:
    return f'{lib}_arctic'


lib_fixups: lib_fixups_user_type = {
    **lib_fixups,
    # stock libs named like an AOSP module: module <name>_arctic, installed
    # under the stock name
    (
        'libdav1d',
        'libvibrator',
    ): lib_fixup_arctic_suffix,
    # no module to depend on: the stock libOpenCL symlink, and frozen AIDL libs
    # of the AOSP build (device.mk; soong's AIDL version check refuses them as
    # deps of prebuilts)
    (
        'android.hardware.biometrics.common-V2-ndk',
        'android.hardware.biometrics.fingerprint-V2-ndk',
        'android.hardware.graphics.allocator-V1-ndk',
        'android.hardware.graphics.common-V3-ndk',
        'android.hardware.neuralnetworks-V4-ndk',
        'android.hardware.security.keymint-V1-ndk',
        'android.hardware.weaver-V2-ndk',
        'android.media.audio.common.types-V1-cpp',
        'android.system.keystore2-V1-ndk',
        'libOpenCL',
        'vendor.nxp.nxpnfc_aidl-V1-ndk',
    ): lib_fixup_remove,
}


# Stock A13 blobs on the A16 vendor variants of the former VNDK libs: symbols
# the A16 builds no longer export.
# libbase: WriteStringToFd, Trim, Basename, Join<vector<string>, char>
libbase_v33 = ('libbase.so', 'libbase-v33.so')

blob_fixups: blob_fixups_user_type = {
    (
        'vendor/bin/hw/vendor.sprd.hardware.broadcastradio@2.0-service',
        'vendor/bin/pnscr',
        'vendor/bin/sprdstorageproxyd',
        'vendor/bin/systemDebuggerd',
        'vendor/lib/libavservices_minijail-v33.so',
        'vendor/lib64/nfc_nci_nxp_snxxx-v33.so',
    ): blob_fixup().replace_needed(*libbase_v33),
    (
        'vendor/lib/hw/android.hardware.graphics.allocator@4.0-impl-arm.so',
        'vendor/lib/hw/android.hardware.graphics.mapper@4.0-impl-arm.so',
        'vendor/lib64/hw/android.hardware.graphics.allocator@4.0-impl-arm.so',
        'vendor/lib64/hw/android.hardware.graphics.mapper@4.0-impl-arm.so',
    ): blob_fixup().replace_needed(*libbase_v33),  # libdmabufheap's Join comes from libbase too
    (
        'vendor/lib/libcodec2_hidl@1.0-v33.so',
        'vendor/lib/libcodec2_hidl@1.1-v33.so',
    ): blob_fixup()
        .replace_needed(*libbase_v33)
        # GraphicBufferSource::getHGraphicBufferProducer() (V2_0): device tree compat/
        .replace_needed('libstagefright_bufferqueue_helper.so',
                        'libstagefright_bufferqueue_helper-v33.so')
        .replace_needed('libcodec2_hidl_plugin.so', 'libcodec2_hidl_plugin-v33.so'),
    # libstagefright_foundation: A16's AHandler::deliverMessage locks a mutex the A13 class layout does not
    # have; the Unisoc codec2 components subclass AHandler -> deadlock after the first session (video
    # recording: codec2 service binder pool stuck). hardware/lineage/compat v33 copy.
    (
        'odm/lib/libcodec2_unisoc_avcdec_secure.so',
        'odm/lib/libcodec2_unisoc_avcenc_secure.so',
        'odm/lib/libcodec2_unisoc_hevcdec_secure.so',
        'odm/lib/libcodec2_unisoc_vp9dec_secure.so',
        'vendor/bin/cam_als_tool',
        'vendor/bin/hw/android.hardware.biometrics.fingerprint-service',
        'vendor/lib64/hw/displayfeature.default.so',
        'vendor/lib64/libaudioclient_aidl_conversion-v33.so',
        'vendor/lib64/libcamera2ndk_vendor.so',
        'vendor/lib64/libcodec2_unisoc_common.so',
        'vendor/lib64/libcodec2_unisoc_imaadpcm.so',
        'vendor/lib64/libcodec2_vndk-v33.so',
        'vendor/lib64/libDispatchAdap.so',
        'vendor/lib64/libmisoundfx_hidl_ext.so',
        'vendor/lib64/libsfplugin_ccodec_utils-v33.so',
        'vendor/lib64/sensors.camera.light.so',
        'vendor/lib/hw/displayfeature.default.so',
        'vendor/lib/libaudioclient_aidl_conversion-v33.so',
        'vendor/lib/libcamera2ndk_vendor.so',
        'vendor/lib/libcodec2_unisoc_av1dec.so',
        'vendor/lib/libcodec2_unisoc_avcdec.so',
        'vendor/lib/libcodec2_unisoc_avcenc.so',
        'vendor/lib/libcodec2_unisoc_common.so',
        'vendor/lib/libcodec2_unisoc_h263dec.so',
        'vendor/lib/libcodec2_unisoc_h263enc.so',
        'vendor/lib/libcodec2_unisoc_hevcdec.so',
        'vendor/lib/libcodec2_unisoc_hevcenc.so',
        'vendor/lib/libcodec2_unisoc_imaadpcm.so',
        'vendor/lib/libcodec2_unisoc_jpegdec.so',
        'vendor/lib/libcodec2_unisoc_jpegenc.so',
        'vendor/lib/libcodec2_unisoc_mp3dec_L1.so',
        'vendor/lib/libcodec2_unisoc_mp3dec_L2.so',
        'vendor/lib/libcodec2_unisoc_mp3dec.so',
        'vendor/lib/libcodec2_unisoc_mp3enc.so',
        'vendor/lib/libcodec2_unisoc_mpeg4dec.so',
        'vendor/lib/libcodec2_unisoc_mpeg4enc.so',
        'vendor/lib/libcodec2_unisoc_vp8dec.so',
        'vendor/lib/libcodec2_unisoc_vp9dec.so',
        'vendor/lib/libcodec2_vndk-v33.so',
        'vendor/lib/libDispatchAdap.so',
        'vendor/lib/libmisoundfx_hidl_ext.so',
        'vendor/lib/libsfplugin_ccodec_utils-v33.so',
        'vendor/lib/sensors.camera.light.so',
    ): blob_fixup().replace_needed('libstagefright_foundation.so', 'libstagefright_foundation-v33.so'),
    # libui: A16's GraphicBuffer is ~0xd30 bytes (v33 ~0x100) and the stock blobs construct it
    # themselves -> heap overrun (camera provider crash). v33 libui also keeps the symbols
    # these blobs import that A16 libui dropped.
    (
        'odm/bin/hw/vendor.xiaomi.sensor.citsensorservice.aidl',
        'odm/bin/mrmd_trusty',
        'odm/lib64/liblwp3rdnodes.so',
        'odm/lib64/libmiriskmanager_trusty.so',
        'odm/lib64/libtuneconnector.so',
        'odm/lib/libcodec2_unisoc_avcdec_secure.so',
        'odm/lib/libcodec2_unisoc_avcenc_secure.so',
        'odm/lib/libcodec2_unisoc_hevcdec_secure.so',
        'odm/lib/libcodec2_unisoc_vp9dec_secure.so',
        'odm/lib/liblwp3rdnodes.so',
        'odm/lib/libtuneconnector.so',
        'vendor/bin/cam_als_tool',
        'vendor/bin/hw/android.hardware.neuralnetworks@aidl-service-armnn-gpu',
        'vendor/lib64/hw/camera.unisoc.so',
        'vendor/lib64/hw/dpu.unisoc.so',
        'vendor/lib64/hw/gsp.unisoc.so',
        'vendor/lib64/hw/hwcomposer.unisoc.so',
        'vendor/lib64/libcamcalitestcore.so',
        'vendor/lib64/libcodec2_unisoc_common.so',
        'vendor/lib64/libcodec2_unisoc_deintl.so',
        'vendor/lib64/libcodec2_unisoc_imaadpcm.so',
        'vendor/lib64/libcodec2_vndk-v33.so',
        'vendor/lib64/libDispatchAdap.so',
        'vendor/lib64/libidispatchsm.so',
        'vendor/lib64/libidispatch.so',
        'vendor/lib64/libiss.so',
        'vendor/lib64/liblightweightpipeline.so',
        'vendor/lib64/liblte.so',
        'vendor/lib64/liblwpAdapter.so',
        'vendor/lib64/liblwpcommon.so',
        'vendor/lib64/liblwphwnodes.so',
        'vendor/lib64/liblwppipelinesim.so',
        'vendor/lib64/liblwpswnodes.dummy.so',
        'vendor/lib64/liblwpswnodes.so',
        'vendor/lib64/liblwptrigger.so',
        'vendor/lib64/libmotiondetect.so',
        'vendor/lib64/libmulticam.so',
        'vendor/lib64/libomx_deintl_hw_sprd.so',
        'vendor/lib64/libsprdaisfnradapter.so',
        'vendor/lib64/libsprdcamalgassist.so',
        'vendor/lib64/libsprdeisadapter.so',
        'vendor/lib64/libsprdhdradapter.so',
        'vendor/lib64/libsprd_ps_switcher.so',
        'vendor/lib64/libsprd_register_ps.so',
        'vendor/lib64/libsprdwarpadapter.so',
        'vendor/lib64/libstagefright_hdcp.so',
        'vendor/lib64/lwpPolicy/libcamHFP.so',
        'vendor/lib64/lwpPolicy/libcamMRPP.so',
        'vendor/lib64/lwpPolicy/libcamMXPP.so',
        'vendor/lib64/lwpPolicy/libcamNZ.so',
        'vendor/lib64/lwpPolicy/libcamPP.so',
        'vendor/lib64/lwpPolicy/libcamPTC.so',
        'vendor/lib64/lwpPolicy/libcamSFBSP.so',
        'vendor/lib64/lwpPolicy/libcamSRSP.so',
        'vendor/lib64/lwpPolicy/libcamVMRPP.so',
        'vendor/lib64/sensors.camera.light.so',
        'vendor/lib/hw/camera.unisoc.so',
        'vendor/lib/hw/dpu.unisoc.so',
        'vendor/lib/hw/gsp.unisoc.so',
        'vendor/lib/hw/hwcomposer.unisoc.so',
        'vendor/lib/libcamcalitestcore.so',
        'vendor/lib/libcodec2_hidl@1.0-v33.so',
        'vendor/lib/libcodec2_hidl@1.1-v33.so',
        'vendor/lib/libcodec2_unisoc_av1dec.so',
        'vendor/lib/libcodec2_unisoc_avcdec.so',
        'vendor/lib/libcodec2_unisoc_avcenc.so',
        'vendor/lib/libcodec2_unisoc_common.so',
        'vendor/lib/libcodec2_unisoc_deintl.so',
        'vendor/lib/libcodec2_unisoc_h263dec.so',
        'vendor/lib/libcodec2_unisoc_h263enc.so',
        'vendor/lib/libcodec2_unisoc_hevcdec.so',
        'vendor/lib/libcodec2_unisoc_hevcenc.so',
        'vendor/lib/libcodec2_unisoc_imaadpcm.so',
        'vendor/lib/libcodec2_unisoc_jpegdec.so',
        'vendor/lib/libcodec2_unisoc_jpegenc.so',
        'vendor/lib/libcodec2_unisoc_mp3dec_L1.so',
        'vendor/lib/libcodec2_unisoc_mp3dec_L2.so',
        'vendor/lib/libcodec2_unisoc_mp3dec.so',
        'vendor/lib/libcodec2_unisoc_mp3enc.so',
        'vendor/lib/libcodec2_unisoc_mpeg4dec.so',
        'vendor/lib/libcodec2_unisoc_mpeg4enc.so',
        'vendor/lib/libcodec2_unisoc_vp8dec.so',
        'vendor/lib/libcodec2_unisoc_vp9dec.so',
        'vendor/lib/libcodec2_vndk-v33.so',
        'vendor/lib/libDispatchAdap.so',
        'vendor/lib/libidispatchsm.so',
        'vendor/lib/libidispatch.so',
        'vendor/lib/libiss.so',
        'vendor/lib/liblightweightpipeline.so',
        'vendor/lib/liblte.so',
        'vendor/lib/liblwpAdapter.so',
        'vendor/lib/liblwpcommon.so',
        'vendor/lib/liblwphwnodes.so',
        'vendor/lib/liblwppipelinesim.so',
        'vendor/lib/liblwpswnodes.dummy.so',
        'vendor/lib/liblwpswnodes.so',
        'vendor/lib/liblwptrigger.so',
        'vendor/lib/libmotiondetect.so',
        'vendor/lib/libmulticam.so',
        'vendor/lib/libomx_deintl_hw_sprd.so',
        'vendor/lib/libsprdaisfnradapter.so',
        'vendor/lib/libsprdcamalgassist.so',
        'vendor/lib/libsprdeisadapter.so',
        'vendor/lib/libsprdhdradapter.so',
        'vendor/lib/libsprd_ps_switcher.so',
        'vendor/lib/libsprd_register_ps.so',
        'vendor/lib/libsprdwarpadapter.so',
        'vendor/lib/libstagefright_hdcp.so',
        'vendor/lib/lwpPolicy/libcamHFP.so',
        'vendor/lib/lwpPolicy/libcamMRPP.so',
        'vendor/lib/lwpPolicy/libcamMXPP.so',
        'vendor/lib/lwpPolicy/libcamNZ.so',
        'vendor/lib/lwpPolicy/libcamPP.so',
        'vendor/lib/lwpPolicy/libcamPTC.so',
        'vendor/lib/lwpPolicy/libcamSFBSP.so',
        'vendor/lib/lwpPolicy/libcamSRSP.so',
        'vendor/lib/lwpPolicy/libcamVMRPP.so',
        'vendor/lib/sensors.camera.light.so',
    ): blob_fixup().replace_needed('libui.so', 'libui-v33.so'),
    # BoringSSL: struct layouts changed since v33 (ASN1_ITEM 56 -> 48 bytes; the stock keymaster/
    # keymint libs and hostapd/wpa_supplicant build their own ASN.1 templates): every stock user
    # gets the v33 libcrypto/libssl
    (
        'odm/lib/liboemcrypto.so',
        'odm/lib64/liboemcrypto.so',
        'vendor/lib/libteec.so',
        'vendor/lib/libteecPlatform.so',
        'vendor/lib/libwvaidl.so',
        'vendor/lib64/libcppbor_external-v33.so',
        'vendor/lib64/libcppcose_rkp-v33.so',
        'vendor/lib64/libkeymaster_portable-v33.so',
        'vendor/lib64/libkeymint-v33.so',
        'vendor/lib64/libkeystore-engine-wifi-hidl-v33.so',
        'vendor/lib64/libpuresoftkeymasterdevice-v33.so',
        'vendor/lib64/libteec.so',
        'vendor/lib64/libteecPlatform.so',
    ): blob_fixup().replace_needed('libcrypto.so', 'libcrypto-v33.so'),
    (
        'vendor/bin/hw/hostapd',
        'vendor/bin/hw/wpa_supplicant',
        'vendor/bin/mi_thermald',
        'vendor/lib/libgnssmgt.so',
        'vendor/lib/libsupl.so',
        'vendor/lib64/libgnssmgt.so',
        'vendor/lib64/libsupl.so',
    ): blob_fixup()
        .replace_needed('libcrypto.so', 'libcrypto-v33.so')
        .replace_needed('libssl.so', 'libssl-v33.so'),
    # tinyxml2: A16's newer version changed the class layout (stock XML parsers crashed)
    (
        'odm/bin/hw/vendor.xiaomi.sensor.citsensorservice.aidl',
        'vendor/bin/hw/vendor.sprd.hardware.cplog_svc-service',
        'vendor/bin/lightsensor',
        'vendor/lib64/android.hardware.camera.provider@2.4-external-sprd.so',
        'vendor/lib64/camera.device@3.4-external-impl-sprd.so',
        'vendor/lib64/camera.device@3.5-external-impl-sprd.so',
        'vendor/lib64/camera.device@3.6-external-impl-sprd.so',
        'vendor/lib64/camera.device@3.6-impl-sprd.so',
        'vendor/lib64/camera.device@3.7-impl-sprd.so',
        'vendor/lib64/hw/android.hardware.camera.provider@2.4-impl-sprd.so',
        'vendor/lib64/hw/displayfeature.default.so',
        'vendor/lib64/hw/enhance.unisoc.so',
        'vendor/lib64/hw/vendor.sprd.hardware.thermal@2.0-impl.so',
        'vendor/lib64/libimpl-ril.so',
        'vendor/lib64/libril-private.so',
        'vendor/lib/android.hardware.camera.provider@2.4-external-sprd.so',
        'vendor/lib/camera.device@3.4-external-impl-sprd.so',
        'vendor/lib/camera.device@3.5-external-impl-sprd.so',
        'vendor/lib/camera.device@3.6-external-impl-sprd.so',
        'vendor/lib/hw/android.hardware.camera.provider@2.4-impl-sprd.so',
        'vendor/lib/hw/displayfeature.default.so',
        'vendor/lib/hw/enhance.unisoc.so',
        'vendor/lib/hw/vendor.sprd.hardware.thermal@2.0-impl.so',
        'vendor/lib/libimpl-ril.so',
        'vendor/lib/libril-private.so',
    ): blob_fixup().replace_needed('libtinyxml2.so', 'libtinyxml2-v33.so'),
    # IRemotelyProvisionedComponent moved from keymint-V2-ndk to android.hardware.security.rkp
    # (same C++ namespace); the stock V2 hash 207c9f21... is rkp V2
    (
        'vendor/bin/hw/android.hardware.security.keymint@2.0-unisoc.service.trusty',
        'vendor/lib64/libkeymint-v33.so',
    ): blob_fixup()
        .add_needed('android.hardware.security.rkp-V2-ndk.so')
        .replace_needed('lib_android_keymaster_keymint_utils.so', 'lib_android_keymaster_keymint_utils-v33.so'),
    # SetTaskProfiles(int, const vector<string>&, bool)
    'vendor/bin/hw/vendor.unisoc.hardware.power-service': blob_fixup()
        .add_needed('libprocessgroup_shim.so'),
    # Stock copies of AOSP libs kept as <name>-v33.so (FIX_SONAME in the lists; no ABI promise from
    # A13 to A16): their stock users load them by that name
    (
        'vendor/lib/android.hardware.audio.common@7.0-util-v33.so',
        'vendor/lib/android.hardware.audio@7.0-util-v33.so',
        'vendor/lib/libsprdaudiohal@7.0.so',
        'vendor/lib64/android.hardware.audio.common@7.0-util-v33.so',
        'vendor/lib64/android.hardware.audio@7.0-util-v33.so',
        'vendor/lib64/libsprdaudiohal@7.0.so',
    ): blob_fixup()
        .replace_needed('android.hardware.audio.common-util.so', 'android.hardware.audio.common-util-v33.so'),
    (
        'vendor/lib/android.hardware.audio@7.0-util-v33.so',
        'vendor/lib/libsprdaudiohal@7.0.so',
        'vendor/lib64/android.hardware.audio@7.0-util-v33.so',
        'vendor/lib64/libsprdaudiohal@7.0.so',
    ): blob_fixup()
        .replace_needed('android.hardware.audio.common@7.0-util.so', 'android.hardware.audio.common@7.0-util-v33.so'),
    (
        'vendor/lib/android.hardware.sensors@2.X-sprd_subhal.so',
        'vendor/lib/sensors.camera.light.so',
        'vendor/lib/sensors.dynamic_sensor_subhal.so',
        'vendor/lib/sensors.touch.detect.so',
        'vendor/lib64/android.hardware.sensors@2.X-sprd_subhal.so',
        'vendor/lib64/sensors.camera.light.so',
        'vendor/lib64/sensors.dynamic_sensor_subhal.so',
        'vendor/lib64/sensors.touch.detect.so',
    ): blob_fixup()
        .replace_needed('android.hardware.sensors@2.0-ScopedWakelock.so', 'android.hardware.sensors@2.0-ScopedWakelock-v33.so'),
    (
        'vendor/lib/libaudioclient_aidl_conversion-v33.so',
        'vendor/lib/libaudiofoundation-v33.so',
        'vendor/lib64/libaudioclient_aidl_conversion-v33.so',
        'vendor/lib64/libaudiofoundation-v33.so',
    ): blob_fixup()
        .replace_needed('audioclient-types-aidl-cpp.so', 'audioclient-types-aidl-cpp-v33.so'),
    (
        'vendor/lib/libsprdaudiohal@7.0.so',
        'vendor/lib64/libsprdaudiohal@7.0.so',
    ): blob_fixup()
        .replace_needed('android.hardware.audio@7.0-util.so', 'android.hardware.audio@7.0-util-v33.so')
        .replace_needed('av-types-aidl-cpp.so', 'av-types-aidl-cpp-v33.so')
        .replace_needed('libaudiofoundation.so', 'libaudiofoundation-v33.so'),
    (
        'vendor/lib64/android.hardware.camera.provider@2.5-legacy-sprd.so',
        'vendor/lib64/android.hardware.camera.provider@2.6-legacy-sprd.so',
        'vendor/lib64/camera.device@3.3-impl-v33.so',
        'vendor/lib64/camera.device@3.4-impl-v33.so',
        'vendor/lib64/camera.device@3.5-impl-v33.so',
    ): blob_fixup()
        .replace_needed('camera.device@3.2-impl.so', 'camera.device@3.2-impl-v33.so'),
    (
        'vendor/lib64/android.hardware.camera.provider@2.5-legacy-sprd.so',
        'vendor/lib64/android.hardware.camera.provider@2.6-legacy-sprd.so',
        'vendor/lib64/camera.device@3.4-impl-v33.so',
        'vendor/lib64/camera.device@3.5-impl-v33.so',
    ): blob_fixup()
        .replace_needed('camera.device@3.3-impl.so', 'camera.device@3.3-impl-v33.so'),
    (
        'vendor/lib64/android.hardware.camera.provider@2.5-legacy-sprd.so',
        'vendor/lib64/android.hardware.camera.provider@2.6-legacy-sprd.so',
        'vendor/lib64/camera.device@3.5-impl-v33.so',
    ): blob_fixup()
        .replace_needed('camera.device@3.4-impl.so', 'camera.device@3.4-impl-v33.so'),
    (
        'vendor/lib64/android.hardware.camera.provider@2.5-legacy-sprd.so',
        'vendor/lib64/android.hardware.camera.provider@2.6-legacy-sprd.so',
    ): blob_fixup()
        .replace_needed('camera.device@3.5-impl.so', 'camera.device@3.5-impl-v33.so'),
    (
        'vendor/lib/audioclient-types-aidl-cpp-v33.so',
        'vendor/lib/libaudioclient_aidl_conversion-v33.so',
        'vendor/lib64/audioclient-types-aidl-cpp-v33.so',
        'vendor/lib64/libaudioclient_aidl_conversion-v33.so',
    ): blob_fixup()
        .replace_needed('framework-permission-aidl-cpp.so', 'framework-permission-aidl-cpp-v33.so'),
    (
        'vendor/lib/hw/audio.primary.ums9230.so',
    ): blob_fixup()
        .replace_needed('libalsautils.so', 'libalsautils-v33.so'),
    (
        'vendor/lib/libaudiofoundation-v33.so',
        'vendor/lib64/libaudiofoundation-v33.so',
    ): blob_fixup()
        .replace_needed('libaudioclient_aidl_conversion.so', 'libaudioclient_aidl_conversion-v33.so'),
    (
        'vendor/lib/android.hardware.bluetooth.audio-impl.so',
        'vendor/lib/btaudio_offload_if.so',
        'vendor/lib/hw/audio.bluetooth.default.so',
        'vendor/lib/libbluetooth_audio_session.so',
        'vendor/lib64/android.hardware.bluetooth.audio-impl.so',
        'vendor/lib64/btaudio_offload_if.so',
        'vendor/lib64/hw/audio.bluetooth.default.so',
        'vendor/lib64/libbluetooth_audio_session.so',
    ): blob_fixup()
        .replace_needed('libbluetooth_audio_session_aidl.so', 'libbluetooth_audio_session_aidl-v33.so'),
    (
        'vendor/bin/hw/android.hardware.media.c2@1.1-unisoc-service',
        'vendor/lib/libcodec2_hidl@1.1-v33.so',
    ): blob_fixup()
        .replace_needed('libcodec2_hidl@1.0.so', 'libcodec2_hidl@1.0-v33.so'),
    (
        'vendor/bin/hw/android.hardware.media.c2@1.1-unisoc-service',
    ): blob_fixup()
        .replace_needed('libavservices_minijail.so', 'libavservices_minijail-v33.so')
        .replace_needed('libcodec2_hidl@1.1.so', 'libcodec2_hidl@1.1-v33.so'),
    (
        'odm/lib/libcodec2_unisoc_avcdec_secure.so',
        'odm/lib/libcodec2_unisoc_avcenc_secure.so',
        'odm/lib/libcodec2_unisoc_hevcdec_secure.so',
        'odm/lib/libcodec2_unisoc_vp9dec_secure.so',
        'vendor/bin/hw/android.hardware.media.c2@1.1-unisoc-service',
        'vendor/lib/libcodec2_hidl@1.0-v33.so',
        'vendor/lib/libcodec2_hidl@1.1-v33.so',
        'vendor/lib/libcodec2_hidl_plugin-v33.so',
        'vendor/lib/libcodec2_unisoc_av1dec.so',
        'vendor/lib/libcodec2_unisoc_avcdec.so',
        'vendor/lib/libcodec2_unisoc_avcenc.so',
        'vendor/lib/libcodec2_unisoc_common.so',
        'vendor/lib/libcodec2_unisoc_deintl.so',
        'vendor/lib/libcodec2_unisoc_h263dec.so',
        'vendor/lib/libcodec2_unisoc_h263enc.so',
        'vendor/lib/libcodec2_unisoc_hevcdec.so',
        'vendor/lib/libcodec2_unisoc_hevcenc.so',
        'vendor/lib/libcodec2_unisoc_imaadpcm.so',
        'vendor/lib/libcodec2_unisoc_jpegdec.so',
        'vendor/lib/libcodec2_unisoc_jpegenc.so',
        'vendor/lib/libcodec2_unisoc_mp3dec.so',
        'vendor/lib/libcodec2_unisoc_mp3dec_L1.so',
        'vendor/lib/libcodec2_unisoc_mp3dec_L2.so',
        'vendor/lib/libcodec2_unisoc_mp3enc.so',
        'vendor/lib/libcodec2_unisoc_mpeg4dec.so',
        'vendor/lib/libcodec2_unisoc_mpeg4enc.so',
        'vendor/lib/libcodec2_unisoc_store.so',
        'vendor/lib/libcodec2_unisoc_vp8dec.so',
        'vendor/lib/libcodec2_unisoc_vp9dec.so',
        'vendor/lib/libsfplugin_ccodec_utils-v33.so',
        'vendor/lib64/libcodec2_unisoc_common.so',
        'vendor/lib64/libcodec2_unisoc_deintl.so',
        'vendor/lib64/libcodec2_unisoc_imaadpcm.so',
        'vendor/lib64/libcodec2_unisoc_store.so',
        'vendor/lib64/libsfplugin_ccodec_utils-v33.so',
    ): blob_fixup()
        .replace_needed('libcodec2_vndk.so', 'libcodec2_vndk-v33.so'),
    (
        'vendor/lib64/libcppcose_rkp-v33.so',
        'vendor/lib64/libkeymaster_portable-v33.so',
        'vendor/lib64/libkeymint-v33.so',
        'vendor/lib64/libpuresoftkeymasterdevice-v33.so',
    ): blob_fixup()
        .replace_needed('libcppbor_external.so', 'libcppbor_external-v33.so'),
    (
        'vendor/lib64/libkeymaster_portable-v33.so',
        'vendor/lib64/libpuresoftkeymasterdevice-v33.so',
    ): blob_fixup()
        .replace_needed('libcppcose_rkp.so', 'libcppcose_rkp-v33.so'),
    (
        'odm/bin/hw/vendor.xiaomi.sensor.citsensorservice.aidl',
        'vendor/lib/hw/android.hardware.graphics.allocator@4.0-impl-arm.so',
        'vendor/lib/hw/android.hardware.graphics.mapper@4.0-impl-arm.so',
        'vendor/lib/hw/displayfeature.default.so',
        'vendor/lib/hw/dpu.unisoc.so',
        'vendor/lib/hw/gsp.unisoc.so',
        'vendor/lib/hw/hwcomposer.unisoc.so',
        'vendor/lib/libMiDispDevManager.so',
        'vendor/lib64/hw/android.hardware.graphics.allocator@4.0-impl-arm.so',
        'vendor/lib64/hw/android.hardware.graphics.mapper@4.0-impl-arm.so',
        'vendor/lib64/hw/displayfeature.default.so',
        'vendor/lib64/hw/dpu.unisoc.so',
        'vendor/lib64/hw/gsp.unisoc.so',
        'vendor/lib64/hw/hwcomposer.unisoc.so',
        'vendor/lib64/libMiDispDevManager.so',
    ): blob_fixup()
        .replace_needed('libdrm.so', 'libdrm-v33.so'),
    (
        'vendor/bin/hw/android.hardware.security.keymint@2.0-unisoc.service.trusty',
        'vendor/lib64/libkeymint-v33.so',
        'vendor/lib64/libpuresoftkeymasterdevice-v33.so',
    ): blob_fixup()
        .replace_needed('libkeymaster_messages.so', 'libkeymaster_messages-v33.so'),
    (
        'vendor/lib64/libkeymint-v33.so',
        'vendor/lib64/libpuresoftkeymasterdevice-v33.so',
        'vendor/lib64/libsoft_attestation_cert-v33.so',
    ): blob_fixup()
        .replace_needed('libkeymaster_portable.so', 'libkeymaster_portable-v33.so'),
    (
        'vendor/bin/hw/android.hardware.security.keymint@2.0-unisoc.service.trusty',
    ): blob_fixup()
        .replace_needed('libkeymint.so', 'libkeymint-v33.so'),
    (
        'vendor/bin/hw/wpa_supplicant',
    ): blob_fixup()
        .replace_needed('libkeystore-engine-wifi-hidl.so', 'libkeystore-engine-wifi-hidl-v33.so'),
    (
        'vendor/bin/hw/hostapd',
        'vendor/bin/hw/wpa_supplicant',
    ): blob_fixup()
        .replace_needed('libkeystore-wifi-hidl.so', 'libkeystore-wifi-hidl-v33.so'),
    (
        'vendor/lib/camera.device@3.2-impl-sprd.so',
        'vendor/lib64/camera.device@3.2-impl-sprd.so',
    ): blob_fixup()
        .replace_needed('libmemunreachable.so', 'libmemunreachable-v33.so'),
    (
        'vendor/lib64/libkeymint-v33.so',
    ): blob_fixup()
        .replace_needed('libpuresoftkeymasterdevice.so', 'libpuresoftkeymasterdevice-v33.so'),
    (
        'odm/lib/libcodec2_unisoc_avcdec_secure.so',
        'odm/lib/libcodec2_unisoc_avcenc_secure.so',
        'odm/lib/libcodec2_unisoc_hevcdec_secure.so',
        'odm/lib/libcodec2_unisoc_vp9dec_secure.so',
        'vendor/lib/libcodec2_unisoc_av1dec.so',
        'vendor/lib/libcodec2_unisoc_avcdec.so',
        'vendor/lib/libcodec2_unisoc_avcenc.so',
        'vendor/lib/libcodec2_unisoc_common.so',
        'vendor/lib/libcodec2_unisoc_h263dec.so',
        'vendor/lib/libcodec2_unisoc_h263enc.so',
        'vendor/lib/libcodec2_unisoc_hevcdec.so',
        'vendor/lib/libcodec2_unisoc_hevcenc.so',
        'vendor/lib/libcodec2_unisoc_imaadpcm.so',
        'vendor/lib/libcodec2_unisoc_jpegdec.so',
        'vendor/lib/libcodec2_unisoc_jpegenc.so',
        'vendor/lib/libcodec2_unisoc_mp3dec.so',
        'vendor/lib/libcodec2_unisoc_mp3dec_L1.so',
        'vendor/lib/libcodec2_unisoc_mp3dec_L2.so',
        'vendor/lib/libcodec2_unisoc_mp3enc.so',
        'vendor/lib/libcodec2_unisoc_mpeg4dec.so',
        'vendor/lib/libcodec2_unisoc_mpeg4enc.so',
        'vendor/lib/libcodec2_unisoc_vp8dec.so',
        'vendor/lib/libcodec2_unisoc_vp9dec.so',
        'vendor/lib64/libcodec2_unisoc_common.so',
        'vendor/lib64/libcodec2_unisoc_imaadpcm.so',
    ): blob_fixup()
        .replace_needed('libsfplugin_ccodec_utils.so', 'libsfplugin_ccodec_utils-v33.so'),
    (
        'vendor/lib/libaudioclient_aidl_conversion-v33.so',
        'vendor/lib64/libaudioclient_aidl_conversion-v33.so',
    ): blob_fixup()
        .replace_needed('libshmemcompat.so', 'libshmemcompat-v33.so'),
    (
        'vendor/lib/libshmemcompat-v33.so',
        'vendor/lib64/libshmemcompat-v33.so',
    ): blob_fixup()
        .replace_needed('libshmemutil.so', 'libshmemutil-v33.so'),
    (
        'vendor/lib64/libpuresoftkeymasterdevice-v33.so',
    ): blob_fixup()
        .replace_needed('libsoft_attestation_cert.so', 'libsoft_attestation_cert-v33.so'),
    (
        'vendor/lib/libcodec2_hidl@1.0-v33.so',
        'vendor/lib/libcodec2_hidl@1.1-v33.so',
        'vendor/lib/libcodec2_vndk-v33.so',
        'vendor/lib64/libcodec2_vndk-v33.so',
    ): blob_fixup()
        .replace_needed('libstagefright_bufferpool@2.0.1.so', 'libstagefright_bufferpool@2.0.1-v33.so'),
    (
        'vendor/lib/libcamAE5.x.so',
        'vendor/lib/libdfa.so',
        'vendor/lib/libfacelandmark.so',
        'vendor/lib/libsprd_ai_mfnr.so',
        'vendor/lib/libsprd_aidepth_bokeh.so',
        'vendor/lib/libsprd_portrait_cap.so',
        'vendor/lib/libsprd_portrait_seg.so',
        'vendor/lib/libsprd_scene_seg.so',
        'vendor/lib/libsprdchdr.so',
        'vendor/lib/libsprddepth.so',
        'vendor/lib/libsprdhdr5.so',
        'vendor/lib/libsprdhdr5_2.so',
        'vendor/lib/libsprdscenedetect.so',
        'vendor/lib/libunnengine.so',
        'vendor/lib64/libcamAE5.x.so',
        'vendor/lib64/libdfa.so',
        'vendor/lib64/libfacelandmark.so',
        'vendor/lib64/libsprd_ai_mfnr.so',
        'vendor/lib64/libsprd_aidepth_bokeh.so',
        'vendor/lib64/libsprd_portrait_cap.so',
        'vendor/lib64/libsprd_portrait_seg.so',
        'vendor/lib64/libsprd_scene_seg.so',
        'vendor/lib64/libsprdchdr.so',
        'vendor/lib64/libsprddepth.so',
        'vendor/lib64/libsprdhdr5.so',
        'vendor/lib64/libsprdhdr5_2.so',
        'vendor/lib64/libsprdscenedetect.so',
        'vendor/lib64/libunnengine.so',
    ): blob_fixup()
        .replace_needed('libtensorflowlite_c.so', 'libtensorflowlite_c-v33.so'),
    (
        'vendor/bin/hw/android.hardware.neuralnetworks@aidl-service-armnn-gpu',
    ): blob_fixup()
        .replace_needed('libtextclassifier_hash.so', 'libtextclassifier_hash-v33.so'),
    (
        'vendor/lib/hw/audio.primary.ums9230.so',
        'vendor/lib/libalsautils-v33.so',
        'vendor/lib/libsysoffloadstream.so',
        'vendor/lib/libunisocaudiodiagnose.so',
        'vendor/lib/libunisocaudioparam.so',
        'vendor/lib64/libalsautils-v33.so',
        'vendor/lib64/libsysoffloadstream.so',
    ): blob_fixup()
        .replace_needed('libtinyalsa.so', 'libtinyalsa-v33.so'),
    (
        'odm/lib/libcodec2_unisoc_vp9dec_secure.so',
        'vendor/lib/libcodec2_unisoc_vp8dec.so',
        'vendor/lib/libcodec2_unisoc_vp9dec.so',
    ): blob_fixup()
        .replace_needed('libvpx.so', 'libvpx-v33.so'),
    (
        'vendor/bin/hw/android.hardware.nfc-service.nxp',
    ): blob_fixup()
        .replace_needed('nfc_nci_nxp_snxxx.so', 'nfc_nci_nxp_snxxx-v33.so'),
    (
        'vendor/lib/libaudioclient_aidl_conversion-v33.so',
        'vendor/lib/libshmemcompat-v33.so',
        'vendor/lib/libshmemutil-v33.so',
        'vendor/lib64/libaudioclient_aidl_conversion-v33.so',
        'vendor/lib64/libshmemcompat-v33.so',
        'vendor/lib64/libshmemutil-v33.so',
    ): blob_fixup()
        .replace_needed('shared-file-region-aidl-cpp.so', 'shared-file-region-aidl-cpp-v33.so'),
    # Stock IMS: Unisoc framework classes Lineage lacks (patch headers explain each change)
    'product/priv-app/ims/ims.apk': blob_fixup().apktool_patch('blob-patches/ims'),
    'product/priv-app/radio_interactor_service/radio_interactor_service.apk': blob_fixup()
        .apktool_patch('blob-patches/radio_interactor_service'),
    'system_ext/framework/radio_interactor_common.jar': blob_fixup()
        .apktool_patch('blob-patches/radio_interactor_common'),
    'vendor/etc/init/android.hardware.wifi.supplicant-service.rc': add_user_root('wpa_supplicant'),
    # Backlight: the stock HAL writes a raw 12-bit value only when the color's alpha is 0 (HyperOS);
    # AOSP sends 0xff + 8-bit gray level L, which it turned into luminance 0..255 (max 255 of 4095).
    # Replace the luminance code (10 instructions) with a 12-bit curve: (24 L^2 + 1022 L) >> 8 up to
    # L 128 (L 2 = raw 8, the stock minimum; L 128 = raw 2047, 650 nits), 16 L above (255 = 4080).
    # Display map in configs/displayconfig.
    'vendor/bin/hw/vendor.sprd.hardware.lights-service': blob_fixup()
        .sig_replace(
            '09 1d 00 12 aa 03 80 52 0b 3d 08 53 cc 12 80 52 29 7d 0a 1b '
            '08 5d 10 53 aa 09 80 52 69 25 0c 1b 08 25 0a 1b 14 7d 08 53',
            '08 1d 00 12 1f 01 02 71 e8 00 00 54 0a 03 80 52 09 7d 0a 1b '
            '29 f9 0f 11 29 7d 08 1b 34 7d 08 53 02 00 00 14 14 6d 1c 53',
        ),
    # Volume steps + curves: stock HyperOS used the Xiaomi (_mi) engine files from /odm; AOSP reads
    # this file and its includes from /vendor/etc
    'vendor/etc/audio_policy_engine_configuration.xml': blob_fixup()
        .regex_replace('href="sprd_audio_policy_engine_criteria.xml"', 'href="/odm/etc/sprd_audio_policy_engine_criteria_mi.xml"')
        .regex_replace('href="audio_policy_engine_stream_volumes.xml"', 'href="/odm/etc/audio_policy_engine_stream_volumes_mi.xml"')
        .regex_replace('href="audio_policy_engine_default_stream_volumes.xml"', 'href="/odm/etc/audio_policy_engine_default_stream_volumes_mi.xml"'),
    # The stock CameraX extensions jar is installed as ...impl.unisoc.jar: AOSP's sample
    # androidx.camera.extensions.impl module owns the stock path
    'vendor/etc/permissions/unisoc.camerax.extensions.xml': blob_fixup()
        .regex_replace('/vendor/framework/androidx.camera.extensions.impl.jar',
                       '/vendor/framework/androidx.camera.extensions.impl.unisoc.jar'),
    # Off-mode charging: the AOSP health HAL charger mode (health/) replaces the stock charge UI;
    # the stock thermald is not shipped
    'vendor/etc/init/charge.rc': blob_fixup()
    .regex_replace(r'(?m)^    start vendor\.charge$', '    start vendor.charger')
    .regex_replace(r'(?m)^    class_start thermal\n', '')
    .regex_replace(r'(?m)^service vendor\.(?:charge|thermald\.chg) [^\n]*\n(?:    [^\n]*\n)*\n*', ''),
    'vendor/etc/init/connmgr.rc': add_user_root('vendor.wcnd_eng'),
    'vendor/etc/init/hw/init.arctic.rc': add_user_root('watchdogd'),
    'vendor/etc/init/init.md.rc': add_user_root(
        'lightsensor', 'p2p_supplicant', 'vendor.wpa_supplicant', 'bugreport'
    )
    # uniber (Unisoc IRQ balancer) is a non-PIE binary, not shipped (charter): drop its service
    .regex_replace(r'(?m)^service uniber [^\n]*\n(?:    [^\n]*\n)*', '')
    # charge_logger (Xiaomi charging telemetry) is not shipped: drop its service and triggers
    .regex_replace(
        r'(?s)# add charge_logger service for dump charge message\n.*?\non charger\n(?:    [^\n]*\n)*', ''
    )
    # The kernel has no uscfreq (Unisoc schedutil fork): run upstream schedutil after boot and
    # drop the uscfreq tunable writes
    .regex_replace(r'(?m)^(    write /sys/devices/system/cpu/cpufreq/policy\d/scaling_governor) uscfreq$', r'\1 schedutil')
    .regex_replace(r'(?m)^    write /sys/devices/system/cpu/cpufreq/policy\d/uscfreq/[^\n]*\n', '')
    # AOSP task_profiles.json defines no vip-sched cgroup; avoid Invalid argument on boot
    .regex_replace(r'(?m)^    write /proc/sys/unisched/group_ctl/vip-sched/[^\n]*\n', '')
    # UFS reports 512 KB io_opt, causing Linux to default sda/sdb/sdc to 1024 KB readahead;
    # lower raw UFS LUNs to 128 KB during on init (dm-* devices are tuned in swappiness.sh)
    .regex_replace(
        r'(?m)^(\twrite /sys/block/sda/queue/iosched/prio_aging_expire 100000)\n\n',
        r'\1\n\twrite /sys/block/sda/queue/read_ahead_kb 128\n'
        r'\twrite /sys/block/sdb/queue/read_ahead_kb 128\n'
        r'\twrite /sys/block/sdc/queue/read_ahead_kb 128\n\n',
    ),
    # Lower 1024 KB UFS-inherited readahead on dm-* partitions (userdata/system/vendor/etc.) to 128 KB
    'vendor/bin/swappiness.sh': blob_fixup().regex_replace(
        r'(?m)^(# SPDX-License-Identifier: LicenseRef-Unisoc-General-1\.0\n)\n(init_value=)',
        r'\1\nfor ra in /sys/block/dm-*/queue/read_ahead_kb; do\n'
        r'        [ -w "$ra" ] || continue\n'
        r'        if [ "$(cat "$ra")" = "1024" ]; then\n'
        r'                echo 128 > "$ra"\n'
        r'        fi\n'
        r'done\n\n\2',
    ),
    # ZRAM: avoid 8-page swap-in readahead (match init.ram.native.rc) and increase ZRAM size
    # from 62% (~2.26 GiB) to 75% (~2.73 GiB) on 4 GiB RAM
    'vendor/etc/init/hw/init.ram.gms.rc': blob_fixup()
        .regex_replace(r'(?m)^(    write /proc/sys/vm/page-cluster)\s+3$', r'\1 0'),
    'vendor/etc/fstab.enableswap': blob_fixup()
        .regex_replace(r'zramsize=62%', 'zramsize=75%'),
    'vendor/etc/init/rpmbserver.rc': add_user_root('vendor.rpmbsvr'),
    'vendor/etc/init/storageproxyd_android.rc': add_user_root(
        'vendor.rpmbproxy', 'vendor.nsproxy', 'vendor.prodproxy', 'vendor.teensproxy'
    ),
}  # fmt: skip




def write_overlay_apks(
    partition: str, ctx: MakefilesCtx, _: ProductPackagesCtx
):
    # <partition>/overlay/*.apk (EXTRACT_ONLY in the list): no extract_utils
    # rule installs there; byte-exact make prebuilts (stock signatures)
    path = os.path.join(
        os.path.dirname(os.path.realpath(__file__)),
        f'proprietary-files-{partition}.txt',
    )
    rels = [
        line.split('|', 1)[0].split(';', 1)[0].split(':')[-1]
        for line in open(path)
        if line.startswith(f'{partition}/overlay/')
    ]
    if not rels:
        return
    out = {'vendor': 'TARGET_OUT_VENDOR', 'odm': 'TARGET_OUT_ODM'}[partition]
    names = []
    ctx.mk_out.write('\nifeq ($(TARGET_DEVICE),arctic)\n')
    for rel in rels:
        d, b = os.path.split(rel[len(partition) + 1 :])
        names.append(b[: -len('.apk')])
        ctx.mk_out.write(
            '\ninclude $(CLEAR_VARS)\n'
            f'LOCAL_MODULE := {names[-1]}\n'
            'LOCAL_MODULE_OWNER := xiaomi\n'
            'LOCAL_MODULE_TAGS := optional\n'
            'LOCAL_MODULE_CLASS := ETC\n'
            f'LOCAL_SRC_FILES := proprietary/{rel}\n'
            f'LOCAL_MODULE_PATH := $({out})/{d}\n'
            f'LOCAL_MODULE_STEM := {b}\n'
            'include $(BUILD_PREBUILT)\n'
        )
    ctx.mk_out.write('\nendif\n')
    ctx.product_mk_out.write(
        '\nPRODUCT_PACKAGES +='
        + ''.join(f' \\\n    {n}' for n in names)
        + '\n'
    )


module = ExtractUtilsModule(
    'arctic',
    'xiaomi',
    blob_fixups=blob_fixups,
    lib_fixups=lib_fixups,
    namespace_imports=['device/xiaomi/arctic'],
)

# vendor + odm: the stock files (sha1-pinned)
for partition in ('vendor', 'odm'):
    module.add_proprietary_file(
        f'proprietary-files-{partition}.txt'
    ).add_post_makefile_generation_fn(partial(write_overlay_apks, partition))

if __name__ == '__main__':
    utils = ExtractUtils.device(module)
    utils.run()
