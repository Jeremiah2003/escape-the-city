package com.escapethecity.escape_the_city

import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Lightweight native Android audio engine using SoundPool (zero-latency SFX)
 * and MediaPlayer (seamless looping background music).
 */
class MainActivity : FlutterActivity() {
    private val channelName = "escape_the_city/audio"
    private var soundPool: SoundPool? = null
    private val sfxIds = mutableMapOf<String, Int>()
    private var mediaPlayer: MediaPlayer? = null
    private var musicVolume: Float = 0.45f
    private var sfxVolume: Float = 0.85f
    private var musicRequested: Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initAudio()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "init" -> {
                        musicVolume = (call.argument<Double>("musicVolume") ?: 0.45).toFloat()
                        sfxVolume = (call.argument<Double>("sfxVolume") ?: 0.85).toFloat()
                        mediaPlayer?.setVolume(musicVolume, musicVolume)
                        result.success(null)
                    }
                    "setMusicVolume" -> {
                        musicVolume = (call.argument<Double>("volume") ?: 0.0).toFloat()
                        mediaPlayer?.setVolume(musicVolume, musicVolume)
                        if (musicVolume <= 0.001f) {
                            pauseMusic()
                        } else if (musicRequested) {
                            startMusic()
                        }
                        result.success(null)
                    }
                    "setSfxVolume" -> {
                        sfxVolume = (call.argument<Double>("volume") ?: 0.0).toFloat()
                        result.success(null)
                    }
                    "startMusic" -> {
                        musicRequested = true
                        startMusic()
                        result.success(null)
                    }
                    "pauseMusic" -> {
                        musicRequested = false
                        pauseMusic()
                        result.success(null)
                    }
                    "playSfx" -> {
                        val file = call.argument<String>("file")
                        if (file != null && sfxVolume > 0.001f) {
                            playSfx(file)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun initAudio() {
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        soundPool = SoundPool.Builder()
            .setMaxStreams(6)
            .setAudioAttributes(attrs)
            .build()

        val files = listOf(
            "coin.wav",
            "jump.wav",
            "slide.wav",
            "lane.wav",
            "powerup.wav",
            "shield_break.wav",
            "crash.wav",
            "tap.wav",
            "unlock.wav",
        )
        for (name in files) {
            try {
                assets.openFd("flutter_assets/assets/audio/$name").use { fd ->
                    val id = soundPool?.load(fd, 1)
                    if (id != null && id > 0) {
                        sfxIds[name] = id
                    }
                }
            } catch (_: Exception) {
                // Ignore missing asset gracefully
            }
        }
    }

    private fun playSfx(name: String) {
        val id = sfxIds[name] ?: return
        soundPool?.play(id, sfxVolume, sfxVolume, 1, 0, 1.0f)
    }

    private fun startMusic() {
        if (musicVolume <= 0.001f) return
        try {
            if (mediaPlayer == null) {
                val player = MediaPlayer()
                assets.openFd("flutter_assets/assets/audio/bg_music.wav").use { fd ->
                    player.setDataSource(fd.fileDescriptor, fd.startOffset, fd.length)
                }
                player.isLooping = true
                player.setVolume(musicVolume, musicVolume)
                player.prepare()
                mediaPlayer = player
            }
            mediaPlayer?.let { if (!it.isPlaying) it.start() }
        } catch (_: Exception) {
            // Audio playback is best-effort
        }
    }

    private fun pauseMusic() {
        try {
            mediaPlayer?.let { if (it.isPlaying) it.pause() }
        } catch (_: Exception) {
        }
    }

    override fun onPause() {
        pauseMusic()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        if (musicRequested && musicVolume > 0.001f) {
            startMusic()
        }
    }

    override fun onDestroy() {
        try {
            mediaPlayer?.release()
        } catch (_: Exception) {
        }
        mediaPlayer = null
        soundPool?.release()
        soundPool = null
        super.onDestroy()
    }
}
