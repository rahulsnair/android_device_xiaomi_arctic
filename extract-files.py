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
    # Stock services without a user line run as root; A16's host_init_verifier rejects that
    # implicit root, so state it (after the service line and its \ continuations;
    # idempotent, as extraction may reuse an already fixed-up copy).
    names = '|'.join(services)
    return blob_fixup().regex_replace(
        rf'(?m)^(service (?:{names}) (?:[^\n]*\\\n)*[^\n]*(?<!\\)\n)(?!    user root\n)',
        r'\1    user root\n',
    )


def load_lib_modules() -> dict[str, dict[str, str]]:
    # Generated list: DT_NEEDED name -> module of the renamed stock
    # lib (MODULE_SUFFIX=_arctic etc.), '' for a stock symlink that is no module (libOpenCL).
    modules: dict[str, dict[str, str]] = {}
    for partition in ('vendor', 'odm'):
        path = os.path.join(os.path.dirname(os.path.realpath(__file__)),
                            f'blob-lib-modules-{partition}.txt')
        for line in open(path):
            if line.startswith('#') or not line.strip():
                continue
            lib, module = line.rstrip('\n').split('\t')
            modules.setdefault(lib, {})[partition] = module
    return modules


lib_modules = load_lib_modules()


def lib_fixup_stock_module(lib: str, partition: str, *args, **kwargs):
    # odm ELFs see the odm libs first, then the vendor ones (linker search order)
    order = ('odm', 'vendor') if partition == 'odm' else ('vendor', 'odm')
    return next((lib_modules[lib][p] for p in order if p in lib_modules[lib]), None)


lib_fixups: lib_fixups_user_type = {
    # the stock libs win over the defaults (stock libprotobuf-cpp-*-3.9.1 are overlay-copied)
    **{
        tuple(lib for lib in libs if lib not in lib_modules): fixup
        for libs, fixup in lib_fixups.items()
        if any(lib not in lib_modules for lib in libs)
    },
    tuple(lib_modules): lib_fixup_stock_module,
}


# Stock A13 blobs on the A16 vendor variants of the former VNDK libs: symbols the
# A16 builds no longer export.
# libbase: WriteStringToFd, Trim, Basename, Join<vector<string>, char>
libbase_v33 = ('libbase.so', 'libbase-v33.so')

