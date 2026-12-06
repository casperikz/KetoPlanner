package com.example.ketoplanner

import android.app.Activity
import android.webkit.WebView

/**
 * Play Store flavor stub: updates are delivered exclusively via Google Play.
 * Contains zero APK download or package installation code.
 */
object ApkUpdater {
    fun isEnabled(): Boolean = false

    fun downloadAndInstall(activity: Activity, webView: WebView, apkUrl: String) {
        // No-op on Google Play builds
    }
}
