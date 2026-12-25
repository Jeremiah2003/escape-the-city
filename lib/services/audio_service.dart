import 'package:flutter/services.dart';

enum Sfx {
  coin('coin.wav'),
  jump('jump.wav'),
  slide('slide.wav'),
  lane('lane.wav'),
  powerup('powerup.wav'),
  shieldBreak('shield_break.wav'),
  crash('crash.wav'),
  tap('tap.wav'),
  unlock('unlock.wav');

  const Sfx(this.fileName);
  final String fileName;
}

/// Manages looping background music and zero-latency SFX via Android's native
/// SoundPool + MediaPlayer bridge.
class AudioService {
  AudioService();

  static const _channel = MethodChannel('escape_the_city/audio');

  Future<void> init({
    required double musicVolume,
    required double sfxVolume,
  }) async {
    try {
      await _channel.invokeMethod<void>('init', {
        'musicVolume': musicVolume.clamp(0.0, 1.0),
        'sfxVolume': sfxVolume.clamp(0.0, 1.0),
      });
    } catch (_) {}
  }

  Future<void> setMusicVolume(double volume) async {
    try {
      await _channel.invokeMethod<void>('setMusicVolume', {
        'volume': volume.clamp(0.0, 1.0),
      });
    } catch (_) {}
  }

  Future<void> setSfxVolume(double volume) async {
    try {
      await _channel.invokeMethod<void>('setSfxVolume', {
        'volume': volume.clamp(0.0, 1.0),
      });
    } catch (_) {}
  }

  Future<void> startMusic() async {
    try {
      await _channel.invokeMethod<void>('startMusic');
    } catch (_) {}
  }

  Future<void> pauseMusic() async {
    try {
      await _channel.invokeMethod<void>('pauseMusic');
    } catch (_) {}
  }

  Future<void> playSfx(Sfx sfx) async {
    try {
      await _channel.invokeMethod<void>('playSfx', {'file': sfx.fileName});
    } catch (_) {}
  }

  Future<void> dispose() async {
    await pauseMusic();
  }
}

/// Silent AudioService for unit and widget tests.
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
