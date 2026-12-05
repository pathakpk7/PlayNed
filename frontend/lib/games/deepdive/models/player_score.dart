class DeepDiveLeaderboardEntry {
  final int rank;
  final String playerId;
  final String playerName;
  final String mode;
  final int totalScore;
  final int correctAnswers;
  final int uniqueCanonicalCount;
  final double completionTimeSeconds;
  final String? rarestAnswer;
  final int rarestScore;
  final String? challengeDate;

  const DeepDiveLeaderboardEntry({
    required this.rank,
    required this.playerId,
    required this.playerName,
    this.mode = 'daily',
    required this.totalScore,
    required this.correctAnswers,
    this.uniqueCanonicalCount = 0,
    this.completionTimeSeconds = 0.0,
    this.rarestAnswer,
    this.rarestScore = 0,
    this.challengeDate,
  });

  factory DeepDiveLeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return DeepDiveLeaderboardEntry(
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      playerId: json['player_id']?.toString() ?? '',
      playerName: json['player_name']?.toString() ?? 'Player',
      mode: json['mode']?.toString() ?? 'daily',
      totalScore: (json['total_score'] as num?)?.toInt() ?? 0,
      correctAnswers: (json['correct_answers'] as num?)?.toInt() ?? 0,
      uniqueCanonicalCount: (json['unique_canonical_count'] as num?)?.toInt() ?? 0,
      completionTimeSeconds: (json['completion_time_seconds'] as num?)?.toDouble() ?? 0.0,
      rarestAnswer: json['rarest_answer']?.toString(),
      rarestScore: (json['rarest_score'] as num?)?.toInt() ?? 0,
      challengeDate: json['challenge_date']?.toString(),
    );
  }
}

class DeepDiveDailyOverview {
  final String challengeDate;
  final String questionSetId;
  final int totalQuestions;
  final int answerTimer;
  final bool completed;
  final bool canPlayForLeaderboard;
  final int? previousScore;
  final int? previousCorrect;
  final int currentStreak;
  final int bestStreak;
  final int personalBest;
  final List<DeepDiveLeaderboardEntry> leaderboard;

  const DeepDiveDailyOverview({
    required this.challengeDate,
    required this.questionSetId,
    this.totalQuestions = 7,
    this.answerTimer = 25,
    this.completed = false,
    this.canPlayForLeaderboard = true,
    this.previousScore,
    this.previousCorrect,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.personalBest = 0,
    this.leaderboard = const [],
  });

  factory DeepDiveDailyOverview.fromJson(Map<String, dynamic> json) {
    return DeepDiveDailyOverview(
      challengeDate: json['challenge_date']?.toString() ?? '',
      questionSetId: json['question_set_id']?.toString() ?? '',
      totalQuestions: (json['total_questions'] as num?)?.toInt() ?? 7,
      answerTimer: (json['answer_timer'] as num?)?.toInt() ?? 25,
      completed: json['completed'] == true,
      canPlayForLeaderboard: json['can_play_for_leaderboard'] != false,
      previousScore: (json['previous_score'] as num?)?.toInt(),
      previousCorrect: (json['previous_correct'] as num?)?.toInt(),
      currentStreak: (json['current_streak'] as num?)?.toInt() ?? 0,
      bestStreak: (json['best_streak'] as num?)?.toInt() ?? 0,
      personalBest: (json['personal_best'] as num?)?.toInt() ?? 0,
      leaderboard: (json['leaderboard'] as List<dynamic>? ?? [])
          .map((e) => DeepDiveLeaderboardEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class DeepDivePlayerStats {
  final String playerId;
  final String playerName;
  final int gamesPlayed;
  final double averageScore;
  final int bestScore;
  final int endlessBestScore;
  final int endlessBestStreak;
  final int dailyStreak;
  final int bestDailyStreak;
  final String? mostSuccessfulCategory;
  final String? rarestAnswerEver;
  final int rarestAnswerScore;
  final int totalCorrectAnswers;
  final List<Map<String, dynamic>> recentSessions;

  const DeepDivePlayerStats({
    required this.playerId,
    required this.playerName,
    this.gamesPlayed = 0,
    this.averageScore = 0.0,
    this.bestScore = 0,
    this.endlessBestScore = 0,
    this.endlessBestStreak = 0,
    this.dailyStreak = 0,
    this.bestDailyStreak = 0,
    this.mostSuccessfulCategory,
    this.rarestAnswerEver,
    this.rarestAnswerScore = 0,
    this.totalCorrectAnswers = 0,
    this.recentSessions = const [],
  });

  factory DeepDivePlayerStats.fromJson(Map<String, dynamic> json) {
    return DeepDivePlayerStats(
      playerId: json['player_id']?.toString() ?? '',
      playerName: json['player_name']?.toString() ?? 'Player',
      gamesPlayed: (json['games_played'] as num?)?.toInt() ?? 0,
      averageScore: (json['average_score'] as num?)?.toDouble() ?? 0.0,
      bestScore: (json['best_score'] as num?)?.toInt() ?? 0,
      endlessBestScore: (json['endless_best_score'] as num?)?.toInt() ?? 0,
      endlessBestStreak: (json['endless_best_streak'] as num?)?.toInt() ?? 0,
      dailyStreak: (json['daily_streak'] as num?)?.toInt() ?? 0,
      bestDailyStreak: (json['best_daily_streak'] as num?)?.toInt() ?? 0,
      mostSuccessfulCategory: json['most_successful_category']?.toString(),
      rarestAnswerEver: json['rarest_answer_ever']?.toString(),
      rarestAnswerScore: (json['rarest_answer_score'] as num?)?.toInt() ?? 0,
      totalCorrectAnswers: (json['total_correct_answers'] as num?)?.toInt() ?? 0,
      recentSessions: (json['recent_sessions'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }
}
