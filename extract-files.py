#!/usr/bin/env -S PYTHONPATH=../../../tools/extract-utils python3
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

from extract_utils.fixups_blob import (
    blob_fixup,
    blob_fixups_user_type,
)
from extract_utils.main import (
    ExtractUtils,
    ExtractUtilsModule,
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


blob_fixups: blob_fixups_user_type = {
    # Stock IMS: Unisoc framework classes Lineage lacks (patch headers explain each change)
    'product/priv-app/ims/ims.apk': blob_fixup().apktool_patch('blob-patches/ims'),
    'product/priv-app/radio_interactor_service/radio_interactor_service.apk': blob_fixup()
        .apktool_patch('blob-patches/radio_interactor_service'),
    'system_ext/framework/radio_interactor_common.jar': blob_fixup()
        .apktool_patch('blob-patches/radio_interactor_common'),
    'vendor/etc/init/android.hardware.wifi.supplicant-service.rc': add_user_root('wpa_supplicant'),
    'vendor/etc/init/boringssl_self_test.rc': add_user_root(
        'boringssl_self_test32_vendor', 'boringssl_self_test64_vendor'
    ),
    'vendor/etc/init/connmgr.rc': add_user_root('vendor.wcnd_eng'),
    'vendor/etc/init/hw/init.arctic.rc': add_user_root('watchdogd'),
    'vendor/etc/init/init.md.rc': add_user_root(
        'lightsensor', 'p2p_supplicant', 'vendor.wpa_supplicant', 'bugreport'
    ),
    'vendor/etc/init/rpmbserver.rc': add_user_root('vendor.rpmbsvr'),
    'vendor/etc/init/storageproxyd_android.rc': add_user_root(
        'vendor.rpmbproxy', 'vendor.nsproxy', 'vendor.prodproxy', 'vendor.teensproxy'
    ),
}  # fmt: skip

module = ExtractUtilsModule(
    'arctic',
    'xiaomi',
    blob_fixups=blob_fixups,
)

# vendor + odm: stock files (sha1-pinned). The vendor repo's extra-vendor/ and extra-odm/ add the
# stock symlinks and the files installed by prebuilt_any.
module.add_proprietary_file('proprietary-files-vendor.txt')
module.add_proprietary_file('proprietary-files-odm.txt')

if __name__ == '__main__':
    utils = ExtractUtils.device(module)
    utils.run()
