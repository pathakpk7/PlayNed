import 'player_score.dart';
import 'question.dart';
import 'rarity_result.dart';

class DeepDiveRoomSettings {
  final String mode; // friend_challenge | party
  final int numQuestions;
  final int answerTimer;
  final String difficulty; // all | easy | medium | hard
  final List<String> categories;

  const DeepDiveRoomSettings({
    this.mode = 'friend_challenge',
    this.numQuestions = 7,
    this.answerTimer = 25,
    this.difficulty = 'all',
    this.categories = const [],
  });

  factory DeepDiveRoomSettings.fromMap(Map<String, dynamic> map) {
    final rawCats = map['categories'];
    List<String> cats = [];
    if (rawCats is List) {
      cats = rawCats.map((e) => e.toString()).toList();
    } else if (rawCats is String && rawCats.isNotEmpty) {
      cats = rawCats.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }
    return DeepDiveRoomSettings(
      mode: map['mode']?.toString() ?? 'friend_challenge',
      numQuestions: (map['num_questions'] as num?)?.toInt() ?? 7,
      answerTimer: (map['answer_timer'] as num?)?.toInt() ?? 25,
      difficulty: map['difficulty']?.toString() ?? 'all',
      categories: cats,
    );
  }

  Map<String, dynamic> toMap() => {
        'mode': mode,
        'num_questions': numQuestions,
        'answer_timer': answerTimer,
        'difficulty': difficulty,
        if (categories.isNotEmpty) 'categories': categories,
      };
}

class DeepDiveMultiplayerState {
  final String sessionId;
  final String mode;
  final List<String> playerIds;
  final Map<String, String> playerNames;
  final String hostPlayerId;
  final String phase; // QUESTION_ACTIVE | ANSWER_REVEAL | MATCH_RESULTS
  final String status; // in_progress | finished
  final int currentIndex;
  final int totalQuestions;
  final int answerTimer;
  final double remainingSeconds;
  final DeepDiveQuestion? currentQuestion;
  final List<String> submittedPlayerIds;
  final bool mySubmitted;
  final String? mySubmittedAnswer;
  final AnswerRevealData? currentReveal;
  final Map<String, int> scores;
  final Map<String, int> correctCounts;
  final Map<String, int> incorrectCounts;
  final List<DeepDiveLeaderboardEntry> leaderboard;
  final String? winnerId;

  const DeepDiveMultiplayerState({
    required this.sessionId,
    required this.mode,
    required this.playerIds,
    required this.playerNames,
    required this.hostPlayerId,
    required this.phase,
    required this.status,
    required this.currentIndex,
    required this.totalQuestions,
    required this.answerTimer,
    required this.remainingSeconds,
    this.currentQuestion,
    this.submittedPlayerIds = const [],
    this.mySubmitted = false,
    this.mySubmittedAnswer,
    this.currentReveal,
    this.scores = const {},
    this.correctCounts = const {},
    this.incorrectCounts = const {},
    this.leaderboard = const [],
    this.winnerId,
  });

  factory DeepDiveMultiplayerState.fromJson(
    Map<String, dynamic> json, {
    required String localPlayerId,
  }) {
    final scores = <String, int>{};
    (json['scores'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
      scores[k] = (v as num?)?.toInt() ?? 0;
    });

    final correctCounts = <String, int>{};
    (json['correct_counts'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
      correctCounts[k] = (v as num?)?.toInt() ?? 0;
    });

    final incorrectCounts = <String, int>{};
    (json['incorrect_counts'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
      incorrectCounts[k] = (v as num?)?.toInt() ?? 0;
    });

    final pNames = <String, String>{};
    (json['player_names'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
      pNames[k] = v.toString();
    });

    final rawReveal = json['current_reveal'] as Map<String, dynamic>?;
    final reveal = rawReveal != null
        ? AnswerRevealData.fromMultiplayerJson(
            rawReveal,
            localPlayerId: localPlayerId,
            totalScore: scores[localPlayerId] ?? 0,
            correctAnswers: correctCounts[localPlayerId] ?? 0,
            incorrectAnswers: incorrectCounts[localPlayerId] ?? 0,
          )
        : null;

    return DeepDiveMultiplayerState(
      sessionId: json['session_id']?.toString() ?? '',
      mode: json['mode']?.toString() ?? 'friend_challenge',
      playerIds: (json['player_ids'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      playerNames: pNames,
      hostPlayerId: json['host_player_id']?.toString() ?? '',
      phase: json['phase']?.toString() ?? 'QUESTION_ACTIVE',
      status: json['status']?.toString() ?? 'in_progress',
      currentIndex: (json['current_index'] as num?)?.toInt() ?? 0,
      totalQuestions: (json['total_questions'] as num?)?.toInt() ?? 7,
      answerTimer: (json['answer_timer'] as num?)?.toInt() ?? 25,
      remainingSeconds: (json['remaining_seconds'] as num?)?.toDouble() ?? 25.0,
      currentQuestion: json['current_question'] != null
          ? DeepDiveQuestion.fromJson(json['current_question'] as Map<String, dynamic>)
          : null,
      submittedPlayerIds: (json['submitted_player_ids'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      mySubmitted: json['my_submitted'] == true,
      mySubmittedAnswer: json['my_submitted_answer']?.toString(),
      currentReveal: reveal,
      scores: scores,
      correctCounts: correctCounts,
      incorrectCounts: incorrectCounts,
      leaderboard: (json['leaderboard'] as List<dynamic>? ?? [])
          .map((e) => DeepDiveLeaderboardEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      winnerId: json['winner_id']?.toString(),
    );
  }
}
