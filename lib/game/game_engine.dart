import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';

enum GamePhase { idle, playing, paused, gameOver }

enum GameEvent {
  laneChange,
  jump,
  slide,
  coin,
  powerUp,
  shieldBreak,
  smash,
  nearMiss,
  crash,
}

class ObstacleEntity {
  ObstacleEntity({
    required this.type,
    required this.lane,
    required this.z,
    this.speedBonus = 0,
    this.colorVariant = 0,
  });

  ObstacleType type;
  int lane; // 0 = left, 1 = center, 2 = right
  double z; // 1.0 = horizon, 0.0 = player, < -0.25 = recycle
  double speedBonus;
  int colorVariant;
  bool dodgedCounted = false;
  bool nearMissChecked = false;
  bool hit = false;
}

class CoinEntity {
  CoinEntity({
    required this.lane,
    required this.z,
    this.y = 0,
  });

  double lane; // fractional for smooth magnet pull
  double z;
  double y; // height above road (0..1)
  bool collected = false;
}

class PowerUpEntity {
  PowerUpEntity({
    required this.type,
    required this.lane,
    required this.z,
  });

  PowerUpType type;
  int lane;
  double z;
  bool collected = false;
}

class Particle {
  Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.maxLife,
    required this.size,
    required this.color,
  });

  double x; // normalized screen 0..1
  double y; // normalized screen 0..1
  double vx;
  double vy;
  double life;
  double maxLife;
  double size;
  Color color;
}

class FloatingPopup {
  FloatingPopup({
    required this.text,
    required this.x,
    required this.y,
    required this.color,
    this.life = 0.85,
  });

  String text;
  double x;
  double y;
  Color color;
  double life;
  final double maxLife = 0.85;
}

/// Pure, decoupled 3-lane endless runner simulation engine.
///
/// Uses a perspective `z` axis where `1.0` is the horizon and `0.0` is the
/// runner's plane. All coordinates are resolution-independent so the engine
/// works cleanly across any Android screen ratio and in headless unit tests.
class GameEngine {
  GameEngine({
    this._difficulty = Difficulty.medium,
    double Function(PowerUpType)? durationResolver,
    int? seed,
    this.onEvent,
  })  : _durationResolver = durationResolver ?? ((p) => p.baseDuration),
        _rng = Random(seed);

  Difficulty _difficulty;
  double Function(PowerUpType) _durationResolver;
  final Random _rng;
  void Function(GameEvent event)? onEvent;

  static const int _maxParticles = 90;
  static const double _playerHitMinZ = -0.055;
  static const double _playerHitMaxZ = 0.062;
  static const double _gravity = 4.6;
  static const double _jumpVelocity = 1.72;
  static const double _slideDuration = 0.68;

  GamePhase phase = GamePhase.idle;
  double worldTime = 0;
  double scrollOffset = 0; // continuous road distance for visuals
  double distance = 0; // meters
  double score = 0;
  int coins = 0;
  int dodged = 0;
  int jumps = 0;
  int slides = 0;
  int powerUpsCollected = 0;
  int nearMisses = 0;
  int coinCombo = 0;
  double coinComboTimer = 0;

  // Player state
  int targetLane = 1;
  double playerLane = 1.0; // smoothly interpolated 0..2
  double playerY = 0.0; // 0 = ground, >0 = jumping
  double playerVy = 0.0;
  double slideTimer = 0.0;
  double invulnerableTimer = 0.0;
  double crashTimer = 0.0;
  double shakeIntensity = 0.0;
  double runAnimPhase = 0.0;

  // Speed & spawning
  double baseSpeed = 0.72;
  double currentSpeed = 0.72;
  double _spawnTimer = 0.9;
  double _coinTimer = 0.4;
  double _powerUpTimer = 8.5;

  // Active power-ups: remaining time in seconds
  final Map<PowerUpType, double> activePowerUps = {};
  final Map<PowerUpType, double> maxPowerUpDurations = {};

  // World entities
  final List<ObstacleEntity> obstacles = [];
  final List<CoinEntity> coinEntities = [];
  final List<PowerUpEntity> powerUps = [];
  final List<Particle> particles = [];
  final List<FloatingPopup> popups = [];

