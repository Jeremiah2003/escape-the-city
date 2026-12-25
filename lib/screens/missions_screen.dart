import 'package:material_ui/material_ui.dart';

import '../state/game_controller.dart';
import '../theme/city_theme.dart';

/// Daily missions and lifetime player statistics screen.
class MissionsScreen extends StatelessWidget {
  const MissionsScreen({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final data = controller.data;
        final missions = controller.dailyMissions;

        return Scaffold(
          appBar: AppBar(title: const Text('Daily Missions')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'TODAY\'S CHALLENGES',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: CityTheme.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              for (final m in missions) ...[
                Builder(builder: (context) {
                  final prog = (data.missionProgress[m.id] ?? 0).clamp(0, m.target);
                  final claimed = data.claimedMissions.contains(m.id);
                  final ready = prog >= m.target && !claimed;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: CityTheme.bgCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: ready ? CityTheme.mint : CityTheme.border,
                        width: ready ? 1.8 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.title,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$prog / ${m.target}  ·  +${m.reward} coins',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: CityTheme.textSecondary,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: prog / m.target,
                                  minHeight: 7,
                                  backgroundColor: CityTheme.bgDeep,
                                  valueColor: AlwaysStoppedAnimation(
                                    claimed || ready
                                        ? CityTheme.mint
                                        : CityTheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          height: 38,
                          child: FilledButton(
                            onPressed: ready
                                ? () => controller.claimMission(m)
                                : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: CityTheme.mint,
                              foregroundColor: const Color(0xFF042012),
                              disabledBackgroundColor: CityTheme.bgCardLight,
                              disabledForegroundColor: claimed
                                  ? CityTheme.mint
                                  : CityTheme.textMuted,
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              claimed ? 'DONE' : 'CLAIM',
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
                }),
              ],
              const SizedBox(height: 16),
              const Text(
                'CAREER STATS',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: CityTheme.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.9,
                children: [
                  _StatBox('Best Score', '${data.bestScore}', CityTheme.primaryBright),
                  _StatBox('Best Streak', '${data.bestStreak}', CityTheme.danger),
                  _StatBox('Total Runs', '${data.totalRuns}', CityTheme.sky),
                  _StatBox('Distance', '${data.totalDistance} m', CityTheme.teal),
                  _StatBox('Coins Earned', '${data.totalCoinsEarned}', CityTheme.gold),
                  _StatBox('Hazards Dodged', '${data.totalDodged}', CityTheme.mint),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox(this.label, this.value, this.color);

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: CityTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CityTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: CityTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
