class PlayerStats {
  const PlayerStats({
    this.xp = 0,
    this.streakDays = 0,
    this.totalShadowedCues = 0,
    this.totalReviews = 0,
    this.dailyXp = 0,
    this.dailyGoalXp = 250,
    this.lastActiveDateIso = '',
  });

  final int xp;
  final int streakDays;
  final int totalShadowedCues;
  final int totalReviews;
  final int dailyXp;
  final int dailyGoalXp;
  final String lastActiveDateIso;

  int get level {
    var lvl = 1;
    while (xp >= xpRequiredForLevel(lvl + 1)) {
      lvl++;
    }
    return lvl;
  }

  int get currentLevelFloorXp => xpRequiredForLevel(level);
  int get nextLevelTargetXp => xpRequiredForLevel(level + 1);

  double get levelProgress {
    final span = nextLevelTargetXp - currentLevelFloorXp;
    if (span <= 0) return 0;
    return ((xp - currentLevelFloorXp) / span).clamp(0.0, 1.0);
  }

  double get dailyQuestProgress {
    if (dailyGoalXp <= 0) return 1.0;
    return (dailyXp / dailyGoalXp).clamp(0.0, 1.0);
  }

  String get rank {
    final lvl = level;
    if (lvl >= 50) return 'Shadow Monarch';
    if (lvl >= 35) return 'S-Rank';
    if (lvl >= 25) return 'A-Rank';
    if (lvl >= 15) return 'B-Rank';
    if (lvl >= 8) return 'C-Rank';
    if (lvl >= 3) return 'D-Rank';
    return 'E-Rank';
  }

  String get hunterTitle {
    switch (rank) {
      case 'Shadow Monarch':
        return 'FSP Oberarzt Sovereign';
      case 'S-Rank':
        return 'C1 Clinical Specialist';
      case 'A-Rank':
        return 'FSP Ready Resident';
      case 'B-Rank':
        return 'Goethe B2 Vanguard';
      case 'C-Rank':
        return 'B2 Shadow Striker';
      case 'D-Rank':
        return 'B1 Awakened Learner';
      default:
        return 'E-Rank Initiate';
    }
  }

  static int xpRequiredForLevel(int targetLevel) {
    if (targetLevel <= 1) return 0;
    final n = targetLevel - 1;
    return 100 * n * (n + 1) ~/ 2;
  }

  PlayerStats copyWith({
    int? xp,
    int? streakDays,
    int? totalShadowedCues,
    int? totalReviews,
    int? dailyXp,
    int? dailyGoalXp,
    String? lastActiveDateIso,
  }) {
    return PlayerStats(
      xp: xp ?? this.xp,
      streakDays: streakDays ?? this.streakDays,
      totalShadowedCues: totalShadowedCues ?? this.totalShadowedCues,
      totalReviews: totalReviews ?? this.totalReviews,
      dailyXp: dailyXp ?? this.dailyXp,
      dailyGoalXp: dailyGoalXp ?? this.dailyGoalXp,
      lastActiveDateIso: lastActiveDateIso ?? this.lastActiveDateIso,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': 1,
      'xp': xp,
      'streak_days': streakDays,
      'total_shadowed_cues': totalShadowedCues,
      'total_reviews': totalReviews,
      'daily_xp': dailyXp,
      'daily_goal_xp': dailyGoalXp,
      'last_active_date_iso': lastActiveDateIso,
    };
  }

  factory PlayerStats.fromMap(Map<String, Object?> map) {
    return PlayerStats(
      xp: (map['xp'] as int?) ?? 0,
      streakDays: (map['streak_days'] as int?) ?? 0,
      totalShadowedCues: (map['total_shadowed_cues'] as int?) ?? 0,
      totalReviews: (map['total_reviews'] as int?) ?? 0,
      dailyXp: (map['daily_xp'] as int?) ?? 0,
      dailyGoalXp: (map['daily_goal_xp'] as int?) ?? 250,
      lastActiveDateIso: (map['last_active_date_iso'] as String?) ?? '',
    );
  }
}
