package com.sadafm.mobile

import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    private var voiceNoteAudio: VoiceNoteAudio? = null
    private var roomAudioOutput: RoomAudioOutput? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        voiceNoteAudio = VoiceNoteAudio(this, flutterEngine.dartExecutor.binaryMessenger)
        roomAudioOutput = RoomAudioOutput(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sadafm/room_playback")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> RoomPlaybackService.start(this, result)
                    "stop" -> RoomPlaybackService.stop(this, result)
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sadafm/public_resources")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val path = when (call.arguments as? String) {
                    "privacy" -> "/privacy"
                    "about" -> "/about"
                    else -> null
                }
                val opened = if (path == null) false else try {
                    startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://sadafm.com$path")))
                    true
                } catch (_: ActivityNotFoundException) {
                    false
                } catch (_: SecurityException) {
                    false
                }
                result.success(opened)
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sadafm/profile_sharing")
            .setMethodCallHandler { call, result ->
                if (call.method != "share") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val id = call.argument<String>("profileId")
                if (id == null || !id.matches(Regex("[A-Za-z0-9_-]{1,128}"))) {
                    result.success(false)
                    return@setMethodCallHandler
                }
                val link = Uri.Builder().scheme("https").authority("sadafm.com")
                    .appendPath("people").appendPath(id).build().toString()
                val send = Intent(Intent.ACTION_SEND).apply {
                    type = "text/plain"
                    putExtra(Intent.EXTRA_TEXT, link)
                }
                val opened = try {
                    startActivity(Intent.createChooser(send, null))
                    true
                } catch (_: ActivityNotFoundException) {
                    false
                } catch (_: SecurityException) {
                    false
                }
                result.success(opened)
            }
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
        val quizzes = getSharedPreferences("sadafm_quiz_rotation", Context.MODE_PRIVATE)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sadafm/quiz_rotation")
            .setMethodCallHandler { call, result ->
                val key = when (call.method) {
                    "read" -> call.arguments as? String
                    "write" -> call.argument<String>("key")
                    else -> {
                        result.notImplemented()
                        return@setMethodCallHandler
                    }
                }
                if (key.isNullOrBlank() || key.length > 1024) {
                    result.error("invalid_key", null, null)
                    return@setMethodCallHandler
                }
                if (call.method == "read") {
                    result.success(mapOf(
                        "used" to quizzes.getStringSet("$key:used", emptySet())?.toList(),
                        "last" to quizzes.getStringSet("$key:last", emptySet())?.toList()
                    ))
                } else {
                    val used = call.argument<List<String>>("used")
                    val last = call.argument<List<String>>("last")
                    if (used == null || last == null || used.size > 100 || last.size > 20) {
                        result.error("invalid_history", null, null)
                    } else if (quizzes.edit().putStringSet("$key:used", used.toSet())
                            .putStringSet("$key:last", last.toSet()).commit()) result.success(null)
                    else result.error("storage_unavailable", null, null)
                }
            }
        val pins = getSharedPreferences("sadafm_dm_pins", Context.MODE_PRIVATE)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sadafm/dm_pins")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "read" -> {
                        val account = call.arguments as? String
                        if (account.isNullOrBlank()) result.error("invalid_account", null, null)
                        else result.success(pins.getStringSet(account, emptySet())?.toList() ?: emptyList<String>())
                    }
                    "set" -> {
                        val account = call.argument<String>("account")
                        val conversation = call.argument<String>("conversation")
                        val pinned = call.argument<Boolean>("pinned")
                        if (account.isNullOrBlank() || conversation.isNullOrBlank() || pinned == null) {
                            result.error("invalid_pin", null, null)
                        } else {
                            val next = pins.getStringSet(account, emptySet())?.toMutableSet() ?: mutableSetOf()
                            if (pinned) next.add(conversation) else next.remove(conversation)
                            if (pins.edit().putStringSet(account, next).commit()) result.success(null)
                            else result.error("storage_unavailable", null, null)
                        }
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
        roomAudioOutput?.dispose()
        roomAudioOutput = null
        RoomPlaybackService.stop(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sadafm/room_playback").setMethodCallHandler(null)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sadafm/push_consent").setMethodCallHandler(null)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sadafm/public_resources").setMethodCallHandler(null)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sadafm/quiz_rotation").setMethodCallHandler(null)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sadafm/dm_pins").setMethodCallHandler(null)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sadafm/profile_sharing").setMethodCallHandler(null)
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
