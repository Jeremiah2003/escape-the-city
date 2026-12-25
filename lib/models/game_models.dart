import 'dart:convert';
import 'package:material_ui/material_ui.dart';

enum Difficulty {
  easy(
    label: 'Easy',
    startSpeed: 0.56,
    maxSpeed: 1.05,
    spawnScale: 1.24,
    scoreMultiplier: 1.0,
    coinMultiplier: 1.0,
    color: Color(0xFF37D67A),
  ),
  medium(
    label: 'Medium',
    startSpeed: 0.72,
    maxSpeed: 1.32,
    spawnScale: 1.0,
    scoreMultiplier: 1.35,
    coinMultiplier: 1.25,
    color: Color(0xFFFFA94D),
  ),
  hard(
    label: 'Hard',
    startSpeed: 0.90,
    maxSpeed: 1.62,
    spawnScale: 0.80,
    scoreMultiplier: 1.8,
    coinMultiplier: 1.6,
    color: Color(0xFFFF4D6D),
  );

  const Difficulty({
    required this.label,
    required this.startSpeed,
    required this.maxSpeed,
    required this.spawnScale,
    required this.scoreMultiplier,
    required this.coinMultiplier,
    required this.color,
  });

  final String label;
  final double startSpeed;
  final double maxSpeed;
  final double spawnScale;
  final double scoreMultiplier;
  final double coinMultiplier;
  final Color color;
}

enum ObstacleType {
  barrier(jumpable: true, slidable: false, moving: false),
  construction(jumpable: true, slidable: false, moving: false),
  brokenRoad(jumpable: true, slidable: false, moving: false),
  overheadGate(jumpable: false, slidable: true, moving: false),
  roadblock(jumpable: false, slidable: false, moving: false),
  car(jumpable: false, slidable: false, moving: true),
  police(jumpable: false, slidable: false, moving: true);

  const ObstacleType({
    required this.jumpable,
    required this.slidable,
    required this.moving,
  });

  final bool jumpable;
  final bool slidable;
  final bool moving;
}

enum PowerUpType {
  magnet(
    label: 'Magnet',
    shortLabel: 'MAGNET',
    baseDuration: 7.0,
    color: Color(0xFF14D4C4),
    icon: Icons.bolt_rounded,
  ),
  shield(
    label: 'Shield',
    shortLabel: 'SHIELD',
    baseDuration: 9.0,
    color: Color(0xFF37D67A),
    icon: Icons.shield_rounded,
  ),
  speedBoost(
    label: 'Turbo',
    shortLabel: 'TURBO',
    baseDuration: 4.5,
    color: Color(0xFFFF7A3D),
    icon: Icons.local_fire_department_rounded,
  ),
  doubleCoins(
    label: '2× Coins',
    shortLabel: '2× COINS',
    baseDuration: 8.5,
    color: Color(0xFFFFD43B),
    icon: Icons.monetization_on_rounded,
  ),
  slowMotion(
    label: 'Slow-Mo',
    shortLabel: 'SLOW-MO',
    baseDuration: 5.5,
    color: Color(0xFF9775FA),
    icon: Icons.slow_motion_video_rounded,
  );

  const PowerUpType({
    required this.label,
    required this.shortLabel,
    required this.baseDuration,
    required this.color,
    required this.icon,
  });

  final String label;
  final String shortLabel;
  final double baseDuration;
  final Color color;
  final IconData icon;
}

enum UpgradeType {
  magnet(
    label: 'Coin Magnet',
    description: 'Longer coin pull radius & duration',
    powerUp: PowerUpType.magnet,
    baseCost: 80,
  ),
  shield(
    label: 'City Shield',
    description: 'Extra seconds of crash protection',
    powerUp: PowerUpType.shield,
    baseCost: 100,
  ),
  speedBoost(
    label: 'Turbo Boost',
    description: 'Smash through obstacles longer',
    powerUp: PowerUpType.speedBoost,
    baseCost: 110,
  ),
  doubleCoins(
    label: 'Double Coins',
    description: 'Extend the 2× gold multiplier',
    powerUp: PowerUpType.doubleCoins,
    baseCost: 120,
  ),
  slowMotion(
    label: 'Time Warp',
    description: 'Longer slow-motion focus window',
    powerUp: PowerUpType.slowMotion,
    baseCost: 90,
  );

  const UpgradeType({
    required this.label,
    required this.description,
    required this.powerUp,
    required this.baseCost,
  });

  final String label;
  final String description;
  final PowerUpType powerUp;
  final int baseCost;

  int costForNextLevel(int currentLevel) => baseCost + (currentLevel - 1) * 75;
}

