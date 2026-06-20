package com.example.scrolltax

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.provider.Settings
import android.view.accessibility.AccessibilityEvent

class ScrollTaxAccessibilityService : AccessibilityService() {
    private var lastPackageName: String? = null
    private var lastEventAt = 0L

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            return
        }

        val packageName = event.packageName?.toString() ?: return
        val now = System.currentTimeMillis()
        if (packageName == lastPackageName && now - lastEventAt < duplicateWindowMs) {
            return
        }

        lastPackageName = packageName
        lastEventAt = now

        val target = targetApps[packageName]
        ForegroundEventBridge.send(
            packageName = packageName,
            label = target ?: packageName,
            isTarget = target != null
        )

        if (target != null && autoBlockTargets && Settings.canDrawOverlays(this)) {
            startService(
                Intent(this, BlockingOverlayService::class.java)
                    .putExtra(BlockingOverlayService.extraAppName, target)
            )
        } else if (target == null) {
            stopService(Intent(this, BlockingOverlayService::class.java))
        }
    }

    override fun onInterrupt() = Unit

    companion object {
        var autoBlockTargets = true

        private const val duplicateWindowMs = 700L

        val targetApps = mapOf(
            "com.zhiliaoapp.musically" to "TikTok",
            "com.ss.android.ugc.trill" to "TikTok",
            "com.instagram.android" to "Instagram",
            "com.twitter.android" to "X"
        )
    }
}
