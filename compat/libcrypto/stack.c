/*
 * SPDX-FileCopyrightText: The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 */

#include <openssl/stack.h>

// BoringSSL renamed the sk_* functions to OPENSSL_sk_*; the stock hostapd and wpa_supplicant
// (A13) still import sk_dup.
OPENSSL_STACK* sk_dup(const OPENSSL_STACK* sk) {
    return OPENSSL_sk_dup(sk);
}
