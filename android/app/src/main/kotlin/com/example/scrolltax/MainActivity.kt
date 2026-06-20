package com.example.scrolltax

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val methodChannelName = "scrolltax/accessibility"
    private val eventChannelName = "scrolltax/foreground_events"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            methodChannelName
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "openAccessibilitySettings" -> {
                    startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                    result.success(null)
                }

                "openOverlaySettings" -> {
                    val intent = Intent(
                        Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        Uri.parse("package:$packageName")
                    )
                    startActivity(intent)
                    result.success(null)
                }

                "canDrawOverlays" -> result.success(Settings.canDrawOverlays(this))

                "showBlockingOverlay" -> {
                    startOverlay()
                    result.success(null)
                }

                "hideBlockingOverlay" -> {
                    stopService(Intent(this, BlockingOverlayService::class.java))
                    result.success(null)
                }

                "setAutoBlock" -> {
                    val enabled = call.arguments as? Boolean ?: false
                    ScrollTaxAccessibilityService.autoBlockTargets = enabled
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            eventChannelName
        ).setStreamHandler(ForegroundEventBridge)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        ScrollTaxAccessibilityService.autoBlockTargets = true
    }

    private fun startOverlay() {
        if (!Settings.canDrawOverlays(this)) {
            return
        }
        startService(Intent(this, BlockingOverlayService::class.java))
    }
}
