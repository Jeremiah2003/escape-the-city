import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../game/game_engine.dart';
import '../models/game_models.dart';
import '../services/audio_service.dart';
import '../services/save_service.dart';

/// App-level controller managing persistent save data, audio, haptics,
/// daily missions, achievements, shop upgrades, and unlocked characters.
class GameController extends ChangeNotifier {
  GameController({
    required this._saveService,
    required this._audioService,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SaveService _saveService;
  final AudioService _audioService;
  final DateTime Function() _clock;

  SaveData _data = const SaveData();
  bool _isLoaded = false;

  SaveData get data => _data;
  bool get isLoaded => _isLoaded;
  AudioService get audio => _audioService;

  CharacterDef get selectedCharacter =>
      CharacterDef.byId(_data.selectedCharacterId);

  String get _todayKey {
    final now = _clock();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  List<MissionDef> get dailyMissions => MissionDef.forDateKey(_todayKey);

  int get unclaimedMissionCount {
    var count = 0;
    for (final m in dailyMissions) {
      final prog = _data.missionProgress[m.id] ?? 0;
      if (prog >= m.target && !_data.claimedMissions.contains(m.id)) {
        count++;
      }
    }
    return count;
  }

  Future<void> init() async {
    _data = await _saveService.load();
    _ensureMissionDate();
    await _audioService.init(
      musicVolume: _data.musicVolume,
      sfxVolume: _data.sfxVolume,
    );
    _isLoaded = true;
    notifyListeners();
  }

  void _ensureMissionDate() {
    if (_data.missionDate != _todayKey) {
      _data = _data.copyWith(
        missionDate: _todayKey,
        missionProgress: const {},
        claimedMissions: const [],
      );
    }
  }

  Future<void> _persist() async {
    notifyListeners();
    await _saveService.save(_data);
  }

  void triggerHaptic(HapticStyle style) {
    if (!_data.hapticsEnabled) return;
    switch (style) {
      case HapticStyle.light:
        HapticFeedback.lightImpact();
      case HapticStyle.selection:
        HapticFeedback.selectionClick();
      case HapticStyle.heavy:
        HapticFeedback.heavyImpact();
    }
  }

  void handleGameEvent(GameEvent event) {
    switch (event) {
      case GameEvent.laneChange:
        _audioService.playSfx(Sfx.lane);
        triggerHaptic(HapticStyle.selection);
      case GameEvent.jump:
        _audioService.playSfx(Sfx.jump);
        triggerHaptic(HapticStyle.light);
      case GameEvent.slide:
        _audioService.playSfx(Sfx.slide);
        triggerHaptic(HapticStyle.light);
      case GameEvent.coin:
        _audioService.playSfx(Sfx.coin);
      case GameEvent.powerUp:
        _audioService.playSfx(Sfx.powerup);
        triggerHaptic(HapticStyle.light);
      case GameEvent.shieldBreak:
        _audioService.playSfx(Sfx.shieldBreak);
        triggerHaptic(HapticStyle.heavy);
      case GameEvent.smash:
        _audioService.playSfx(Sfx.shieldBreak);
        triggerHaptic(HapticStyle.light);
      case GameEvent.nearMiss:
        triggerHaptic(HapticStyle.selection);
      case GameEvent.crash:
        _audioService.playSfx(Sfx.crash);
        triggerHaptic(HapticStyle.heavy);
    }
  }

  Future<void> playTap() async {
    await _audioService.playSfx(Sfx.tap);
    triggerHaptic(HapticStyle.selection);
  }

  Future<void> setDifficulty(Difficulty difficulty) async {
    if (_data.difficulty == difficulty) return;
    _data = _data.copyWith(difficulty: difficulty);
    await playTap();
    await _persist();
  }

  Future<void> setMusicVolume(double volume) async {
    _data = _data.copyWith(musicVolume: volume.clamp(0.0, 1.0));
    await _audioService.setMusicVolume(_data.musicVolume);
    await _persist();
  }

  Future<void> setSfxVolume(double volume) async {
    _data = _data.copyWith(sfxVolume: volume.clamp(0.0, 1.0));
    await _audioService.setSfxVolume(_data.sfxVolume);
    await _persist();
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    _data = _data.copyWith(hapticsEnabled: enabled);
    await _persist();
  }

  Future<RunSummary> recordRun(GameEngine engine) async {
    _ensureMissionDate();
    final rawScore = engine.score.round();
    final rawDist = engine.distance.round();
    final gainedCoins = (engine.coins * engine.difficulty.coinMultiplier).round();
    final isNewBest = rawScore > _data.bestScore;
    final nextStreak = (rawScore >= 200 || isNewBest) ? _data.currentStreak + 1 : 0;
    final nextBestStreak =
        nextStreak > _data.bestStreak ? nextStreak : _data.bestStreak;

    final updatedMissions = Map<String, int>.from(_data.missionProgress);
    for (final m in dailyMissions) {
      final delta = switch (m.metric) {
        MissionMetric.coins => gainedCoins,
        MissionMetric.distance => rawDist,
        MissionMetric.dodged => engine.dodged,
        MissionMetric.jumps => engine.jumps,
        MissionMetric.slides => engine.slides,
        MissionMetric.powerUps => engine.powerUpsCollected,
      };
      updatedMissions[m.id] = (updatedMissions[m.id] ?? 0) + delta;
    }

    _data = _data.copyWith(
      coins: _data.coins + gainedCoins,
      bestScore: isNewBest ? rawScore : _data.bestScore,
      currentStreak: nextStreak,
      bestStreak: nextBestStreak,
      totalRuns: _data.totalRuns + 1,
      totalDistance: _data.totalDistance + rawDist,
      totalCoinsEarned: _data.totalCoinsEarned + gainedCoins,
      totalDodged: _data.totalDodged + engine.dodged,
      missionProgress: updatedMissions,
    );

    _checkAchievements();
    await _persist();

    return RunSummary(
      score: rawScore,
      distance: rawDist,
      coins: gainedCoins,
      dodged: engine.dodged,
      jumps: engine.jumps,
      slides: engine.slides,
      powerUps: engine.powerUpsCollected,
      nearMisses: engine.nearMisses,
      isNewBest: isNewBest,
      streak: nextStreak,
    );
  }

  void _checkAchievements() {
    final unlocked = List<String>.from(_data.unlockedAchievements);
    var bonusCoins = 0;
    for (final a in AchievementDef.all) {
      if (!unlocked.contains(a.id) && a.progressOf(_data) >= a.target) {
        unlocked.add(a.id);
        bonusCoins += a.reward;
      }
    }
    if (bonusCoins > 0) {
      _data = _data.copyWith(
        unlockedAchievements: unlocked,
        coins: _data.coins + bonusCoins,
        totalCoinsEarned: _data.totalCoinsEarned + bonusCoins,
      );
      _audioService.playSfx(Sfx.unlock);
    }
  }

  Future<bool> claimMission(MissionDef mission) async {
    _ensureMissionDate();
    if (_data.claimedMissions.contains(mission.id)) return false;
    final progress = _data.missionProgress[mission.id] ?? 0;
    if (progress < mission.target) return false;

    _data = _data.copyWith(
      coins: _data.coins + mission.reward,
      totalCoinsEarned: _data.totalCoinsEarned + mission.reward,
      claimedMissions: [..._data.claimedMissions, mission.id],
    );
    _checkAchievements();
    await _audioService.playSfx(Sfx.unlock);
    triggerHaptic(HapticStyle.light);
    await _persist();
    return true;
  }

  Future<bool> selectOrBuyCharacter(CharacterDef character) async {
    if (_data.unlockedCharacters.contains(character.id)) {
      _data = _data.copyWith(selectedCharacterId: character.id);
      await playTap();
      await _persist();
      return true;
    }

    if (_data.coins < character.cost) return false;

    _data = _data.copyWith(
      coins: _data.coins - character.cost,
      unlockedCharacters: [..._data.unlockedCharacters, character.id],
      selectedCharacterId: character.id,
    );
    _checkAchievements();
    await _audioService.playSfx(Sfx.unlock);
    triggerHaptic(HapticStyle.heavy);
    await _persist();
    return true;
  }

  Future<bool> upgradePowerUp(UpgradeType type) async {
    final current = _data.upgradeLevel(type);
    if (current >= 5) return false;
    final cost = type.costForNextLevel(current);
    if (_data.coins < cost) return false;

    final nextLevels = Map<String, int>.from(_data.upgradeLevels);
    nextLevels[type.name] = current + 1;
    _data = _data.copyWith(
      coins: _data.coins - cost,
      upgradeLevels: nextLevels,
    );
    await _audioService.playSfx(Sfx.unlock);
    triggerHaptic(HapticStyle.light);
    await _persist();
    return true;
  }

  Future<void> resetProgress() async {
    await _saveService.reset();
    _data = SaveData(
      missionDate: _todayKey,
      musicVolume: _data.musicVolume,
      sfxVolume: _data.sfxVolume,
      hapticsEnabled: _data.hapticsEnabled,
    );
    await _persist();
  }
}

enum HapticStyle { light, selection, heavy }
