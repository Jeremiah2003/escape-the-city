import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

enum Sfx {
  coin('audio/coin.wav'),
  jump('audio/jump.wav'),
  slide('audio/slide.wav'),
  lane('audio/lane.wav'),
  powerup('audio/powerup.wav'),
  shieldBreak('audio/shield_break.wav'),
  crash('audio/crash.wav'),
  tap('audio/tap.wav'),
  unlock('audio/unlock.wav');

  const Sfx(this.assetPath);
  final String assetPath;
}

/// Manages looping music and pooled low-latency SFX with independent volumes.
class AudioService {
  AudioService();

  AudioPlayer? _musicPlayer;
  final List<AudioPlayer> _sfxPool = [];
  int _sfxCursor = 0;
  double _musicVolume = 0.45;
  double _sfxVolume = 0.85;
  bool _initialized = false;
  bool _musicPlaying = false;

  Future<void> init({
    required double musicVolume,
    required double sfxVolume,
  }) async {
    _musicVolume = musicVolume;
    _sfxVolume = sfxVolume;
    if (_initialized) return;

    try {
      _musicPlayer = AudioPlayer()..setReleaseMode(ReleaseMode.loop);
      for (var i = 0; i < 4; i++) {
        _sfxPool.add(AudioPlayer()..setPlayerMode(PlayerMode.lowLatency));
      }
      _initialized = true;
    } catch (e) {
      debugPrint('Audio init skipped: $e');
    }
  }

  Future<void> setMusicVolume(double volume) async {
    _musicVolume = volume.clamp(0.0, 1.0);
    try {
      await _musicPlayer?.setVolume(_musicVolume);
      if (_musicVolume <= 0.001 && _musicPlaying) {
        await pauseMusic();
      }
    } catch (_) {}
  }

  Future<void> setSfxVolume(double volume) async {
    _sfxVolume = volume.clamp(0.0, 1.0);
  }

  Future<void> startMusic() async {
    if (!_initialized || _musicVolume <= 0.001) return;
    try {
      final player = _musicPlayer;
      if (player == null) return;
      await player.setVolume(_musicVolume);
      if (_musicPlaying) {
        await player.resume();
      } else {
        await player.play(AssetSource('audio/bg_music.wav'));
        _musicPlaying = true;
      }
    } catch (_) {}
  }

  Future<void> pauseMusic() async {
    try {
      await _musicPlayer?.pause();
    } catch (_) {}
  }

  Future<void> playSfx(Sfx sfx) async {
    if (!_initialized || _sfxVolume <= 0.001 || _sfxPool.isEmpty) return;
    try {
      final player = _sfxPool[_sfxCursor % _sfxPool.length];
      _sfxCursor++;
      await player.stop();
      await player.setVolume(_sfxVolume);
      await player.play(AssetSource(sfx.assetPath));
    } catch (_) {}
  }

  Future<void> dispose() async {
    try {
      await _musicPlayer?.dispose();
      for (final p in _sfxPool) {
        await p.dispose();
      }
    } catch (_) {}
    _sfxPool.clear();
    _initialized = false;
  }
}

/// Silent AudioService for tests.
class NoopAudioService extends AudioService {
  @override
  Future<void> init({required double musicVolume, required double sfxVolume}) async {}
  @override
  Future<void> setMusicVolume(double volume) async {}
  @override
  Future<void> setSfxVolume(double volume) async {}
  @override
  Future<void> startMusic() async {}
  @override
  Future<void> pauseMusic() async {}
  @override
  Future<void> playSfx(Sfx sfx) async {}
  @override
  Future<void> dispose() async {}
}