  Difficulty get difficulty => _difficulty;
  bool get isJumping => playerY > 0.01;
  bool get isSliding => slideTimer > 0;
  bool get hasMagnet => (activePowerUps[PowerUpType.magnet] ?? 0) > 0;
  bool get hasShield => (activePowerUps[PowerUpType.shield] ?? 0) > 0;
  bool get hasSpeedBoost => (activePowerUps[PowerUpType.speedBoost] ?? 0) > 0;
  bool get hasDoubleCoins => (activePowerUps[PowerUpType.doubleCoins] ?? 0) > 0;
  bool get hasSlowMotion => (activePowerUps[PowerUpType.slowMotion] ?? 0) > 0;

  void configure({
    required Difficulty difficulty,
    double Function(PowerUpType)? durationResolver,
  }) {
    _difficulty = difficulty;
    if (durationResolver != null) {
      _durationResolver = durationResolver;
    }
  }

  /// Starts a fresh run from zero.
  void startRun() {
    phase = GamePhase.playing;
    distance = 0;
    score = 0;
    coins = 0;
    dodged = 0;
    jumps = 0;
    slides = 0;
    powerUpsCollected = 0;
    nearMisses = 0;
    coinCombo = 0;
    coinComboTimer = 0;

    targetLane = 1;
    playerLane = 1.0;
    playerY = 0;
    playerVy = 0;
    slideTimer = 0;
    invulnerableTimer = 0;
    crashTimer = 0;
    shakeIntensity = 0;

    baseSpeed = _difficulty.startSpeed;
    currentSpeed = baseSpeed;
    _spawnTimer = 0.95;
    _coinTimer = 0.35;
    _powerUpTimer = 6.5 + _rng.nextDouble() * 4.0;

    activePowerUps.clear();
    maxPowerUpDurations.clear();
    obstacles.clear();
    coinEntities.clear();
    powerUps.clear();
    particles.clear();
    popups.clear();

    // Opening coin line so the very first second feels rewarding.
    for (var i = 0; i < 4; i++) {
      coinEntities.add(CoinEntity(lane: 1, z: 0.42 + i * 0.11));
    }
  }

  void pause() {
    if (phase == GamePhase.playing) {
      phase = GamePhase.paused;
    }
  }

  void resume() {
    if (phase == GamePhase.paused) {
      phase = GamePhase.playing;
    }
  }

  void moveLeft() {
    if (phase != GamePhase.playing) return;
    if (targetLane > 0) {
      targetLane--;
      onEvent?.call(GameEvent.laneChange);
    }
  }

  void moveRight() {
    if (phase != GamePhase.playing) return;
    if (targetLane < 2) {
      targetLane++;
      onEvent?.call(GameEvent.laneChange);
    }
  }

  void jump() {
    if (phase != GamePhase.playing) return;
    if (!isJumping) {
      playerVy = _jumpVelocity;
      playerY = 0.001;
      slideTimer = 0;
      jumps++;
      onEvent?.call(GameEvent.jump);
      _burst(
        x: _laneToScreenX(playerLane),
        y: 0.84,
        color: const Color(0xFFE2E8F0),
        count: 6,
        speed: 0.22,
      );
    }
  }

  void slide() {
    if (phase != GamePhase.playing) return;
    if (isJumping) {
      // Fast-drop slam into immediate slide for crisp responsive feel.
      playerVy = -3.4;
      slideTimer = _slideDuration;
      slides++;
      onEvent?.call(GameEvent.slide);
      return;
    }
    if (slideTimer < 0.25) {
      slideTimer = _slideDuration;
      slides++;
      onEvent?.call(GameEvent.slide);
      _burst(
        x: _laneToScreenX(playerLane),
        y: 0.85,
        color: const Color(0xFFFFA94D),
        count: 5,
        speed: 0.18,
      );
    }
  }

