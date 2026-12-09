/*
 * SPDX-FileCopyrightText: The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 */
package android.os;

import android.util.Log;

/**
 * Unisoc framework helper used by com.spreadtrum.ims and radio_interactor_service to reach the
 * vendor IMS radio AIDL HAL and their own binder services. Stock (unisoc-framework.jar) is
 * exactly these ServiceManager pass-throughs plus logging.
 * @hide
 */
public class UnisocServiceManager {
    private static final String TAG = "UnisocServiceManager";

    public UnisocServiceManager() {}

    public static IBinder getService(String name) {
        return ServiceManager.getService(name);
    }

    public static IBinder waitForDeclaredService(String name) {
        return ServiceManager.waitForDeclaredService(name);
    }

    public static IBinder getExtension(IBinder binder) {
        try {
            return binder.getExtension();
        } catch (Exception e) {
            Log.e(TAG, "getExtension failed", e);
            return null;
        }
    }
}
