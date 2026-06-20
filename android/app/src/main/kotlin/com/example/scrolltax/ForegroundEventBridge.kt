package com.example.scrolltax

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

object ForegroundEventBridge : EventChannel.StreamHandler {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    fun send(packageName: String, label: String, isTarget: Boolean) {
        val event = mapOf(
            "packageName" to packageName,
            "label" to label,
            "isTarget" to isTarget,
            "timestamp" to System.currentTimeMillis()
        )
        mainHandler.post {
            eventSink?.success(event)
        }
    }
}