  /// Advances simulation. In `idle`, gently scrolls the city for menu backdrop.
  void update(double rawDt) {
    final dt = rawDt.clamp(0.0, 0.05);
    worldTime += dt;

    // Gentle parallax animation on home menu
    if (phase == GamePhase.idle) {
      scrollOffset += dt * 0.42;
      runAnimPhase += dt * 11.5;
      return;
    }

    if (phase == GamePhase.paused) return;

    // Decay particles, popups & shake even during game over crash settle
    _updateParticles(dt);
    _updatePopups(dt);
    shakeIntensity = max(0, shakeIntensity - dt * 2.8);

    if (phase == GamePhase.gameOver) {
      crashTimer += dt;
      return;
    }

    // Power-up timers
    final expired = <PowerUpType>[];
    for (final entry in activePowerUps.entries.toList()) {
      final remaining = entry.value - dt;
      if (remaining <= 0) {
        expired.add(entry.key);
      } else {
        activePowerUps[entry.key] = remaining;
      }
    }
    for (final p in expired) {
      activePowerUps.remove(p);
      maxPowerUpDurations.remove(p);
    }

    // Speed progression
    final progression = (distance / 1800).clamp(0.0, 1.0);
    baseSpeed = _difficulty.startSpeed +
        (_difficulty.maxSpeed - _difficulty.startSpeed) * progression;
    var speedMult = 1.0;
    if (hasSpeedBoost) speedMult *= 1.55;
    if (hasSlowMotion) speedMult *= 0.62;
    currentSpeed = baseSpeed * speedMult;

    final effectiveDt = dt;
    scrollOffset += currentSpeed * effectiveDt * 1.15;
    distance += currentSpeed * effectiveDt * 24.0;
    score += currentSpeed * effectiveDt * 22.0 * _difficulty.scoreMultiplier;
    runAnimPhase += effectiveDt * (11.5 + currentSpeed * 6.5);

    if (invulnerableTimer > 0) invulnerableTimer = max(0, invulnerableTimer - dt);
    if (coinComboTimer > 0) {
      coinComboTimer -= dt;
      if (coinComboTimer <= 0) coinCombo = 0;
    }

    // Smooth lane interpolation
    final laneDiff = targetLane - playerLane;
    playerLane += laneDiff * min(1.0, dt * 15.5);

    // Jump physics
    if (playerY > 0 || playerVy > 0) {
      playerY += playerVy * dt;
      playerVy -= _gravity * dt;
      if (playerY <= 0) {
        playerY = 0;
        playerVy = 0;
      }
    }

    // Slide timer
    if (slideTimer > 0) {
      slideTimer = max(0, slideTimer - dt);
    }

    // Spawn waves
    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      _spawnObstacleWave();
      final speedFactor = (_difficulty.startSpeed / currentSpeed).clamp(0.55, 1.3);
      _spawnTimer = (1.18 + _rng.nextDouble() * 0.48) *
          _difficulty.spawnScale *
          speedFactor;
    }

    _coinTimer -= dt;
    if (_coinTimer <= 0) {
      _spawnCoinLine();
      _coinTimer = 1.35 + _rng.nextDouble() * 0.85;
    }

    _powerUpTimer -= dt;
    if (_powerUpTimer <= 0) {
      _spawnPowerUp();
      _powerUpTimer = 9.5 + _rng.nextDouble() * 5.5;
    }

