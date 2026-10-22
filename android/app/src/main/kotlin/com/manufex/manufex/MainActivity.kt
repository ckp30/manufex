package com.manufex.manufex

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.PI
import kotlin.math.sin

class MainActivity : FlutterActivity() {
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.manufex.manufex/scan_beep",
        ).setMethodCallHandler { call, result ->
            if (call.method == "beep") {
                playBeep()
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }

    private fun playBeep() {
        try {
            val sampleRate = 22050
            val sampleCount = sampleRate * 90 / 1000
            val fade = (sampleRate * 8 / 1000).coerceAtLeast(1)
            val pcm = ShortArray(sampleCount) { index ->
                val envelope = when {
                    index < fade -> index.toDouble() / fade
                    index > sampleCount - fade -> (sampleCount - index).toDouble() / fade
                    else -> 1.0
                }
                (sin(2.0 * PI * 1800.0 * index / sampleRate) * envelope * 32767.0)
                    .toInt()
                    .toShort()
            }
            val track = AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build(),
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setSampleRate(sampleRate)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                        .build(),
                )
                .setBufferSizeInBytes(pcm.size * 2)
                .setTransferMode(AudioTrack.MODE_STATIC)
                .build()
            track.write(pcm, 0, pcm.size)
            track.setNotificationMarkerPosition(pcm.size)
            track.setPlaybackPositionUpdateListener(
                object : AudioTrack.OnPlaybackPositionUpdateListener {
                    override fun onMarkerReached(played: AudioTrack) {
                        releaseTrack(played)
                    }

                    override fun onPeriodicNotification(played: AudioTrack) = Unit
                },
                mainHandler,
            )
            track.play()
            mainHandler.postDelayed({ releaseTrack(track) }, 250)
        } catch (_: RuntimeException) {
        }
    }

    private fun releaseTrack(track: AudioTrack) {
        try {
            if (track.state != AudioTrack.STATE_UNINITIALIZED) {
                track.stop()
                track.release()
            }
        } catch (_: RuntimeException) {
        }
    }
}
