/*
 * SPDX-FileCopyrightText: The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 */

package org.lineageos.arctic.faceenroll;

import static android.hardware.biometrics.BiometricFaceConstants.FACE_ERROR_CANCELED;
import static android.hardware.biometrics.BiometricFaceConstants.FACE_ERROR_TIMEOUT;
import static android.hardware.biometrics.BiometricFaceConstants.FACE_ERROR_USER_CANCELED;
import static android.hardware.biometrics.BiometricFaceConstants.FEATURE_REQUIRE_ATTENTION;
import static android.hardware.biometrics.BiometricFaceConstants.FEATURE_REQUIRE_REQUIRE_DIVERSITY;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Outline;
import android.graphics.SurfaceTexture;
import android.hardware.biometrics.BiometricManager;
import android.hardware.face.FaceEnrollOptions;
import android.hardware.face.FaceManager;
import android.os.Bundle;
import android.os.CancellationSignal;
import android.os.UserHandle;
import android.text.TextUtils;
import android.util.Log;
import android.view.Surface;
import android.view.TextureView;
import android.view.View;
import android.view.ViewOutlineProvider;
import android.view.WindowManager;
import android.widget.Button;
import android.widget.ProgressBar;
import android.widget.TextView;

import java.util.ArrayList;
import java.util.List;

/**
 * Face enrollment for mifaced. Same contract as Settings' FaceEnrollEnrolling (extras in, result
 * codes out), but the preview surface goes to the face HAL instead of Settings opening the camera.
 */
public class FaceEnrollActivity extends Activity implements TextureView.SurfaceTextureListener {
    private static final String TAG = "ArcticFaceEnroll";

    // Settings contract (BiometricEnrollBase / ChooseLockSettingsHelper).
    private static final String EXTRA_KEY_CHALLENGE_TOKEN = "hw_auth_token";
    private static final String EXTRA_KEY_REQUIRE_DIVERSITY = "accessibility_diversity";
    private static final String EXTRA_KEY_REQUIRE_VISION = "accessibility_vision";
    private static final int RESULT_FINISHED = RESULT_FIRST_USER;
    private static final int RESULT_TIMEOUT = RESULT_FIRST_USER + 2;

    // Front camera PRIVATE output size supported by camera 1 (dumpsys media.camera). 4:3 matches
    // the 260x347dp TextureView in the layout.
    private static final int PREVIEW_WIDTH = 640;
    private static final int PREVIEW_HEIGHT = 480;

    private FaceManager mFaceManager;
    private CancellationSignal mCancel;
    private Surface mSurface;
    private byte[] mToken;
    private int mUserId;

    private ProgressBar mProgress;
    private TextView mStatus;
    private Button mButton;

    private int mTotalSteps = -1;
    private boolean mEnrolling;
    private boolean mDone;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        setContentView(R.layout.activity_face_enroll);

        final Intent intent = getIntent();
        mToken = intent.getByteArrayExtra(EXTRA_KEY_CHALLENGE_TOKEN);
        mUserId = intent.getIntExtra(Intent.EXTRA_USER_ID, UserHandle.myUserId());
        mFaceManager = getSystemService(FaceManager.class);
        if (mToken == null || mFaceManager == null) {
            Log.e(TAG, "missing " + (mToken == null ? "auth token" : "FaceManager"));
            setResult(RESULT_CANCELED);
            finish();
            return;
        }

        final View circle = findViewById(R.id.preview_circle);
        circle.setOutlineProvider(new ViewOutlineProvider() {
            @Override
            public void getOutline(View view, Outline outline) {
                outline.setOval(0, 0, view.getWidth(), view.getHeight());
            }
        });
        circle.setClipToOutline(true);

        mProgress = findViewById(R.id.progress);
        mStatus = findViewById(R.id.status);
        mButton = findViewById(R.id.button);
        mButton.setOnClickListener(v -> {
            if (mEnrolling) {
                cancelEnroll();
                setResult(RESULT_CANCELED);
            }
            finish();
        });

