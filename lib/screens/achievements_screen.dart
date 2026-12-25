import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../state/game_controller.dart';
import '../theme/city_theme.dart';

/// Achievements / badges screen showing unlocked milestones and progress.
class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final data = controller.data;
        final total = AchievementDef.all.length;
        final unlockedCount = data.unlockedAchievements.length;

        return Scaffold(
          appBar: AppBar(
            title: Text('Awards ($unlockedCount/$total)'),
          ),
          body: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: total,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final a = AchievementDef.all[index];
              final unlocked = data.unlockedAchievements.contains(a.id);
              final progress = a.progressOf(data).clamp(0, a.target);

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: CityTheme.bgCard,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: unlocked
                        ? CityTheme.gold.withValues(alpha: 0.7)
                        : CityTheme.border,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: unlocked
                            ? CityTheme.gold.withValues(alpha: 0.2)
                            : CityTheme.bgDeep,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        a.icon,
                        color: unlocked ? CityTheme.gold : CityTheme.textMuted,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  a.title,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: unlocked
                                        ? Colors.white
                                        : CityTheme.textSecondary,
                                  ),
                                ),
                              ),
                              Text(
                                unlocked ? 'UNLOCKED' : '+${a.reward}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: unlocked
                                      ? CityTheme.gold
                                      : CityTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            a.description,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: CityTheme.textMuted,
                            ),
                          ),
                          const SizedBox(height: 7),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress / a.target,
                              minHeight: 5,
                              backgroundColor: CityTheme.bgDeep,
                              valueColor: AlwaysStoppedAnimation(
                                unlocked ? CityTheme.gold : CityTheme.teal,
                              ),
                            ),
                          ),
                        ],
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