    _updateObstacles(dt);
    _updateCoins(dt);
    _updatePowerUps(dt);
  }

  void _spawnObstacleWave() {
    // Always guarantee at least 1 clear (or trivially jump/slide) lane.
    final patternRoll = _rng.nextDouble();
    final safeLane = _rng.nextInt(3);

    if (patternRoll < 0.36) {
      // Single obstacle
      final lane = _rng.nextInt(3);
      obstacles.add(_randomObstacle(lane));
    } else if (patternRoll < 0.72) {
      // Two lanes occupied, one completely open
      for (var lane = 0; lane < 3; lane++) {
        if (lane == safeLane) continue;
        obstacles.add(_randomObstacle(lane));
      }
    } else {
      // Triple wave with at least one jumpable/slidable lane & one moving/wall mix
      final actionLane = _rng.nextInt(3);
      for (var lane = 0; lane < 3; lane++) {
        if (lane == actionLane) {
          obstacles.add(ObstacleEntity(
            type: _rng.nextBool()
                ? ObstacleType.barrier
                : ObstacleType.overheadGate,
            lane: lane,
            z: 1.02,
          ));
        } else if (lane == safeLane && lane != actionLane) {
          obstacles.add(ObstacleEntity(
            type: ObstacleType.construction,
            lane: lane,
            z: 1.02,
          ));
        } else {
          obstacles.add(_randomObstacle(lane));
        }
      }
    }
  }

  ObstacleEntity _randomObstacle(int lane) {
    final roll = _rng.nextDouble();
    if (roll < 0.18) {
      return ObstacleEntity(type: ObstacleType.barrier, lane: lane, z: 1.04);
    } else if (roll < 0.33) {
      return ObstacleEntity(type: ObstacleType.construction, lane: lane, z: 1.04);
    } else if (roll < 0.45) {
      return ObstacleEntity(type: ObstacleType.brokenRoad, lane: lane, z: 1.04);
    } else if (roll < 0.62) {
      return ObstacleEntity(type: ObstacleType.overheadGate, lane: lane, z: 1.04);
    } else if (roll < 0.73) {
      return ObstacleEntity(type: ObstacleType.roadblock, lane: lane, z: 1.04);
    } else if (roll < 0.89) {
      return ObstacleEntity(
        type: ObstacleType.car,
        lane: lane,
        z: 1.08,
        speedBonus: 0.18 + _rng.nextDouble() * 0.12,
        colorVariant: _rng.nextInt(4),
      );
    } else {
      return ObstacleEntity(
        type: ObstacleType.police,
        lane: lane,
        z: 1.08,
        speedBonus: 0.28 + _rng.nextDouble() * 0.1,
      );
    }
  }

  void _spawnCoinLine() {
    final lane = _rng.nextInt(3);
    final count = 3 + _rng.nextInt(3);
    final elevated = _rng.nextDouble() < 0.25;
    for (var i = 0; i < count; i++) {
      coinEntities.add(CoinEntity(
        lane: lane.toDouble(),
        z: 0.96 + i * 0.085,
        y: elevated ? 0.22 * sin((i / max(1, count - 1)) * pi) : 0.0,
      ));
    }
  }

  void _spawnPowerUp() {
    final lane = _rng.nextInt(3);
    final type = PowerUpType.values[_rng.nextInt(PowerUpType.values.length)];
    powerUps.add(PowerUpEntity(type: type, lane: lane, z: 1.05));
  }

  void _updateObstacles(double dt) {
    for (final obs in obstacles) {
      obs.z -= (currentSpeed + obs.speedBonus) * dt;

      if (!obs.hit && obs.z >= _playerHitMinZ && obs.z <= _playerHitMaxZ) {
        final sameLane = (playerLane - obs.lane).abs() < 0.44;
        if (sameLane) {
          final clearedByJump = obs.type.jumpable && playerY > 0.11;
          final clearedBySlide = obs.type.slidable && isSliding;
          if (!clearedByJump && !clearedBySlide) {
            _handleCollision(obs);
          }
        } else if (!obs.nearMissChecked &&
            (playerLane - obs.lane).abs() < 1.05 &&
            obs.z < 0.02) {
          // Near miss bonus when passing close to a hazard in an adjacent lane.
          obs.nearMissChecked = true;
          if (_rng.nextDouble() < 0.42) {
            nearMisses++;
            score += 25 * _difficulty.scoreMultiplier;
            _addPopup('+25 CLOSE!', _laneToScreenX(playerLane), 0.64,
                const Color(0xFF14D4C4));
            onEvent?.call(GameEvent.nearMiss);
          }
        }
      }

      if (!obs.dodgedCounted && !obs.hit && obs.z < -0.09) {
        obs.dodgedCounted = true;
        dodged++;
      }
    }

    obstacles.removeWhere((o) => o.z < -0.32 || o.hit);
  }

  void _handleCollision(ObstacleEntity obs) {
    if (hasSpeedBoost) {
      obs.hit = true;
      dodged++;
      score += 40 * _difficulty.scoreMultiplier;
      shakeIntensity = 0.25;
      _burst(
        x: _laneToScreenX(obs.lane.toDouble()),
        y: 0.78,
        color: const Color(0xFFFF7A3D),
        count: 14,
        speed: 0.45,
      );
      _addPopup('SMASH +40', _laneToScreenX(playerLane), 0.62,
          const Color(0xFFFFA94D));
      onEvent?.call(GameEvent.smash);
      return;
    }

    if (invulnerableTimer > 0) return;

    if (hasShield) {
      obs.hit = true;
      activePowerUps.remove(PowerUpType.shield);
      maxPowerUpDurations.remove(PowerUpType.shield);
      invulnerableTimer = 1.0;
      shakeIntensity = 0.55;
      _burst(
        x: _laneToScreenX(playerLane),
        y: 0.76,
        color: const Color(0xFF37D67A),
        count: 18,
        speed: 0.48,
      );
      _addPopup('SHIELD SAVED!', _laneToScreenX(playerLane), 0.60,
          const Color(0xFF37D67A));
      onEvent?.call(GameEvent.shieldBreak);
      return;
    }

    // Fatal collision -> Game Over
    obs.hit = true;
    phase = GamePhase.gameOver;
    crashTimer = 0;
    shakeIntensity = 1.0;
    _burst(
      x: _laneToScreenX(playerLane),
      y: 0.76,
      color: const Color(0xFFFF4D6D),
      count: 26,
      speed: 0.55,
    );
    onEvent?.call(GameEvent.crash);
  }

  void _updateCoins(double dt) {
    final magnetActive = hasMagnet;
    for (final coin in coinEntities) {
      coin.z -= currentSpeed * dt;

      if (magnetActive && coin.z > -0.04 && coin.z < 0.58) {
        coin.lane += (playerLane - coin.lane) * min(1.0, dt * 11.0);
        coin.y += (playerY - coin.y) * min(1.0, dt * 9.0);
      }

      if (!coin.collected && coin.z > -0.06 && coin.z < 0.085) {
        final laneClose = (playerLane - coin.lane).abs() < (magnetActive ? 0.85 : 0.48);
        final heightClose = (playerY - coin.y).abs() < 0.34;
        if (laneClose && heightClose) {
          coin.collected = true;
          final gained = (hasDoubleCoins ? 2 : 1);
          coins += gained;
          coinCombo++;
          coinComboTimer = 1.25;
          score += (10 * gained * _difficulty.scoreMultiplier);
          onEvent?.call(GameEvent.coin);
          _burst(
            x: _laneToScreenX(coin.lane),
            y: 0.78 - coin.y * 0.16,
            color: const Color(0xFFFFD43B),
            count: 6,
            speed: 0.24,
          );
          if (hasDoubleCoins) {
            _addPopup('+2', _laneToScreenX(coin.lane), 0.69, const Color(0xFFFFD43B));
          }
        }
      }
    }

    coinEntities.removeWhere((c) => c.collected || c.z < -0.22);
  }

  void _updatePowerUps(double dt) {
    for (final pu in powerUps) {
      pu.z -= currentSpeed * dt;
      if (!pu.collected && pu.z > -0.06 && pu.z < 0.09) {
        if ((playerLane - pu.lane).abs() < 0.52) {
          pu.collected = true;
          powerUpsCollected++;
          final dur = _durationResolver(pu.type);
          activePowerUps[pu.type] = dur;
          maxPowerUpDurations[pu.type] = dur;
          score += 50 * _difficulty.scoreMultiplier;
          _burst(
            x: _laneToScreenX(pu.lane.toDouble()),
            y: 0.74,
            color: pu.type.color,
            count: 16,
            speed: 0.42,
          );
          _addPopup(pu.type.shortLabel, _laneToScreenX(playerLane), 0.58,
              pu.type.color);
          onEvent?.call(GameEvent.powerUp);
        }
      }
    }

    powerUps.removeWhere((p) => p.collected || p.z < -0.22);
  }

  void _burst({
    required double x,
    required double y,
    required Color color,
    required int count,
    required double speed,
  }) {
    for (var i = 0; i < count; i++) {
      if (particles.length >= _maxParticles) break;
      final angle = _rng.nextDouble() * pi * 2;
      final mag = (0.35 + _rng.nextDouble() * 0.65) * speed;
      particles.add(Particle(
        x: x,
        y: y,
        vx: cos(angle) * mag,
        vy: sin(angle) * mag - 0.14,
        life: 0.35 + _rng.nextDouble() * 0.25,
        maxLife: 0.6,
        size: 3.0 + _rng.nextDouble() * 4.5,
        color: color,
      ));
    }
  }

  void _addPopup(String text, double x, double y, Color color) {
    if (popups.length > 6) popups.removeAt(0);
    popups.add(FloatingPopup(text: text, x: x, y: y, color: color));
  }

  void _updateParticles(double dt) {
    for (final pt in particles) {
      pt.x += pt.vx * dt;
      pt.y += pt.vy * dt;
      pt.vy += 0.9 * dt;
      pt.life -= dt;
    }
    particles.removeWhere((pt) => pt.life <= 0);
  }

  void _updatePopups(double dt) {
    for (final p in popups) {
      p.y -= dt * 0.12;
      p.life -= dt;
    }
    popups.removeWhere((p) => p.life <= 0);
  }

  double _laneToScreenX(double lane) => 0.5 + (lane - 1.0) * 0.24;

  RunSummary buildSummary({required bool isNewBest, required int streak}) {
    return RunSummary(
      score: score.round(),
      distance: distance.round(),
      coins: (coins * _difficulty.coinMultiplier).round(),
      dodged: dodged,
      jumps: jumps,
      slides: slides,
      powerUps: powerUpsCollected,
      nearMisses: nearMisses,
      isNewBest: isNewBest,
      streak: streak,
    );
  }
}
