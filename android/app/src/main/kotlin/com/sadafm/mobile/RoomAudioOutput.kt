package com.sadafm.mobile

import android.content.Context
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** Reports and selects devices exposed by Android's voice communication API. */
class RoomAudioOutput(context: Context, messenger: BinaryMessenger) {
    private val audio = context.getSystemService(AudioManager::class.java)
    private val channel = MethodChannel(messenger, "sadafm/room_audio_output")

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method != "routes" && call.method != "select") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val manager = audio
            if (manager == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                manager.mode != AudioManager.MODE_IN_COMMUNICATION) {
                result.success(if (call.method == "routes") null else false)
                return@setMethodCallHandler
            }
            try {
                when (call.method) {
                    "routes" -> result.success(mapOf(
                        "current" to manager.communicationDevice?.let(::describe),
                        "choices" to manager.availableCommunicationDevices.map(::describe)
                    ))
                    "select" -> {
                        val id = call.arguments as? Int
                        val device = manager.availableCommunicationDevices.firstOrNull { it.id == id }
                        result.success(device != null && manager.setCommunicationDevice(device))
                    }
                }
            } catch (_: SecurityException) {
                result.error("audio_route_unavailable", null, null)
            } catch (_: IllegalArgumentException) {
                // A disconnected accessory may disappear between lookup and selection.
                result.error("audio_route_unavailable", null, null)
            }
        }
    }

    private fun describe(device: AudioDeviceInfo): Map<String, Any> {
        val kind = when (device.type) {
            AudioDeviceInfo.TYPE_BUILTIN_SPEAKER -> "speaker"
            AudioDeviceInfo.TYPE_BUILTIN_EARPIECE -> "earpiece"
            AudioDeviceInfo.TYPE_WIRED_HEADSET, AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
            AudioDeviceInfo.TYPE_USB_HEADSET, AudioDeviceInfo.TYPE_USB_DEVICE -> "headphones"
            AudioDeviceInfo.TYPE_BLUETOOTH_SCO, AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
            AudioDeviceInfo.TYPE_BLE_HEADSET, AudioDeviceInfo.TYPE_BLE_SPEAKER,
            AudioDeviceInfo.TYPE_HEARING_AID -> "bluetooth"
            else -> "other"
        }
        return mapOf("id" to device.id, "kind" to kind) +
            if (kind == "speaker" || kind == "earpiece") emptyMap()
            else mapOf("name" to device.productName.toString())
    }

    fun dispose() = channel.setMethodCallHandler(null)
}
