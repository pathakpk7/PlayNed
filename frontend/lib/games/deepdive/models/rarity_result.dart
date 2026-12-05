class RarityDistributionItem {
  final String canonicalAnswer;
  final int count;
  final double percentage;
  final int rarityScore;
  final bool isPlayerChoice;
  final List<String> players;

  const RarityDistributionItem({
    required this.canonicalAnswer,
    required this.count,
    required this.percentage,
    required this.rarityScore,
    this.isPlayerChoice = false,
    this.players = const [],
  });

  factory RarityDistributionItem.fromJson(Map<String, dynamic> json) {
    return RarityDistributionItem(
      canonicalAnswer: json['canonical_answer']?.toString() ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
      rarityScore: (json['rarity_score'] as num?)?.toInt() ?? 0,
      isPlayerChoice: json['is_player_choice'] == true,
      players: (json['players'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class MultiplayerPlayerResult {
  final String playerId;
  final String playerName;
  final String submittedAnswer;
  final String? canonicalAnswer;
  final bool isValid;
  final String matchMethod;
  final int rarityScore;

  const MultiplayerPlayerResult({
    required this.playerId,
    required this.playerName,
    required this.submittedAnswer,
    this.canonicalAnswer,
    required this.isValid,
    required this.matchMethod,
    required this.rarityScore,
  });

  factory MultiplayerPlayerResult.fromJson(Map<String, dynamic> json) {
    return MultiplayerPlayerResult(
      playerId: json['player_id']?.toString() ?? '',
      playerName: json['player_name']?.toString() ?? 'Player',
      submittedAnswer: json['submitted_answer']?.toString() ?? '',
      canonicalAnswer: json['canonical_answer']?.toString(),
      isValid: json['is_valid'] == true,
      matchMethod: json['match_method']?.toString() ?? 'invalid',
      rarityScore: (json['rarity_score'] as num?)?.toInt() ?? 0,
    );
  }
}

class AnswerRevealData {
  final String questionId;
  final String questionText;
  final String submittedAnswer;
  final String? canonicalAnswer;
  final bool isValid;
  final String matchMethod;
  final double confidence;
  final int rarityScore;
  final String raritySource;
  final bool hasSufficientHistoricalData;
  final int totalValidSubmissions;
  final String explanation;
  final List<RarityDistributionItem> distribution;
  final int totalScore;
  final int correctAnswers;
  final int incorrectAnswers;
  final String sessionStatus;
  final bool endlessEliminated;
  final List<MultiplayerPlayerResult> playerResults;

  const AnswerRevealData({
    required this.questionId,
    required this.questionText,
    required this.submittedAnswer,
    this.canonicalAnswer,
    required this.isValid,
    required this.matchMethod,
    this.confidence = 1.0,
    required this.rarityScore,
    required this.raritySource,
    this.hasSufficientHistoricalData = true,
    this.totalValidSubmissions = 0,
    required this.explanation,
    this.distribution = const [],
    this.totalScore = 0,
    this.correctAnswers = 0,
    this.incorrectAnswers = 0,
    this.sessionStatus = 'in_progress',
    this.endlessEliminated = false,
    this.playerResults = const [],
  });

  factory AnswerRevealData.fromSoloJson(Map<String, dynamic> json) {
    return AnswerRevealData(
      questionId: json['question_id']?.toString() ?? '',
      questionText: json['question_text']?.toString() ?? '',
      submittedAnswer: json['submitted_answer']?.toString() ?? '',
      canonicalAnswer: json['canonical_answer']?.toString(),
      isValid: json['is_valid'] == true,
      matchMethod: json['match_method']?.toString() ?? 'invalid',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      rarityScore: (json['rarity_score'] as num?)?.toInt() ?? 0,
      raritySource: json['rarity_source']?.toString() ?? 'historical',
      hasSufficientHistoricalData: json['has_sufficient_historical_data'] != false,
      totalValidSubmissions: (json['total_valid_submissions'] as num?)?.toInt() ?? 0,
      explanation: json['explanation']?.toString() ?? '',
      distribution: (json['distribution'] as List<dynamic>? ?? [])
          .map((e) => RarityDistributionItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalScore: (json['total_score'] as num?)?.toInt() ?? 0,
      correctAnswers: (json['correct_answers'] as num?)?.toInt() ?? 0,
      incorrectAnswers: (json['incorrect_answers'] as num?)?.toInt() ?? 0,
      sessionStatus: json['session_status']?.toString() ?? 'in_progress',
      endlessEliminated: json['endless_eliminated'] == true,
    );
  }

  factory AnswerRevealData.fromMultiplayerJson(
    Map<String, dynamic> json, {
    required String localPlayerId,
    int totalScore = 0,
    int correctAnswers = 0,
    int incorrectAnswers = 0,
  }) {
    final pResults = (json['player_results'] as List<dynamic>? ?? [])
        .map((e) => MultiplayerPlayerResult.fromJson(e as Map<String, dynamic>))
        .toList();
    final mine = pResults.cast<MultiplayerPlayerResult?>().firstWhere(
          (r) => r?.playerId == localPlayerId,
          orElse: () => pResults.isNotEmpty ? pResults.first : null,
        );

    final rawDist = (json['distribution'] as List<dynamic>? ?? [])
        .map((e) => RarityDistributionItem.fromJson(e as Map<String, dynamic>))
        .toList();

    final dist = rawDist.map((d) {
      final isMine = mine != null && mine.isValid && mine.canonicalAnswer == d.canonicalAnswer;
      return RarityDistributionItem(
        canonicalAnswer: d.canonicalAnswer,
        count: d.count,
        percentage: d.percentage,
        rarityScore: d.rarityScore,
        isPlayerChoice: isMine,
        players: d.players,
      );
    }).toList();

    return AnswerRevealData(
      questionId: json['question_id']?.toString() ?? '',
      questionText: json['question_text']?.toString() ?? '',
      submittedAnswer: mine?.submittedAnswer ?? '',
      canonicalAnswer: mine?.canonicalAnswer,
      isValid: mine?.isValid ?? false,
      matchMethod: mine?.matchMethod ?? 'invalid',
      confidence: mine?.isValid == true ? 1.0 : 0.0,
      rarityScore: mine?.rarityScore ?? 0,
      raritySource: 'live_group',
      hasSufficientHistoricalData: true,
      totalValidSubmissions: (json['total_valid_submissions'] as num?)?.toInt() ?? 0,
      explanation: json['explanation']?.toString() ?? '',
      distribution: dist,
      totalScore: totalScore,
      correctAnswers: correctAnswers,
      incorrectAnswers: incorrectAnswers,
      playerResults: pResults,
    );
  }
}
