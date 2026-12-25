import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../state/game_controller.dart';
import '../theme/city_theme.dart';

/// Power-up upgrade shop screen.
class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final data = controller.data;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Power-Up Shop'),
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 16),
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: CityTheme.bgCard,
                  borderRadius: BorderRadius.circular(20),
                  border:
                      Border.all(color: CityTheme.gold.withValues(alpha: 0.45)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.monetization_on_rounded,
                        size: 16, color: CityTheme.gold),
                    const SizedBox(width: 5),
                    Text(
                      '${data.coins}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          body: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: UpgradeType.values.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final type = UpgradeType.values[index];
              final level = data.upgradeLevel(type);
              final isMax = level >= 5;
              final cost = type.costForNextLevel(level);
              final canAfford = !isMax && data.coins >= cost;
              final duration = data.powerUpDuration(type.powerUp);

              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: CityTheme.bgCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: CityTheme.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: type.powerUp.color.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: type.powerUp.color.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Icon(type.powerUp.icon,
                          color: type.powerUp.color, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            type.label,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${duration.toStringAsFixed(1)}s duration  ·  Lv $level/5',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: type.powerUp.color,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              for (var i = 1; i <= 5; i++)
                                Expanded(
                                  child: Container(
                                    height: 6,
                                    margin: const EdgeInsets.only(right: 4),
                                    decoration: BoxDecoration(
                                      color: i <= level
                                          ? type.powerUp.color
                                          : CityTheme.bgDeep,
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      height: 40,
                      child: FilledButton(
                        onPressed: canAfford
                            ? () => controller.upgradePowerUp(type)
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: CityTheme.gold,
                          foregroundColor: const Color(0xFF1F1600),
                          disabledBackgroundColor: isMax
                              ? CityTheme.mint.withValues(alpha: 0.2)
                              : CityTheme.bgCardLight,
                          disabledForegroundColor: isMax
                              ? CityTheme.mint
                              : CityTheme.textMuted,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          isMax ? 'MAX' : '$cost',
                          style: const TextStyle(
                            fontSize: 13,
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