enum CharacterAccessory { cap, headphones, visor, bandana, crown }

class CharacterDef {
  const CharacterDef({
    required this.id,
    required this.name,
    required this.tagline,
    required this.cost,
    required this.jacketColor,
    required this.pantsColor,
    required this.accentColor,
    required this.skinColor,
    required this.shoeColor,
    required this.accessory,
  });

  final String id;
  final String name;
  final String tagline;
  final int cost;
  final Color jacketColor;
  final Color pantsColor;
  final Color accentColor;
  final Color skinColor;
  final Color shoeColor;
  final CharacterAccessory accessory;

  static const List<CharacterDef> all = [
    CharacterDef(
      id: 'kofi',
      name: 'Sprint',
      tagline: 'Street runner',
      cost: 0,
      jacketColor: Color(0xFFFF7A3D),
      pantsColor: Color(0xFF1F2A44),
      accentColor: Color(0xFFFFD43B),
      skinColor: Color(0xFF8D5524),
      shoeColor: Color(0xFFF8FAFC),
      accessory: CharacterAccessory.cap,
    ),
    CharacterDef(
      id: 'tempo',
      name: 'Tempo',
      tagline: 'Beat chaser',
      cost: 180,
      jacketColor: Color(0xFF14D4C4),
      pantsColor: Color(0xFF182235),
      accentColor: Color(0xFFFF4D6D),
      skinColor: Color(0xFFC68642),
      shoeColor: Color(0xFFFFD43B),
      accessory: CharacterAccessory.headphones,
    ),
    CharacterDef(
      id: 'nova',
      name: 'Nova',
      tagline: 'Skyline dash',
      cost: 350,
      jacketColor: Color(0xFF9775FA),
      pantsColor: Color(0xFF111827),
      accentColor: Color(0xFF14D4C4),
      skinColor: Color(0xFF6B3E26),
      shoeColor: Color(0xFF14D4C4),
      accessory: CharacterAccessory.visor,
    ),
    CharacterDef(
      id: 'blaze',
      name: 'Blaze',
      tagline: 'Night courier',
      cost: 550,
      jacketColor: Color(0xFFFF4D6D),
      pantsColor: Color(0xFF202736),
      accentColor: Color(0xFFFFA94D),
      skinColor: Color(0xFF7B4828),
      shoeColor: Color(0xFFFFA94D),
      accessory: CharacterAccessory.bandana,
    ),
    CharacterDef(
      id: 'apex',
      name: 'Apex',
      tagline: 'City legend',
      cost: 900,
      jacketColor: Color(0xFFFFD43B),
      pantsColor: Color(0xFF161E2E),
      accentColor: Color(0xFFF8FAFC),
      skinColor: Color(0xFF9A6030),
      shoeColor: Color(0xFFFF7A3D),
      accessory: CharacterAccessory.crown,
    ),
  ];

  static CharacterDef byId(String id) {
    return all.firstWhere((c) => c.id == id, orElse: () => all.first);
  }
}

enum MissionMetric { coins, distance, dodged, jumps, slides, powerUps }

class MissionDef {
  const MissionDef({
    required this.id,
    required this.title,
    required this.metric,
    required this.target,
    required this.reward,
  });

  final String id;
  final String title;
  final MissionMetric metric;
  final int target;
  final int reward;

  static const List<MissionDef> pool = [
    MissionDef(id: 'm_coins_40', title: 'Collect 40 coins', metric: MissionMetric.coins, target: 40, reward: 60),
    MissionDef(id: 'm_dist_500', title: 'Run 500 m', metric: MissionMetric.distance, target: 500, reward: 70),
    MissionDef(id: 'm_dodge_15', title: 'Dodge 15 hazards', metric: MissionMetric.dodged, target: 15, reward: 65),
    MissionDef(id: 'm_jump_12', title: 'Jump 12 barriers', metric: MissionMetric.jumps, target: 12, reward: 55),
    MissionDef(id: 'm_slide_10', title: 'Slide under 10 gates', metric: MissionMetric.slides, target: 10, reward: 60),
    MissionDef(id: 'm_pu_3', title: 'Grab 3 power-ups', metric: MissionMetric.powerUps, target: 3, reward: 75),
    MissionDef(id: 'm_coins_100', title: 'Collect 100 coins', metric: MissionMetric.coins, target: 100, reward: 120),
    MissionDef(id: 'm_dist_1000', title: 'Run 1,000 m', metric: MissionMetric.distance, target: 1000, reward: 130),
    MissionDef(id: 'm_dodge_35', title: 'Dodge 35 hazards', metric: MissionMetric.dodged, target: 35, reward: 110),
  ];

