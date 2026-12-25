import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../game/city_painter.dart';
import '../game/game_engine.dart';
import '../models/game_models.dart';
import '../state/game_controller.dart';
import '../theme/city_theme.dart';
import 'achievements_screen.dart';
import 'characters_screen.dart';
import 'game_screen.dart';
import 'missions_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

/// Main menu with live animated 2.5D city backdrop, difficulty selector,
/// bold Play CTA, and clean bottom navigation dock.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final GameController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final GameEngine _backdropEngine;
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    _backdropEngine = GameEngine();
    _ticker = createTicker((elapsed) {
      final dt = _lastTick == Duration.zero
          ? 0.016
          : (elapsed - _lastTick).inMicroseconds / 1e6;
      _lastTick = elapsed;
      _backdropEngine.update(dt);
      if (mounted) setState(() {});
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _open(Widget screen) {
    widget.controller.playTap();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  Future<void> _startGame() async {
    await widget.controller.playTap();
    if (!mounted) return;
    _ticker.muted = true;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameScreen(controller: widget.controller),
      ),
    );
    _lastTick = Duration.zero;
    _ticker.muted = false;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final data = widget.controller.data;
        final unclaimed = widget.controller.unclaimedMissionCount;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [
                // Live animated city runner background
                CustomPaint(
                  painter: CityPainter(
                    engine: _backdropEngine,
                    character: widget.controller.selectedCharacter,
                  ),
                ),
                // Soft gradient vignette for crisp readable UI
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF0A1120).withValues(alpha: 0.72),
                        const Color(0xFF0A1120).withValues(alpha: 0.14),
                        const Color(0xFF0A1120).withValues(alpha: 0.65),
                        const Color(0xFF0A1120).withValues(alpha: 0.92),
                      ],
                      stops: const [0.0, 0.36, 0.72, 1.0],
                    ),
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      // Top currency & settings bar
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 14, 0),
                        child: Row(
                          children: [
                            _StatPill(
                              icon: Icons.monetization_on_rounded,
                              iconColor: CityTheme.gold,
                              label: '${data.coins}',
                            ),
                            const SizedBox(width: 8),
                            _StatPill(
                              icon: Icons.emoji_events_rounded,
                              iconColor: CityTheme.primaryBright,
                              label: '${data.bestScore}',
                            ),
                            if (data.currentStreak > 0) ...[
                              const SizedBox(width: 8),
                              _StatPill(
                                icon: Icons.local_fire_department_rounded,
                                iconColor: CityTheme.danger,
                                label: '${data.currentStreak}',
                              ),
                            ],
                            const Spacer(),
                            IconButton.filledTonal(
                              onPressed: () => _open(
                                SettingsScreen(controller: widget.controller),
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor:
                                    Colors.black.withValues(alpha: 0.35),
                                foregroundColor: CityTheme.textPrimary,
                              ),
                              icon: const Icon(Icons.settings_rounded, size: 22),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      // Title logo
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: CityTheme.primary.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'ENDLESS RUNNER',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.6,
                                color: Color(0xFF1A0D04),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'ESCAPE\nTHE CITY',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 44,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1.4,
                              height: 0.96,
                              color: Colors.white,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      // Difficulty pills
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 28),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0E1726).withValues(alpha: 0.78),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Row(
                          children: [
                            for (final d in Difficulty.values)
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => widget.controller.setDifficulty(d),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    padding: const EdgeInsets.symmetric(vertical: 9),
                                    decoration: BoxDecoration(
                                      color: data.difficulty == d
                                          ? d.color
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      d.label,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: data.difficulty == d
                                            ? const Color(0xFF0A1120)
                                            : CityTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Primary PLAY button
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: SizedBox(
                          width: double.infinity,
                          height: 60,
                          child: FilledButton(
                            onPressed: _startGame,
                            style: FilledButton.styleFrom(
                              backgroundColor: CityTheme.primary,
                              foregroundColor: const Color(0xFF1A0D04),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.play_arrow_rounded, size: 32),
                                SizedBox(width: 6),
                                Text(
                                  'PLAY NOW',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Bottom feature dock
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF131F33).withValues(alpha: 0.90),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _DockButton(
                                icon: Icons.directions_run_rounded,
                                label: 'Runners',
                                onTap: () => _open(
                                  CharactersScreen(controller: widget.controller),
                                ),
                              ),
                              _DockButton(
                                icon: Icons.storefront_rounded,
                                label: 'Shop',
                                onTap: () => _open(
                                  ShopScreen(controller: widget.controller),
                                ),
                              ),
                              _DockButton(
                                icon: Icons.task_alt_rounded,
                                label: 'Missions',
                                badge: unclaimed > 0 ? '$unclaimed' : null,
                                onTap: () => _open(
                                  MissionsScreen(controller: widget.controller),
                                ),
                              ),
                              _DockButton(
                                icon: Icons.military_tech_rounded,
                                label: 'Awards',
                                onTap: () => _open(
                                  AchievementsScreen(controller: widget.controller),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: iconColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 24, color: CityTheme.textPrimary),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: CityTheme.textSecondary,
                  ),
                ),
              ],
            ),
            if (badge != null)
              Positioned(
                top: -4,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: CityTheme.danger,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
