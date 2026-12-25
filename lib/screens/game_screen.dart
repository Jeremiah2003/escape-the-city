import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../game/city_painter.dart';
import '../game/game_engine.dart';
import '../models/game_models.dart';
import '../state/game_controller.dart';
import '../theme/city_theme.dart';

/// Full-screen 60fps gameplay screen with responsive swipe & keyboard controls,
/// floating HUD, active power-up timers, Pause overlay, and Game Over summary.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.controller});

  final GameController controller;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final GameEngine _engine;
  late final Ticker _ticker;
  final FocusNode _focusNode = FocusNode();

  Duration _lastTick = Duration.zero;
  Offset? _dragStart;
  bool _swipeHandled = false;
  bool _summaryRecorded = false;
  RunSummary? _summary;
  bool _showControlHint = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _engine = GameEngine(
      difficulty: widget.controller.data.difficulty,
      durationResolver: widget.controller.data.powerUpDuration,
      onEvent: (event) {
        widget.controller.handleGameEvent(event);
        if (event == GameEvent.crash) {
          _onGameOver();
        }
      },
    );
    _engine.startRun();
    widget.controller.audio.startMusic();

    _ticker = createTicker((elapsed) {
      final dt = _lastTick == Duration.zero
          ? 0.016
          : (elapsed - _lastTick).inMicroseconds / 1e6;
      _lastTick = elapsed;
      _engine.update(dt);
      if (_showControlHint && _engine.distance > 90) {
        _showControlHint = false;
      }
      if (mounted) setState(() {});
    })
      ..start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _focusNode.dispose();
    widget.controller.audio.pauseMusic();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (_engine.phase == GamePhase.playing) {
        _togglePause();
      }
      widget.controller.audio.pauseMusic();
    }
  }

  Future<void> _onGameOver() async {
    if (_summaryRecorded) return;
    _summaryRecorded = true;
    await widget.controller.audio.pauseMusic();
    final summary = await widget.controller.recordRun(_engine);
    if (mounted) {
      setState(() => _summary = summary);
    }
  }

  void _togglePause() {
    widget.controller.playTap();
    setState(() {
      if (_engine.phase == GamePhase.playing) {
        _engine.pause();
        widget.controller.audio.pauseMusic();
      } else if (_engine.phase == GamePhase.paused) {
        _lastTick = Duration.zero;
        _engine.resume();
        widget.controller.audio.startMusic();
      }
    });
  }

  void _restart() {
    widget.controller.playTap();
    setState(() {
      _summaryRecorded = false;
      _summary = null;
      _showControlHint = false;
      _engine.configure(
        difficulty: widget.controller.data.difficulty,
        durationResolver: widget.controller.data.powerUpDuration,
      );
      _engine.startRun();
      _lastTick = Duration.zero;
    });
    widget.controller.audio.startMusic();
  }

  void _onPanStart(DragStartDetails details) {
    _dragStart = details.localPosition;
    _swipeHandled = false;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_swipeHandled || _dragStart == null) return;
    final delta = details.localPosition - _dragStart!;
    const threshold = 24.0;
    if (delta.distance < threshold) return;

    _swipeHandled = true;
    if (delta.dx.abs() > delta.dy.abs()) {
      if (delta.dx > 0) {
        _engine.moveRight();
      } else {
        _engine.moveLeft();
      }
    } else {
      if (delta.dy < 0) {
        _engine.jump();
      } else {
        _engine.slide();
      }
    }
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA) {
      _engine.moveLeft();
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowRight || key == LogicalKeyboardKey.keyD) {
      _engine.moveRight();
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.keyW ||
        key == LogicalKeyboardKey.space) {
      _engine.jump();
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.keyS) {
      _engine.slide();
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.keyP) {
      if (_engine.phase == GamePhase.playing || _engine.phase == GamePhase.paused) {
        _togglePause();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final character = widget.controller.selectedCharacter;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKey,
        child: PopScope(
          canPop: _engine.phase != GamePhase.playing,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _engine.phase == GamePhase.playing) {
              _togglePause();
            }
          },
          child: Scaffold(
            body: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: _onPanStart,
              onPanUpdate: _onPanUpdate,
              onPanEnd: (_) => _dragStart = null,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    painter: CityPainter(
                      engine: _engine,
                      character: character,
                    ),
                  ),
                  // Top HUD
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _HudCard(
                                children: [
                                  Text(
                                    '${_engine.score.round()}',
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      height: 1.0,
                                      fontFeatures: [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${_engine.distance.round()} m  ·  ${_engine.difficulty.label}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: CityTheme.textSecondary,
                                      fontFeatures: [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              _HudCoinPill(coins: _engine.coins),
                              const SizedBox(width: 8),
                              if (_engine.phase == GamePhase.playing)
                                IconButton.filled(
                                  onPressed: _togglePause,
                                  style: IconButton.styleFrom(
                                    backgroundColor:
                                        Colors.black.withValues(alpha: 0.48),
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(Icons.pause_rounded, size: 24),
                                ),
                            ],
                          ),
                          // Active power-up progress bars
                          if (_engine.activePowerUps.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                for (final entry in _engine.activePowerUps.entries)
                                  _PowerUpBar(
                                    type: entry.key,
                                    remaining: entry.value,
                                    maxDuration: _engine
                                            .maxPowerUpDurations[entry.key] ??
                                        entry.key.baseDuration,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  // Subtle swipe hint at start of first run
                  if (_showControlHint && _engine.phase == GamePhase.playing)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 42,
                      child: IgnorePointer(
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              '←  Swipe lanes   •   ↑ Jump   •   ↓ Slide  →',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Pause Overlay
                  if (_engine.phase == GamePhase.paused)
                    _PauseOverlay(
                      score: _engine.score.round(),
                      onResume: _togglePause,
                      onRestart: _restart,
                      onMenu: () {
                        widget.controller.playTap();
                        Navigator.of(context).pop();
                      },
                    ),
                  // Game Over Overlay
                  if (_engine.phase == GamePhase.gameOver && _summary != null)
                    _GameOverOverlay(
                      summary: _summary!,
                      bestScore: widget.controller.data.bestScore,
                      onRestart: _restart,
                      onMenu: () {
                        widget.controller.playTap();
                        Navigator.of(context).pop();
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HudCard extends StatelessWidget {
  const _HudCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class _HudCoinPill extends StatelessWidget {
  const _HudCoinPill({required this.coins});
  final int coins;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: CityTheme.gold.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.monetization_on_rounded,
              size: 18, color: CityTheme.gold),
          const SizedBox(width: 5),
          Text(
            '$coins',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _PowerUpBar extends StatelessWidget {
  const _PowerUpBar({
    required this.type,
    required this.remaining,
    required this.maxDuration,
  });

  final PowerUpType type;
  final double remaining;
  final double maxDuration;

  @override
  Widget build(BuildContext context) {
    final pct = (remaining / maxDuration).clamp(0.0, 1.0);
    return Container(
      width: 118,
      padding: const EdgeInsets.fromLTRB(8, 5, 8, 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: type.color.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(type.icon, size: 13, color: type.color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  type.shortLabel,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: type.color,
                  ),
                ),
              ),
              Text(
                '${remaining.toStringAsFixed(0)}s',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 4,
              backgroundColor: Colors.white.withValues(alpha: 0.16),
              valueColor: AlwaysStoppedAnimation(type.color),
            ),
          ),
        ],
      ),
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({
    required this.score,
    required this.onResume,
    required this.onRestart,
    required this.onMenu,
  });

  final int score;
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF0A1120).withValues(alpha: 0.76),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 28),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: CityTheme.bgCard,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: CityTheme.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'PAUSED',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Current score: $score',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: CityTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: onResume,
                  style: FilledButton.styleFrom(
                    backgroundColor: CityTheme.primary,
                    foregroundColor: const Color(0xFF1A0D04),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text(
                    'RESUME',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onRestart,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: CityTheme.border),
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Restart'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onMenu,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: CityTheme.textSecondary,
                        side: const BorderSide(color: CityTheme.border),
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Menu'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GameOverOverlay extends StatelessWidget {
  const _GameOverOverlay({
    required this.summary,
    required this.bestScore,
    required this.onRestart,
    required this.onMenu,
  });

  final RunSummary summary;
  final int bestScore;
  final VoidCallback onRestart;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF0A1120).withValues(alpha: 0.78),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: CityTheme.bgCard,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: summary.isNewBest ? CityTheme.gold : CityTheme.border,
              width: summary.isNewBest ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (summary.isNewBest)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: CityTheme.gold,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'NEW BEST!',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                      color: Color(0xFF1F1600),
                    ),
                  ),
                ),
              const Text(
                'RUN OVER',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${summary.score}',
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w900,
                  color: CityTheme.primaryBright,
                  height: 1.0,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Best: $bestScore',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: CityTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _MiniStat(
                    label: 'Distance',
                    value: '${summary.distance} m',
                    color: CityTheme.sky,
                  ),
                  const SizedBox(width: 8),
                  _MiniStat(
                    label: 'Coins',
                    value: '+${summary.coins}',
                    color: CityTheme.gold,
                  ),
                  const SizedBox(width: 8),
                  _MiniStat(
                    label: 'Dodged',
                    value: '${summary.dodged}',
                    color: CityTheme.teal,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton.icon(
                  onPressed: onRestart,
                  style: FilledButton.styleFrom(
                    backgroundColor: CityTheme.primary,
                    foregroundColor: const Color(0xFF1A0D04),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.replay_rounded, size: 22),
                  label: const Text(
                    'PLAY AGAIN',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: TextButton(
                  onPressed: onMenu,
                  style: TextButton.styleFrom(
                    foregroundColor: CityTheme.textSecondary,
                  ),
                  child: const Text(
                    'Back to Menu',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: CityTheme.bgDeep,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: CityTheme.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: CityTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
