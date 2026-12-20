package com.sadafm.mobile

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaMetadataRetriever
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** Foreground-only DM audio. Never joins LiveKit or uploads a recording. */
internal class VoiceNoteAudio(
    private val context: Context,
    messenger: BinaryMessenger,
) {
    private val channel = MethodChannel(messenger, "sadafm/voice_notes")
    private val maxBytes = 5 * 1024 * 1024
    private var recorder: MediaRecorder? = null
    private var recordingFile: File? = null
    private var player: MediaPlayer? = null
    private var playbackFile: File? = null
    private var playbackResult: MethodChannel.Result? = null
    private var focus: AudioFocusRequest? = null
    private val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager

    init {
        // Remove only files created by a previous interrupted audio session.
        context.cacheDir.listFiles()?.filter {
            it.name.startsWith("dm-recording-") || it.name.startsWith("dm-playback-")
        }?.forEach { it.delete() }
        channel.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "startRecording" -> { startRecording(); result.success(null) }
                    "stopRecording" -> result.success(stopRecording())
                    "cancelRecording" -> { cancelRecording(); result.success(null) }
                    "releaseForRoom" -> { releaseForRoom(); result.success(null) }
                    "play" -> play(call.arguments as ByteArray, result)
                    "stopPlayback" -> { finishPlayback(); result.success(null) }
                    else -> result.notImplemented()
                }
            } catch (_: Exception) {
                runCatching { cancelRecording() }
                if (playbackResult === result) {
                    runCatching { finishPlayback("audio_unavailable") }.onFailure {
                        playbackResult = null
                        result.error("audio_unavailable", null, null)
                    }
                } else {
                    result.error("audio_unavailable", null, null)
                }
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun startRecording() {
        check(context.checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED)
        check(recorder == null && player == null)
        val file = File.createTempFile("dm-recording-", ".m4a", context.cacheDir)
        recordingFile = file
        val next = if (Build.VERSION.SDK_INT >= 31) MediaRecorder(context) else MediaRecorder()
        recorder = next
        next.apply {
            setAudioSource(MediaRecorder.AudioSource.MIC)
            setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            setAudioChannels(1)
            setAudioSamplingRate(44100)
            setAudioEncodingBitRate(64000)
            setMaxDuration(120000)
            setMaxFileSize(maxBytes.toLong())
            setOutputFile(file.absolutePath)
            setOnErrorListener { _, _, _ -> runCatching { cancelRecording() } }
            prepare()
            start()
        }
    }

    private fun stopRecording(): Map<String, Any> {
        val current = checkNotNull(recorder)
        val file = checkNotNull(recordingFile)
        try {
            try { current.stop() } finally {
                // Retain the handle if release fails; a later room handoff
                // must not acknowledge hardware that is still owned.
                current.release()
                recorder = null
                recordingFile = null
            }
            val retriever = MediaMetadataRetriever()
            val duration = try {
                retriever.setDataSource(file.absolutePath)
                retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toIntOrNull()
            } finally {
                retriever.release()
            }
            check(duration != null && duration in 1..120000 && file.length() in 1L..maxBytes.toLong())
            return mapOf("bytes" to file.readBytes(), "durationMs" to duration)
        } finally {
            file.delete()
        }
    }

    private fun cancelRecording() {
        val current = recorder
        if (current != null) {
            runCatching { current.stop() }
            current.release()
            recorder = null
        }
        recordingFile?.delete()
        recordingFile = null
    }

    private fun play(bytes: ByteArray, result: MethodChannel.Result) {
        check(recorder == null && bytes.size in 1..maxBytes)
        finishPlayback()
        playbackResult = result
        val file = File.createTempFile("dm-playback-", ".audio", context.cacheDir)
        playbackFile = file
        file.writeBytes(bytes)
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()
        val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
            .setAudioAttributes(attributes)
            .setOnAudioFocusChangeListener { change ->
                if (change != AudioManager.AUDIOFOCUS_GAIN) finishPlaybackSafely()
            }.build()
        focus = request
        check(audioManager.requestAudioFocus(request) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED)
        val next = MediaPlayer()
        player = next
        next.setAudioAttributes(attributes)
        next.setDataSource(file.absolutePath)
        next.setOnPreparedListener {
            if (player === it) {
                runCatching { it.start() }.onFailure { finishPlaybackSafely("playback_unavailable") }
            }
        }
        next.setOnCompletionListener { if (player === it) finishPlaybackSafely() }
        next.setOnErrorListener { current, _, _ ->
            if (player === current) finishPlaybackSafely("playback_unavailable")
            true
        }
        next.prepareAsync()
    }

    private fun finishPlaybackSafely(error: String? = null) {
        runCatching { finishPlayback(error) }.onFailure {
            val result = playbackResult
            playbackResult = null
            result?.error("audio_unavailable", null, null)
        }
    }

    private fun finishPlayback(error: String? = null) {
        val current = player
        current?.release()
        player = null
        focus?.let { audioManager.abandonAudioFocusRequest(it) }
        focus = null
        playbackFile?.delete()
        playbackFile = null
        val result = playbackResult
        playbackResult = null
        if (error == null) result?.success(null) else result?.error(error, null, null)
    }

    private fun releaseForRoom() {
        try { cancelRecording() } finally { finishPlayback() }
    }

    fun cancel() {
        runCatching { releaseForRoom() }
    }

    fun dispose() {
        cancel()
        channel.setMethodCallHandler(null)
    }
}