blob_fixups: blob_fixups_user_type = {
    (
        'vendor/bin/hw/android.hardware.sensors-service.multihal',
        'vendor/bin/hw/vendor.sprd.hardware.broadcastradio@2.0-service',
        'vendor/bin/pnscr',
        'vendor/bin/sprdstorageproxyd',
        'vendor/bin/systemDebuggerd',
        'vendor/bin/toolbox',
        'vendor/lib/hw/android.hardware.boot@1.0-impl-1.2.so',
        'vendor/lib/hw/unisoc.bootctrl.so',
        'vendor/lib/libavservices_minijail-v33.so',
        'vendor/lib64/hw/android.hardware.boot@1.0-impl-1.2.so',
        'vendor/lib64/hw/unisoc.bootctrl.so',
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
                        'libstagefright_bufferqueue_helper-v33.so'),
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
        'vendor/lib64/mediacas/libclearkeycasplugin.so',
        'vendor/lib64/mediadrm/libdrmclearkeyplugin.so',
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
        'vendor/lib/mediacas/libclearkeycasplugin.so',
        'vendor/lib/mediadrm/libdrmclearkeyplugin.so',
        'vendor/lib/sensors.camera.light.so',
    ): blob_fixup().replace_needed('libstagefright_foundation.so', 'libstagefright_foundation-v33.so'),
    # libui: A16's GraphicBuffer is ~0xd30 bytes (v33 ~0x100) and the stock blobs construct it
    # themselves -> heap overrun (camera provider crash). v33 libui also has the symbols
    # the libui_shim compat lib provided.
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
        'vendor/bin/lwpsimulationdemo64',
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
        'vendor/lib64/liblwpSimulationAdapter.so',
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
    # gets the v33 libcrypto/libssl. The vendor boringssl_self_test too: it self-tests (and flags
    # as tested) the libcrypto the vendor uses, and with no A16 user left A16's is not installed
    # (missing lib = reboot_on_failure at early-init)
    (
        'vendor/bin/boringssl_self_test32',
        'vendor/bin/boringssl_self_test64',
        'odm/lib/liboemcrypto.so',
        'odm/lib64/liboemcrypto.so',
        'vendor/bin/mtd_trusty',
        'vendor/bin/toybox_vendor',
        'vendor/lib/libteec.so',
        'vendor/lib/libteecPlatform.so',
        'vendor/lib/libwvaidl.so',
        'vendor/lib/mediacas/libclearkeycasplugin.so',
        'vendor/lib/mediadrm/libdrmclearkeyplugin.so',
        'vendor/lib64/libcppbor_external-v33.so',
        'vendor/lib64/libcppcose_rkp-v33.so',
        'vendor/lib64/libkeymaster4support-v33.so',
        'vendor/lib64/libkeymaster_portable-v33.so',
        'vendor/lib64/libkeymint-v33.so',
        'vendor/lib64/libkeymint_support-v33.so',
        'vendor/lib64/libkeystore-engine-wifi-hidl-v33.so',
        'vendor/lib64/libmt_trusty.so',
        'vendor/lib64/libpuresoftkeymasterdevice-v33.so',
        'vendor/lib64/libteec.so',
        'vendor/lib64/libteecPlatform.so',
        'vendor/lib64/mediacas/libclearkeycasplugin.so',
        'vendor/lib64/mediadrm/libdrmclearkeyplugin.so',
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
        'vendor/lib64/libeffectsconfig-v33.so',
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
        'vendor/lib/libeffectsconfig-v33.so',
        'vendor/lib/libimpl-ril.so',
        'vendor/lib/libril-private.so',
    ): blob_fixup().replace_needed('libtinyxml2.so', 'libtinyxml2-v33.so'),
    # IRemotelyProvisionedComponent moved from keymint-V2-ndk to android.hardware.security.rkp
    # (same C++ namespace); the stock V2 hash 207c9f21... is rkp V2
    (
        'vendor/bin/hw/android.hardware.security.keymint@2.0-unisoc.service.trusty',
        'vendor/lib64/libkeymint-v33.so',
    ): blob_fixup().add_needed('android.hardware.security.rkp-V2-ndk.so'),
    # SetTaskProfiles(int, const vector<string>&, bool)
    'vendor/bin/hw/vendor.unisoc.hardware.power-service': blob_fixup()
        .add_needed('libprocessgroup_shim.so'),
    # Stock IMS: Unisoc framework classes Lineage lacks (patch headers explain each change)
    'product/priv-app/ims/ims.apk': blob_fixup().apktool_patch('blob-patches/ims'),
    'product/priv-app/radio_interactor_service/radio_interactor_service.apk': blob_fixup()
        .apktool_patch('blob-patches/radio_interactor_service'),
    'system_ext/framework/radio_interactor_common.jar': blob_fixup()
        .apktool_patch('blob-patches/radio_interactor_common'),
    'vendor/etc/init/android.hardware.wifi.supplicant-service.rc': add_user_root('wpa_supplicant'),
    # Backlight: the stock HAL writes a raw 12-bit value only when the color's alpha is 0 (HyperOS);
    # AOSP sends 0xff + 8-bit gray, which it turned into luminance 0..255 (max 255 of 4095, ~80 nits).
    # (77R + 150G + 29B) >> 8 -> >> 4: 8-bit level x16 = 0..4080 (display map in configs/displayconfig)
    'vendor/bin/hw/vendor.sprd.hardware.lights-service': blob_fixup()
        .binary_regex_replace(b'\x08\x25\x0a\x1b\x14\x7d\x08\x53', b'\x08\x25\x0a\x1b\x14\x7d\x04\x53'),
    # Volume steps + curves: stock HyperOS used the Xiaomi (_mi) engine files from /odm; AOSP reads
    # this file and its includes from /vendor/etc
    'vendor/etc/audio_policy_engine_configuration.xml': blob_fixup()
        .regex_replace('href="sprd_audio_policy_engine_criteria.xml"', 'href="/odm/etc/sprd_audio_policy_engine_criteria_mi.xml"')
        .regex_replace('href="audio_policy_engine_stream_volumes.xml"', 'href="/odm/etc/audio_policy_engine_stream_volumes_mi.xml"')
        .regex_replace('href="audio_policy_engine_default_stream_volumes.xml"', 'href="/odm/etc/audio_policy_engine_default_stream_volumes_mi.xml"'),
    'vendor/etc/init/boringssl_self_test.arctic.rc': add_user_root(
        'boringssl_self_test32_vendor', 'boringssl_self_test64_vendor'
    ),
    # The stock CameraX extensions jar is installed as ...impl.unisoc.jar: AOSP's sample
    # androidx.camera.extensions.impl module owns the stock path
    'vendor/etc/permissions/unisoc.camerax.extensions.xml': blob_fixup()
        .regex_replace('/vendor/framework/androidx.camera.extensions.impl.jar',
                       '/vendor/framework/androidx.camera.extensions.impl.unisoc.jar'),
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
    ),
    'vendor/etc/init/rpmbserver.rc': add_user_root('vendor.rpmbsvr'),
    'vendor/etc/init/storageproxyd_android.rc': add_user_root(
        'vendor.rpmbproxy', 'vendor.nsproxy', 'vendor.prodproxy', 'vendor.teensproxy'
    ),
}  # fmt: skip


