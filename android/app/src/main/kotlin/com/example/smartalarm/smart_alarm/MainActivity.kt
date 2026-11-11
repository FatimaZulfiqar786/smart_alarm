package com.example.smartalarm.smart_alarm

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "smart_alarm/audio"
    private var mediaPlayer: MediaPlayer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "play" -> {
                        val sound = call.argument<String>("sound") ?: "Jungle Morning"
                        val volume = (call.argument<Double>("volume") ?: 0.8).toFloat()
                        val loop = call.argument<Boolean>("loop") ?: false
                        val vibrate = call.argument<Boolean>("vibrate") ?: false
                        playSound(sound, volume, loop, vibrate)
                        result.success(null)
                    }
                    "stop" -> {
                        stopSound()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun playSound(soundName: String, volume: Float, loop: Boolean, vibrate: Boolean) {
        stopSound()

        val resId = when (soundName) {
            "Ceramic" -> R.raw.ceramic
            "Rooster Crow" -> R.raw.rooster_crow
            "Ocean Breeze" -> R.raw.ocean_breeze
            "Electric Bell" -> R.raw.electric_bell
            else -> R.raw.jungle_morning
        }

        val afd = resources.openRawResourceFd(resId)
        val player = MediaPlayer()
        try {
            player.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            player.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
            player.isLooping = loop
            val clampedVol = volume.coerceIn(0f, 1f)
            player.setVolume(clampedVol, clampedVol)
            player.prepare()
            if (!loop) {
                player.setOnCompletionListener { mp ->
                    mp.release()
                    if (mediaPlayer === mp) {
                        mediaPlayer = null
                    }
                }
            }
            player.start()
            mediaPlayer = player
        } catch (_: Exception) {
            player.release()
        } finally {
            afd.close()
        }

        if (vibrate) {
            startVibration(loop)
        }
    }

    private fun startVibration(loop: Boolean) {
        val vibrator = getVibrator() ?: return
        if (!vibrator.hasVibrator()) return
        val pattern = longArrayOf(0, 450, 450)
        val repeat = if (loop) 0 else -1
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createWaveform(pattern, repeat))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(pattern, repeat)
        }
    }

    private fun stopSound() {
        mediaPlayer?.let { player ->
            try {
                if (player.isPlaying) {
                    player.stop()
                }
            } catch (_: IllegalStateException) {
                // Ignore if already stopped
            } finally {
                player.release()
            }
        }
        mediaPlayer = null
        getVibrator()?.cancel()
    }

    private fun getVibrator(): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            vm?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }

    override fun onDestroy() {
        stopSound()
        super.onDestroy()
    }
}
