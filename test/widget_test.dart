import 'package:escape_the_city/game/game_engine.dart';
import 'package:escape_the_city/models/game_models.dart';
import 'package:escape_the_city/screens/home_screen.dart';
import 'package:escape_the_city/services/audio_service.dart';
import 'package:escape_the_city/services/save_service.dart';
import 'package:escape_the_city/state/game_controller.dart';
import 'package:escape_the_city/theme/city_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('GameEngine simulation', () {
    test('lane switches, jump clears barrier, and slide clears overhead gate', () {
      final engine = GameEngine(difficulty: Difficulty.easy, seed: 1);
      engine.startRun();
      expect(engine.targetLane, 1);

      engine.moveLeft();
      expect(engine.targetLane, 0);
      engine.moveLeft(); // clamped at 0
      expect(engine.targetLane, 0);
      engine.moveRight();
      expect(engine.targetLane, 1);

      // Jumping clears barrier in same lane
      engine.obstacles.clear();
      engine.obstacles.add(
        ObstacleEntity(type: ObstacleType.barrier, lane: 1, z: 0.18),
      );
      engine.jump();
      for (var i = 0; i < 16; i++) {
        engine.update(0.02);
      }
      expect(engine.phase, GamePhase.playing);

      // Sliding clears overhead gate in same lane
      engine.playerY = 0;
      engine.playerVy = 0;
      engine.obstacles.clear();
      engine.obstacles.add(
        ObstacleEntity(type: ObstacleType.overheadGate, lane: 1, z: 0.05),
      );
      engine.slide();
      for (var i = 0; i < 5; i++) {
        engine.update(0.02);
      }
      expect(engine.phase, GamePhase.playing);
    });

    test('shield absorbs a collision and fatal crash ends the run', () {
      final engine = GameEngine(difficulty: Difficulty.medium, seed: 2);
      engine.startRun();

      // Give player a shield and spawn car straight ahead
      engine.activePowerUps[PowerUpType.shield] = 5.0;
      engine.maxPowerUpDurations[PowerUpType.shield] = 5.0;
      engine.obstacles.clear();
      engine.obstacles.add(
        ObstacleEntity(type: ObstacleType.car, lane: 1, z: 0.02),
      );
      engine.update(0.02);
      expect(engine.phase, GamePhase.playing);
      expect(engine.hasShield, isFalse);

      // Clear invulnerability and collide without shield -> game over
      engine.invulnerableTimer = 0;
      engine.obstacles.add(
        ObstacleEntity(type: ObstacleType.roadblock, lane: 1, z: 0.02),
      );
      engine.update(0.02);
      expect(engine.phase, GamePhase.gameOver);
    });

    test('double coins multiplies coin pickup value', () {
      final engine = GameEngine(difficulty: Difficulty.easy, seed: 3);
      engine.startRun();
      engine.coinEntities.clear();
      engine.activePowerUps[PowerUpType.doubleCoins] = 6.0;
      engine.coinEntities.add(CoinEntity(lane: 1, z: 0.03));
      engine.update(0.01);
      expect(engine.coins, 2);
    });
  });

  group('GameController progression & persistence', () {
    test('records runs, upgrades power-ups, unlocks characters, and saves', () async {
      final prefs = await SharedPreferences.getInstance();
      final controller = GameController(
        saveService: SaveService(prefs),
        audioService: NoopAudioService(),
        clock: () => DateTime(2026, 12, 25),
      );
      await controller.init();

      final engine = GameEngine(difficulty: Difficulty.medium, seed: 4);
      engine.startRun();
      engine.score = 600;
      engine.distance = 450;
      engine.coins = 200;
      engine.dodged = 20;

      final summary = await controller.recordRun(engine);
      expect(summary.isNewBest, isTrue);
      expect(controller.data.bestScore, 600);
      expect(controller.data.unlockedAchievements, contains('first_run'));
      expect(controller.data.unlockedAchievements, contains('score_500'));

      // Buy Tempo character (180 coins)
      final tempo = CharacterDef.byId('tempo');
      final bought = await controller.selectOrBuyCharacter(tempo);
      expect(bought, isTrue);
      expect(controller.selectedCharacter.id, 'tempo');

      // Upgrade magnet
      final upgraded = await controller.upgradePowerUp(UpgradeType.magnet);
      expect(upgraded, isTrue);
      expect(controller.data.upgradeLevel(UpgradeType.magnet), 2);

      // Verify persisted across fresh controller instance
      final reloaded = GameController(
        saveService: SaveService(prefs),
        audioService: NoopAudioService(),
        clock: () => DateTime(2026, 12, 25),
      );
      await reloaded.init();
      expect(reloaded.data.bestScore, 600);
      expect(reloaded.selectedCharacter.id, 'tempo');
      expect(reloaded.data.upgradeLevel(UpgradeType.magnet), 2);
    });
  });

  testWidgets('HomeScreen renders menu and navigates to shop & runners', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final controller = GameController(
      saveService: SaveService(prefs),
      audioService: NoopAudioService(),
    );
    await controller.init();

    await tester.pumpWidget(
      MaterialApp(
        theme: CityTheme.buildTheme(),
        home: HomeScreen(controller: controller),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('PLAY NOW'), findsOneWidget);
    expect(find.text('Runners'), findsOneWidget);
    expect(find.text('Shop'), findsOneWidget);
    expect(find.text('Missions'), findsOneWidget);
    expect(find.text('Awards'), findsOneWidget);

    await tester.tap(find.text('Shop'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Power-Up Shop'), findsOneWidget);
  });
}
