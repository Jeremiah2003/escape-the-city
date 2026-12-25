import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../game/city_painter.dart';
import '../models/game_models.dart';
import '../state/game_controller.dart';
import '../theme/city_theme.dart';

/// Character selection screen with live animated runner previews.
class CharactersScreen extends StatefulWidget {
  const CharactersScreen({super.key, required this.controller});

  final GameController controller;

  @override
  State<CharactersScreen> createState() => _CharactersScreenState();
}

class _CharactersScreenState extends State<CharactersScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _animPhase = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      if (mounted) {
        setState(() => _animPhase = elapsed.inMicroseconds / 1e6 * 10.5);
      }
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final data = widget.controller.data;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Runners'),
            actions: [
              _CoinBadge(coins: data.coins),
              const SizedBox(width: 16),
            ],
          ),
          body: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.78,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: CharacterDef.all.length,
            itemBuilder: (context, index) {
              final character = CharacterDef.all[index];
              final unlocked = data.unlockedCharacters.contains(character.id);
              final selected = data.selectedCharacterId == character.id;
              final canAfford = data.coins >= character.cost;

              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CityTheme.bgCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected ? character.jacketColor : CityTheme.border,
                    width: selected ? 2.2 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: CityTheme.bgDeep,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: CustomPaint(
                          painter: CharacterPreviewPainter(
                            character: character,
                            animPhase: _animPhase + index * 0.7,
                            scale: 0.92,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      character.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      character.tagline,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: CityTheme.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 36,
                      child: FilledButton(
                        onPressed: selected
                            ? null
                            : (unlocked || canAfford)
                                ? () => widget.controller
                                    .selectOrBuyCharacter(character)
                                : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: unlocked
                              ? character.jacketColor
                              : CityTheme.gold,
                          foregroundColor: const Color(0xFF0E1726),
                          disabledBackgroundColor: selected
                              ? CityTheme.mint.withValues(alpha: 0.22)
                              : CityTheme.bgCardLight,
                          disabledForegroundColor: selected
                              ? CityTheme.mint
                              : CityTheme.textMuted,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          selected
                              ? 'EQUIPPED'
                              : unlocked
                                  ? 'SELECT'
                                  : '${character.cost} coins',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _CoinBadge extends StatelessWidget {
  const _CoinBadge({required this.coins});
  final int coins;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: CityTheme.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: CityTheme.gold.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.monetization_on_rounded,
              size: 16, color: CityTheme.gold),
          const SizedBox(width: 5),
          Text(
            '$coins',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
