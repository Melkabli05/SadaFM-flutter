package com.sadafm.mobile

import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    private var voiceNoteAudio: VoiceNoteAudio? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        voiceNoteAudio = VoiceNoteAudio(this, flutterEngine.dartExecutor.binaryMessenger)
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
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
