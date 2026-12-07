class PerceptionRoundResult {
  final String gameId;
  final int rawScore;
  final double accuracy;
  final int responseTimeMs;
  final String difficulty;
  final int maxScore;
  final bool isValid;
  final int xpEarned;
  final String explanation;
  final Map<String, dynamic> details;

  const PerceptionRoundResult({
    required this.gameId,
    required this.rawScore,
    required this.accuracy,
    required this.responseTimeMs,
    required this.difficulty,
    required this.maxScore,
    required this.isValid,
    required this.xpEarned,
    required this.explanation,
    required this.details,
  });

  factory PerceptionRoundResult.fromJson(Map<String, dynamic> json) {
    return PerceptionRoundResult(
      gameId: json['gameId'] ?? '',
      rawScore: (json['rawScore'] ?? 0) as int,
      accuracy: (json['accuracy'] ?? 0).toDouble(),
      responseTimeMs: (json['responseTime'] ?? 0) as int,
      difficulty: json['difficulty'] ?? 'medium',
      maxScore: (json['maxScore'] ?? 1000) as int,
      isValid: json['isValid'] ?? true,
      xpEarned: (json['xpEarned'] ?? 0) as int,
      explanation: json['explanation'] ?? '',
      details: Map<String, dynamic>.from(json['details'] ?? {}),
    );
  }
}

class PerceptionSession {
  final String sessionId;
  final String mode;
  final String gameId;
  final String difficulty;
  final String status;
  final bool isReplay;
  final String? challengeDate;
  final String? weekendKey;
  final String? ghostCode;
  final String? tournamentId;
  final int currentIndex;
  final int? totalRounds;
  final int hp;
  final int maxHp;
  final int survivalLevel;
  final int totalScore;
  final int totalXp;
  final int completedRounds;
  final double averageAccuracy;
  final int totalResponseTimeMs;
  final Map<String, dynamic>? currentRound;
  final List<Map<String, dynamic>> history;

  const PerceptionSession({
    required this.sessionId,
    required this.mode,
    required this.gameId,
    required this.difficulty,
    required this.status,
    required this.isReplay,
    this.challengeDate,
    this.weekendKey,
    this.ghostCode,
    this.tournamentId,
    required this.currentIndex,
    this.totalRounds,
    required this.hp,
    required this.maxHp,
    required this.survivalLevel,
    required this.totalScore,
    required this.totalXp,
    required this.completedRounds,
    required this.averageAccuracy,
    required this.totalResponseTimeMs,
    this.currentRound,
    required this.history,
  });