def add_v33_fixups(fixups: blob_fixups_user_type):
    # Generated list: stock libs at the path of an AOSP lib that
    # has a core variant are kept as <name>-v33.so (no ABI promise across A13 -> A16, as libui-v33):
    # their SONAME, and every stock user's DT_NEEDED. flatten_fixups merges these with the entries
    # above for the same file.
    needed: dict[tuple[str, str], list[str]] = {}
    soname: list[str] = []
    for partition in ('vendor', 'odm'):
        path = os.path.join(os.path.dirname(os.path.realpath(__file__)),
                            f'blob-v33-fixups-{partition}.txt')
        for line in open(path):
            if line.startswith('#') or not line.strip():
                continue
            kind, file, *libs = line.rstrip('\n').split('\t')
            if kind == 'soname':
                soname.append(file)
            else:
                needed.setdefault((libs[0], libs[1]), []).append(file)
    generated = [(tuple(soname), blob_fixup().fix_soname())]
    generated += [(tuple(files), blob_fixup().replace_needed(*libs)) for libs, files in needed.items()]
    for files, fixup in generated:
        if files in fixups:
            fixups[files].merge(fixup)
        else:
            fixups[files] = fixup


add_v33_fixups(blob_fixups)


def write_extra_modules(partition: str, ctx: MakefilesCtx, _: ProductPackagesCtx):
    # Generated list blob-extra-<partition>.txt: stock files installed by modules of our own,
    # because extract_utils would package them under clashing names (apk/jar/vintf/odex, bin data,
    # names of AOSP modules) or cannot express them (symlink targets verbatim, one AOSP module
    # name for a 32 + 64-bit pair of stock binaries).
    spec = 'vendor: true' if partition == 'vendor' else 'device_specific: true'
    out_var = {'vendor': 'TARGET_OUT_VENDOR', 'odm': 'TARGET_OUT_ODM'}[partition]
    path = os.path.join(os.path.dirname(os.path.realpath(__file__)),
                        f'blob-extra-{partition}.txt')
    names, mk = [], []
    for line in open(path):
        if line.startswith('#') or not line.strip():
            continue
        kind, name, *rest = line.rstrip('\n').split('\t')
        names.append(name)
        if kind == 'symlink':
            location, target = rest
            ctx.bp_out.write(f'\ninstall_symlink {{\n    name: "{name}",\n    {spec},\n'
                             f'    installed_location: "{location}",\n'
                             f'    symlink_target: "{target}",\n}}\n')
        elif kind == 'multilib':
            bins = dict(zip(('lib32', 'lib64'), rest))
            sub = os.path.dirname(bins['lib64'])[len('bin'):].lstrip('/')
            ctx.bp_out.write(f'\ncc_prebuilt_binary {{\n    name: "{name}",\n    owner: "xiaomi",\n'
                             f'    {spec},\n    prefer: true,\n    check_elf_files: false,\n'
                             '    strip: {\n        none: true,\n    },\n'
                             '    compile_multilib: "both",\n    multilib: {\n')
            for ml, rel in bins.items():
                ctx.bp_out.write(f'        {ml}: {{\n'
                                 f'            srcs: ["proprietary/{partition}/{rel}"],\n'
                                 f'            stem: "{os.path.basename(rel)}",\n        }},\n')
            ctx.bp_out.write('    },\n' + (f'    relative_install_path: "{sub}",\n' if sub else '') + '}\n')
        elif kind == 'prebuilt':
            (rel,) = rest
            d, b = os.path.split(rel)
            mk.append(f'\ninclude $(CLEAR_VARS)\nLOCAL_MODULE := {name}\nLOCAL_MODULE_OWNER := xiaomi\n'
                      'LOCAL_MODULE_TAGS := optional\nLOCAL_MODULE_CLASS := ETC\n'
                      f'LOCAL_SRC_FILES := proprietary/{partition}/{rel}\n'
                      f'LOCAL_MODULE_PATH := $({out_var})' + (f'/{d}' if d else '') + '\n'
                      f'LOCAL_MODULE_STEM := {b}\ninclude $(BUILD_PREBUILT)\n')
        else:
            assert kind == 'package' and not rest, line
    if mk:
        ctx.mk_out.write('\nifeq ($(TARGET_DEVICE),arctic)\n' + ''.join(mk) + '\nendif\n')
    ctx.product_mk_out.write('\nPRODUCT_PACKAGES +=' + ''.join(f' \\\n    {n}' for n in names) + '\n')

module = ExtractUtilsModule(
    'arctic',
    'xiaomi',
    blob_fixups=blob_fixups,
    lib_fixups=lib_fixups,
    namespace_imports=['device/xiaomi/arctic'],
)

# vendor + odm: stock files (sha1-pinned), plus the modules of blob-extra-<partition>.txt
for partition in ('vendor', 'odm'):
    module.add_proprietary_file(f'proprietary-files-{partition}.txt').add_post_makefile_generation_fn(
        partial(write_extra_modules, partition)
    )

if __name__ == '__main__':
    utils = ExtractUtils.device(module)
    utils.run()
