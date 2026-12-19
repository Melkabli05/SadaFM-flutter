package com.sadafm.mobile

import android.app.NotificationManager
import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    private var voiceNoteAudio: VoiceNoteAudio? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        voiceNoteAudio = VoiceNoteAudio(this, flutterEngine.dartExecutor.binaryMessenger)
        val consent = getSharedPreferences("sadafm_push", Context.MODE_PRIVATE)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sadafm/push_consent")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "read" -> {
                        val account = consent.getString("accountId", null)
                        result.success(account?.let {
                            mapOf("accountId" to it) + listOfNotNull(
                                consent.getString("token", null)?.let { token -> "token" to token }
                            )
                        })
                    }
                    "write" -> {
                        val account = call.argument<String>("accountId")
                        if (consent.edit().clear().apply {
                            if (account != null) {
                                putString("accountId", account)
                                putString("token", call.argument<String>("token"))
                            }
                        }.commit()) result.success(null)
                        else result.error("storage_unavailable", null, null)
                    }
                    "clearNotifications" -> {
                        (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancelAll()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sadafm/device_timezone")
            .setMethodCallHandler { call, result ->
                if (call.method == "currentIanaTimezone") {
                    result.success(TimeZone.getDefault().id)
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onStop() {
        voiceNoteAudio?.cancel()
        super.onStop()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        voiceNoteAudio?.dispose()
        voiceNoteAudio = null
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sadafm/push_consent").setMethodCallHandler(null)
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