  factory PerceptionSession.fromJson(Map<String, dynamic> json) {
    return PerceptionSession(
      sessionId: json['sessionId'] ?? '',
      mode: json['mode'] ?? 'quick_play',
      gameId: json['gameId'] ?? 'mixed',
      difficulty: json['difficulty'] ?? 'medium',
      status: json['status'] ?? 'in_progress',
      isReplay: json['isReplay'] ?? false,
      challengeDate: json['challengeDate'],
      weekendKey: json['weekendKey'],
      ghostCode: json['ghostCode'],
      tournamentId: json['tournamentId'],
      currentIndex: (json['currentIndex'] ?? 0) as int,
      totalRounds: json['totalRounds'] as int?,
      hp: (json['hp'] ?? 100) as int,
      maxHp: (json['maxHp'] ?? 100) as int,
      survivalLevel: (json['survivalLevel'] ?? 1) as int,
      totalScore: (json['totalScore'] ?? 0) as int,
      totalXp: (json['totalXp'] ?? 0) as int,
      completedRounds: (json['completedRounds'] ?? 0) as int,
      averageAccuracy: (json['averageAccuracy'] ?? 0).toDouble(),
      totalResponseTimeMs: (json['totalResponseTimeMs'] ?? 0) as int,
      currentRound: json['currentRound'] != null
          ? Map<String, dynamic>.from(json['currentRound'])
          : null,
      history: (json['history'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }
}

class PerceptionSkillAttribute {
  final String gameId;
  final String label;
  final double score;
  final int attempts;
  final int bestScore;
  final double bestAccuracy;

  const PerceptionSkillAttribute({
    required this.gameId,
    required this.label,
    required this.score,
    required this.attempts,
    required this.bestScore,
    required this.bestAccuracy,
  });

  factory PerceptionSkillAttribute.fromJson(Map<String, dynamic> json) {
    return PerceptionSkillAttribute(
      gameId: json['gameId'] ?? '',
      label: json['label'] ?? '',
      score: (json['score'] ?? 0).toDouble(),
      attempts: (json['attempts'] ?? 0) as int,
      bestScore: (json['bestScore'] ?? 0) as int,
      bestAccuracy: (json['bestAccuracy'] ?? 0).toDouble(),
    );
  }
}

class PerceptionAchievement {
  final String id;
  final String name;
  final String description;
  final String category;
  final int xpReward;
  final String icon;
  final bool unlocked;
  final String? unlockedAt;

  const PerceptionAchievement({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.xpReward,
    required this.icon,
    required this.unlocked,
    this.unlockedAt,
  });

  factory PerceptionAchievement.fromJson(Map<String, dynamic> json) {
    return PerceptionAchievement(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      category: json['category'] ?? 'milestone',
      xpReward: (json['xpReward'] ?? 50) as int,
      icon: json['icon'] ?? 'spark',
      unlocked: json['unlocked'] ?? false,
      unlockedAt: json['unlockedAt'],
    );
  }
}

class PerceptionPlayerProfile {
  final String playerId;
  final String playerName;
  final int totalGamesPlayed;
  final int totalChallengesCompleted;
  final double overallAccuracy;
  final int bestScore;
  final int bestDailyScore;
  final int dailyStreak;
  final int bestDailyStreak;
  final int survivalBestLevel;
  final int survivalBestScore;
  final int multiplayerWins;
  final int totalXp;
  final int level;
  final int levelXp;
  final int nextLevelXp;
  final List<PerceptionSkillAttribute> skillProfile;
  final String? strongestSkill;
  final String? weakestSkill;
  final String disclaimer;
  final List<PerceptionAchievement> achievements;
  final List<Map<String, dynamic>> recentTrend;

  const PerceptionPlayerProfile({
    required this.playerId,
    required this.playerName,
    required this.totalGamesPlayed,
    required this.totalChallengesCompleted,
    required this.overallAccuracy,
    required this.bestScore,
    required this.bestDailyScore,
    required this.dailyStreak,
    required this.bestDailyStreak,
    required this.survivalBestLevel,
    required this.survivalBestScore,
    required this.multiplayerWins,
    required this.totalXp,
    required this.level,
    required this.levelXp,
    required this.nextLevelXp,
    required this.skillProfile,
    this.strongestSkill,
    this.weakestSkill,
    required this.disclaimer,
    required this.achievements,
    required this.recentTrend,
  });

  factory PerceptionPlayerProfile.fromJson(Map<String, dynamic> json) {
    final lvlInfo = Map<String, dynamic>.from(json['levelInfo'] ?? {});
    return PerceptionPlayerProfile(
      playerId: json['playerId'] ?? '',
      playerName: json['playerName'] ?? 'Player',
      totalGamesPlayed: (json['totalGamesPlayed'] ?? 0) as int,
      totalChallengesCompleted: (json['totalChallengesCompleted'] ?? 0) as int,
      overallAccuracy: (json['overallAccuracy'] ?? 0).toDouble(),
      bestScore: (json['bestScore'] ?? 0) as int,
      bestDailyScore: (json['bestDailyScore'] ?? 0) as int,
      dailyStreak: (json['dailyStreak'] ?? 0) as int,
      bestDailyStreak: (json['bestDailyStreak'] ?? 0) as int,
      survivalBestLevel: (json['survivalBestLevel'] ?? 0) as int,
      survivalBestScore: (json['survivalBestScore'] ?? 0) as int,
      multiplayerWins: (json['multiplayerWins'] ?? 0) as int,
      totalXp: (json['totalXp'] ?? 0) as int,
      level: (lvlInfo['level'] ?? 1) as int,
      levelXp: (lvlInfo['level_xp'] ?? 0) as int,
      nextLevelXp: (lvlInfo['next_level_xp'] ?? 100) as int,
      skillProfile: (json['skillProfile'] as List<dynamic>? ?? [])
          .map((e) => PerceptionSkillAttribute.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      strongestSkill: json['strongestSkill'],
      weakestSkill: json['weakestSkill'],
      disclaimer: json['disclaimer'] ??
          'Skill scores reflect in-game performance only and are not a clinical intelligence measurement.',
      achievements: (json['achievements'] as List<dynamic>? ?? [])
          .map((e) => PerceptionAchievement.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      recentTrend: (json['recentTrend'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }
}

class PerceptionLeaderboardEntry {
  final int rank;
  final String playerId;
  final String playerName;
  final String mode;
  final String gameId;
  final int score;
  final double accuracy;
  final int levelReached;
  final int completionTimeMs;

  const PerceptionLeaderboardEntry({
    required this.rank,
    required this.playerId,
    required this.playerName,
    required this.mode,
    required this.gameId,
    required this.score,
    required this.accuracy,
    required this.levelReached,
    required this.completionTimeMs,
  });

  factory PerceptionLeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return PerceptionLeaderboardEntry(
      rank: (json['rank'] ?? 1) as int,
      playerId: json['playerId'] ?? '',
      playerName: json['playerName'] ?? 'Player',
      mode: json['mode'] ?? 'global',
      gameId: json['gameId'] ?? 'mixed',
      score: (json['score'] ?? 0) as int,
      accuracy: (json['accuracy'] ?? 0).toDouble(),
      levelReached: (json['levelReached'] ?? 1) as int,
      completionTimeMs: (json['completionTimeMs'] ?? 0) as int,
    );
  }
}
