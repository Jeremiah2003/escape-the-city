import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import '../state/game_controller.dart';
import '../theme/city_theme.dart';

/// Settings screen for difficulty, independent audio volumes, haptics, and reset.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final GameController controller;

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: CityTheme.bgCard,
        title: const Text('Reset progress?'),
        content: const Text(
          'This clears your high score, coins, unlocked runners, upgrades, and awards.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: CityTheme.danger),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.resetProgress();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Progress reset')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final data = controller.data;
        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SectionCard(
                title: 'DIFFICULTY',
                child: Row(
                  children: [
                    for (final d in Difficulty.values)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text(d.label),
                            selected: data.difficulty == d,
                            selectedColor: d.color,
                            labelStyle: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: data.difficulty == d
                                  ? const Color(0xFF0A1120)
                                  : Colors.white,
                            ),
                            onSelected: (_) => controller.setDifficulty(d),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'AUDIO & FEEDBACK',
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.music_note_rounded,
                            color: CityTheme.teal),
                        const SizedBox(width: 10),
                        const Text(
                          'Music',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Expanded(
                          child: Slider(
                            value: data.musicVolume,
                            onChanged: controller.setMusicVolume,
                          ),
                        ),
                        SizedBox(
                          width: 38,
                          child: Text(
                            '${(data.musicVolume * 100).round()}%',
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 12,
                              color: CityTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Icon(Icons.volume_up_rounded,
                            color: CityTheme.primary),
                        const SizedBox(width: 10),
                        const Text(
                          'SFX',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Expanded(
                          child: Slider(
                            value: data.sfxVolume,
                            onChanged: controller.setSfxVolume,
                          ),
                        ),
                        SizedBox(
                          width: 38,
                          child: Text(
                            '${(data.sfxVolume * 100).round()}%',
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 12,
                              color: CityTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Haptic feedback',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Subtle vibrations on jump, slide, and impact',
                        style: TextStyle(fontSize: 12, color: CityTheme.textMuted),
                      ),
                      value: data.hapticsEnabled,
                      onChanged: controller.setHapticsEnabled,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'DATA',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.restore_rounded,
                      color: CityTheme.danger),
                  title: const Text(
                    'Reset all progress',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: CityTheme.danger,
                    ),
                  ),
                  subtitle: const Text(
                    'Clear coins, high scores, and unlocked items',
                    style: TextStyle(fontSize: 12, color: CityTheme.textMuted),
                  ),
                  onTap: () => _confirmReset(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CityTheme.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: CityTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: CityTheme.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
