/*
 * SPDX-FileCopyrightText: The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 */
package com.android.internal.telephony.metrics;

/**
 * AOSP removed TelephonyMetrics in Android 16. unisoc_ims_common calls it (uncaught) on every
 * IMS RIL response, so this no-op keeps the IMS service alive.
 * @hide
 */
public class TelephonyMetrics {
    private static final TelephonyMetrics sInstance = new TelephonyMetrics();

    public static TelephonyMetrics getInstance() {
        return sInstance;
    }

    public void writeOnRilSolicitedResponse(int phoneId, int rilSerial, int rilError,
            int rilRequest, Object ret) {}
}
