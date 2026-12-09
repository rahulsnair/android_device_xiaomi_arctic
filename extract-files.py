#!/usr/bin/env -S PYTHONPATH=../../../tools/extract-utils python3
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

from extract_utils.main import (
    ExtractUtils,
    ExtractUtilsModule,
)

module = ExtractUtilsModule(
    'arctic',
    'xiaomi',
)

# vendor + odm: every stock file (sha1-pinned). The vendor repo's extra-vendor/ and extra-odm/ add
# the stock symlinks and the files installed by prebuilt_any.
module.add_proprietary_file('proprietary-files-vendor.txt')
module.add_proprietary_file('proprietary-files-odm.txt')

if __name__ == '__main__':
    utils = ExtractUtils.device(module)
    utils.run()
