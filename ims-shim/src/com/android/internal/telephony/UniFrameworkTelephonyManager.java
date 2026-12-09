/*
 * SPDX-FileCopyrightText: The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 */
package com.android.internal.telephony;

/**
 * Unisoc framework.jar addition, called by radio_interactor_common. No-op here.
 * @hide
 */
public class UniFrameworkTelephonyManager {
    private static final UniFrameworkTelephonyManager sInstance =
            new UniFrameworkTelephonyManager();

    public static UniFrameworkTelephonyManager getInstance() {
        return sInstance;
    }

    public void startUpdateState(int a, int b, int c, int d, int e) {}
}