  static List<MissionDef> forDateKey(String dateKey) {
    final seed = dateKey.hashCode.abs();
    final indices = <int>{};
    var cursor = seed;
    while (indices.length < 3) {
      indices.add(cursor % pool.length);
      cursor = cursor * 31 + 7;
    }
    return indices.map((i) => pool[i]).toList();
  }
}

class AchievementDef {
  const AchievementDef({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.reward,
    required this.progressOf,
    required this.target,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final int reward;
  final int Function(SaveData data) progressOf;
  final int target;

  static final List<AchievementDef> all = [
    AchievementDef(
      id: 'first_run',
      title: 'First Escape',
      description: 'Finish your first run',
      icon: Icons.directions_run_rounded,
      reward: 40,
      target: 1,
      progressOf: (d) => d.totalRuns,
    ),
    AchievementDef(
      id: 'score_500',
      title: 'Block Runner',
      description: 'Score 500 in a single run',
      icon: Icons.star_rounded,
      reward: 75,
      target: 500,
      progressOf: (d) => d.bestScore,
    ),
    AchievementDef(
      id: 'score_2000',
      title: 'Skyline Ace',
      description: 'Score 2,000 in a single run',
      icon: Icons.emoji_events_rounded,
      reward: 160,
      target: 2000,
      progressOf: (d) => d.bestScore,
    ),
    AchievementDef(
      id: 'coins_250',
      title: 'Street Saver',
      description: 'Earn 250 lifetime coins',
      icon: Icons.monetization_on_rounded,
      reward: 90,
      target: 250,
      progressOf: (d) => d.totalCoinsEarned,
    ),
    AchievementDef(
      id: 'coins_1000',
      title: 'Gold Rush',
      description: 'Earn 1,000 lifetime coins',
      icon: Icons.diamond_rounded,
      reward: 200,
      target: 1000,
      progressOf: (d) => d.totalCoinsEarned,
    ),
    AchievementDef(
      id: 'dist_3000',
      title: 'Marathon',
      description: 'Run 3,000 m total',
      icon: Icons.route_rounded,
      reward: 120,
      target: 3000,
      progressOf: (d) => d.totalDistance,
    ),
    AchievementDef(
      id: 'dodge_100',
      title: 'Quick Feet',
      description: 'Dodge 100 obstacles total',
      icon: Icons.flash_on_rounded,
      reward: 140,
      target: 100,
      progressOf: (d) => d.totalDodged,
    ),
    AchievementDef(
      id: 'crew_3',
      title: 'Squad Goals',
      description: 'Unlock 3 runners',
      icon: Icons.group_rounded,
      reward: 150,
      target: 3,
      progressOf: (d) => d.unlockedCharacters.length,
    ),
  ];
}

class RunSummary {
  const RunSummary({
    required this.score,
    required this.distance,
    required this.coins,
    required this.dodged,
    required this.jumps,
    required this.slides,
    required this.powerUps,
    required this.nearMisses,
    required this.isNewBest,
    required this.streak,
  });

  final int score;
  final int distance;
  final int coins;
  final int dodged;
  final int jumps;
  final int slides;
  final int powerUps;
  final int nearMisses;
  final bool isNewBest;
  final int streak;
}

class SaveData {
  const SaveData({
    this.coins = 0,
    this.bestScore = 0,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.totalRuns = 0,
    this.totalDistance = 0,
    this.totalCoinsEarned = 0,
    this.totalDodged = 0,
    this.selectedCharacterId = 'kofi',
    this.unlockedCharacters = const ['kofi'],
    this.upgradeLevels = const {},
    this.missionDate = '',
    this.missionProgress = const {},
    this.claimedMissions = const [],
    this.unlockedAchievements = const [],
    this.difficulty = Difficulty.medium,
    this.musicVolume = 0.45,
    this.sfxVolume = 0.85,
    this.hapticsEnabled = true,
  });

  final int coins;
  final int bestScore;
  final int currentStreak;
  final int bestStreak;
  final int totalRuns;
  final int totalDistance;
  final int totalCoinsEarned;
  final int totalDodged;
  final String selectedCharacterId;
  final List<String> unlockedCharacters;
  final Map<String, int> upgradeLevels;
  final String missionDate;
  final Map<String, int> missionProgress;
  final List<String> claimedMissions;
  final List<String> unlockedAchievements;
  final Difficulty difficulty;
  final double musicVolume;
  final double sfxVolume;
  final bool hapticsEnabled;

  int upgradeLevel(UpgradeType type) => (upgradeLevels[type.name] ?? 1).clamp(1, 5);

  double powerUpDuration(PowerUpType type) {
    final matching = UpgradeType.values.where((u) => u.powerUp == type);
    if (matching.isEmpty) return type.baseDuration;
    final lvl = upgradeLevel(matching.first);
    return type.baseDuration + (lvl - 1) * 1.4;
  }

  SaveData copyWith({
    int? coins,
    int? bestScore,
    int? currentStreak,
    int? bestStreak,
    int? totalRuns,
    int? totalDistance,
    int? totalCoinsEarned,
    int? totalDodged,
    String? selectedCharacterId,
    List<String>? unlockedCharacters,
    Map<String, int>? upgradeLevels,
    String? missionDate,
    Map<String, int>? missionProgress,
    List<String>? claimedMissions,
    List<String>? unlockedAchievements,
    Difficulty? difficulty,
    double? musicVolume,
    double? sfxVolume,
    bool? hapticsEnabled,
  }) {
    return SaveData(
      coins: coins ?? this.coins,
      bestScore: bestScore ?? this.bestScore,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      totalRuns: totalRuns ?? this.totalRuns,
      totalDistance: totalDistance ?? this.totalDistance,
      totalCoinsEarned: totalCoinsEarned ?? this.totalCoinsEarned,
      totalDodged: totalDodged ?? this.totalDodged,
      selectedCharacterId: selectedCharacterId ?? this.selectedCharacterId,
      unlockedCharacters: unlockedCharacters ?? this.unlockedCharacters,
      upgradeLevels: upgradeLevels ?? this.upgradeLevels,
      missionDate: missionDate ?? this.missionDate,
      missionProgress: missionProgress ?? this.missionProgress,
      claimedMissions: claimedMissions ?? this.claimedMissions,
      unlockedAchievements: unlockedAchievements ?? this.unlockedAchievements,
      difficulty: difficulty ?? this.difficulty,
      musicVolume: musicVolume ?? this.musicVolume,
      sfxVolume: sfxVolume ?? this.sfxVolume,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
    );
  }

  String toJson() => jsonEncode({
        'coins': coins,
        'bestScore': bestScore,
        'currentStreak': currentStreak,
        'bestStreak': bestStreak,
        'totalRuns': totalRuns,
        'totalDistance': totalDistance,
        'totalCoinsEarned': totalCoinsEarned,
        'totalDodged': totalDodged,
        'selectedCharacterId': selectedCharacterId,
        'unlockedCharacters': unlockedCharacters,
        'upgradeLevels': upgradeLevels,
        'missionDate': missionDate,
        'missionProgress': missionProgress,
        'claimedMissions': claimedMissions,
        'unlockedAchievements': unlockedAchievements,
        'difficulty': difficulty.name,
        'musicVolume': musicVolume,
        'sfxVolume': sfxVolume,
        'hapticsEnabled': hapticsEnabled,
      });

  factory SaveData.fromJson(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final diffName = map['difficulty'] as String?;
    return SaveData(
      coins: (map['coins'] as num?)?.toInt() ?? 0,
      bestScore: (map['bestScore'] as num?)?.toInt() ?? 0,
      currentStreak: (map['currentStreak'] as num?)?.toInt() ?? 0,
      bestStreak: (map['bestStreak'] as num?)?.toInt() ?? 0,
      totalRuns: (map['totalRuns'] as num?)?.toInt() ?? 0,
      totalDistance: (map['totalDistance'] as num?)?.toInt() ?? 0,
      totalCoinsEarned: (map['totalCoinsEarned'] as num?)?.toInt() ?? 0,
      totalDodged: (map['totalDodged'] as num?)?.toInt() ?? 0,
      selectedCharacterId: (map['selectedCharacterId'] as String?) ?? 'kofi',
      unlockedCharacters: (map['unlockedCharacters'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const ['kofi'],
      upgradeLevels: (map['upgradeLevels'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, (v as num).toInt()),
          ) ??
          const {},
      missionDate: (map['missionDate'] as String?) ?? '',
      missionProgress: (map['missionProgress'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, (v as num).toInt()),
          ) ??
          const {},
      claimedMissions: (map['claimedMissions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      unlockedAchievements: (map['unlockedAchievements'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      difficulty: Difficulty.values.firstWhere(
        (d) => d.name == diffName,
        orElse: () => Difficulty.medium,
      ),
      musicVolume: (map['musicVolume'] as num?)?.toDouble() ?? 0.45,
      sfxVolume: (map['sfxVolume'] as num?)?.toDouble() ?? 0.85,
      hapticsEnabled: (map['hapticsEnabled'] as bool?) ?? true,
    );
  }
}