        ((TextureView) findViewById(R.id.preview)).setSurfaceTextureListener(this);
    }

    @Override
    public void onSurfaceTextureAvailable(SurfaceTexture st, int width, int height) {
        st.setDefaultBufferSize(PREVIEW_WIDTH, PREVIEW_HEIGHT);
        mSurface = new Surface(st);
        startEnroll();
    }

    @Override
    public void onSurfaceTextureSizeChanged(SurfaceTexture st, int width, int height) {
    }

    @Override
    public boolean onSurfaceTextureDestroyed(SurfaceTexture st) {
        cancelEnroll();
        releaseSurface();
        return true;
    }

    @Override
    public void onSurfaceTextureUpdated(SurfaceTexture st) {
    }

    private void startEnroll() {
        if (mEnrolling || mDone) {
            return;
        }
        final Intent intent = getIntent();
        final List<Integer> disabled = new ArrayList<>();
        if (!intent.getBooleanExtra(EXTRA_KEY_REQUIRE_DIVERSITY, true)) {
            disabled.add(FEATURE_REQUIRE_REQUIRE_DIVERSITY);
        }
        if (!intent.getBooleanExtra(EXTRA_KEY_REQUIRE_VISION, true)) {
            disabled.add(FEATURE_REQUIRE_ATTENTION);
        }
        final int[] disabledFeatures = new int[disabled.size()];
        for (int i = 0; i < disabledFeatures.length; i++) {
            disabledFeatures[i] = disabled.get(i);
        }

        final FaceEnrollOptions.Builder options = new FaceEnrollOptions.Builder();
        final int reason = intent.getIntExtra(BiometricManager.EXTRA_ENROLL_REASON, -1);
        options.setEnrollReason(reason != -1 ? reason : FaceEnrollOptions.ENROLL_REASON_UNKNOWN);

        mCancel = new CancellationSignal();
        mEnrolling = true;
        Log.i(TAG, "enroll user " + mUserId + " with preview surface "
                + PREVIEW_WIDTH + "x" + PREVIEW_HEIGHT);
        mFaceManager.enroll(mUserId, mToken, mCancel, mCallback, disabledFeatures, mSurface,
                false /* debugConsent */, options.build());
    }

    private void cancelEnroll() {
        if (mEnrolling && mCancel != null) {
            mCancel.cancel();
        }
        mEnrolling = false;
    }

    private void releaseSurface() {
        if (mSurface != null) {
            mSurface.release();
            mSurface = null;
        }
    }

    private final FaceManager.EnrollmentCallback mCallback = new FaceManager.EnrollmentCallback() {
        @Override
        public void onEnrollmentProgress(int remaining) {
            if (mTotalSteps < 0) {
                mTotalSteps = Math.max(remaining, 1);
            }
            mProgress.setProgress(remaining <= 0
                    ? 100 : (mTotalSteps - remaining) * 100 / mTotalSteps);
            Log.d(TAG, "progress: remaining " + remaining + " of " + mTotalSteps);
            if (remaining == 0) {
                mEnrolling = false;
                mDone = true;
                mStatus.setText(R.string.done);
                setResult(RESULT_FINISHED);
                finish();
            }
        }

        @Override
        public void onEnrollmentHelp(int helpMsgId, CharSequence helpString) {
            if (!TextUtils.isEmpty(helpString)) {
                mStatus.setText(helpString);
            }
        }

        @Override
        public void onEnrollmentError(int errMsgId, CharSequence errString) {
            Log.w(TAG, "error " + errMsgId + ": " + errString);
            mEnrolling = false;
            if (errMsgId == FACE_ERROR_CANCELED || errMsgId == FACE_ERROR_USER_CANCELED) {
                return;
            }
            mStatus.setText(errMsgId == FACE_ERROR_TIMEOUT
                    ? R.string.error_timeout : R.string.error_generic);
            mButton.setText(R.string.close);
            // Same as Settings' FaceEnrollEnrolling error dialog: back out of the enroll flow.
            setResult(RESULT_TIMEOUT);
        }
    };

    @Override
    protected void onStop() {
        super.onStop();
        // Like FaceEnrollEnrolling: leaving the screen ends the enrollment.
        if (!isChangingConfigurations() && !isFinishing()) {
            cancelEnroll();
            if (!mDone) {
                setResult(RESULT_TIMEOUT);
            }
            finish();
        }
    }

    @Override
    protected void onDestroy() {
        cancelEnroll();
        releaseSurface();
        super.onDestroy();
    }
}
