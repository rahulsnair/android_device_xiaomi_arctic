/*
 * SPDX-FileCopyrightText: The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 */
package android.telephony;

import android.util.Log;

/**
 * Unisoc framework.jar addition. com.spreadtrum.ims uses it only to switch the preferred data
 * SIM for UT/XCAP (supplementary service settings on the non-data SIM). Not supported here:
 * the calls are logged and ignored, so UT on the non-data SIM may fail.
 * @hide
 */
public class UnisocFrameworkTelephonyManager {
    private static final String TAG = "UnisocFrameworkTelephonyManager";
    private static final UnisocFrameworkTelephonyManager sInstance =
            new UnisocFrameworkTelephonyManager();

    public static UnisocFrameworkTelephonyManager getInstance() {
        return sInstance;
    }

    public void requestSwitchPreferDataSubIdForReason(int subId, String reason) {
        Log.w(TAG, "requestSwitchPreferDataSubIdForReason(" + subId + ", " + reason
                + ") not supported");
    }

    public void resumePreferDataSubIdForReason(int subId, String reason) {
        Log.w(TAG, "resumePreferDataSubIdForReason(" + subId + ", " + reason
                + ") not supported");
    }
}
