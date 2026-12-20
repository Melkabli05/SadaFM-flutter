package com.sadafm.mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import io.flutter.plugin.common.MethodChannel

/**
 * A user-initiated, listening-only foreground service. LiveKit still owns
 * playback and focus; this service never creates an audio track or microphone.
 * It does not restore a room after process death.
 */
class RoomPlaybackService : Service() {
    companion object {
        private const val CHANNEL = "sadafm.live_audio"
        private const val NOTIFICATION_ID = 42001
        private var pending: MethodChannel.Result? = null
        private var pendingStop: MethodChannel.Result? = null
        private var running = false
        private var stopAfterStart = false

        fun start(context: Context, result: MethodChannel.Result) {
            if (pending != null || running || pendingStop != null) {
                result.error("room_audio_busy", null, null)
                return
            }
            pending = result
            try {
                context.startForegroundService(Intent(context, RoomPlaybackService::class.java))
            } catch (_: Exception) {
                pending = null
                result.error("room_audio_unavailable", null, null)
            }
        }

        fun stop(context: Context, result: MethodChannel.Result? = null) {
            if (pendingStop != null) {
                result?.error("room_audio_busy", null, null)
                return
            }
            if (pending != null) {
                // A startForegroundService call must be promoted before stop.
                stopAfterStart = true
                pendingStop = result
                return
            }
            if (!running) {
                result?.success(null)
                return
            }
            pendingStop = result
            try {
                if (!context.stopService(Intent(context, RoomPlaybackService::class.java))) {
                    running = false
                    pendingStop = null
                    result?.success(null)
                }
            } catch (_: Exception) {
                pendingStop = null
                result?.error("room_audio_unavailable", null, null)
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val result = pending
        pending = null
        if (result == null) {
            // Never resurrect a session without a current, explicit Dart owner.
            stopSelf(startId)
            return START_NOT_STICKY
        }
        running = true
        try {
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(NotificationChannel(
                CHANNEL,
                getString(R.string.room_audio_channel),
                NotificationManager.IMPORTANCE_LOW,
            ))
            val openApp = PendingIntent.getActivity(
                this, 0,
                Intent(this, MainActivity::class.java).apply {
                    addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val notification = Notification.Builder(this, CHANNEL)
                .setSmallIcon(R.drawable.ic_room_audio_notification)
                .setContentTitle(getString(R.string.room_audio_title))
                .setContentText(getString(R.string.room_audio_open))
                .setContentIntent(openApp)
                .setVisibility(Notification.VISIBILITY_PRIVATE)
                .setOngoing(true)
                .setShowWhen(false)
                .setOnlyAlertOnce(true)
                .setCategory(Notification.CATEGORY_SERVICE)
                .build()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(NOTIFICATION_ID, notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            running = true
            result.success(null)
            if (stopAfterStart) stopSelf(startId)
        } catch (_: Exception) {
            result.error("room_audio_unavailable", null, null)
            stopSelf(startId)
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        pending?.error("room_audio_unavailable", null, null)
        pending = null
        stopForeground(STOP_FOREGROUND_REMOVE)
        running = false
        stopAfterStart = false
        pendingStop?.success(null)
        pendingStop = null
        super.onDestroy()
    }
}
