class DeepDiveHistoryItem {
  final int questionIndex;
  final String questionId;
  final String submittedAnswer;
  final String? canonicalAnswer;
  final bool isValid;
  final int rarityScore;
  final String raritySource;
  final String explanation;

  const DeepDiveHistoryItem({
    required this.questionIndex,
    required this.questionId,
    required this.submittedAnswer,
    this.canonicalAnswer,
    required this.isValid,
    required this.rarityScore,
    required this.raritySource,
    this.explanation = '',
  });

  factory DeepDiveHistoryItem.fromJson(Map<String, dynamic> json) {
    return DeepDiveHistoryItem(
      questionIndex: (json['question_index'] as num?)?.toInt() ?? 0,
      questionId: json['question_id']?.toString() ?? '',
      submittedAnswer: json['submitted_answer']?.toString() ?? '',
      canonicalAnswer: json['canonical_answer']?.toString(),
      isValid: json['is_valid'] == true,
      rarityScore: (json['rarity_score'] as num?)?.toInt() ?? 0,
      raritySource: json['rarity_source']?.toString() ?? 'historical',
      explanation: json['explanation']?.toString() ?? '',
    );
  }
}

class DeepDiveGameMode {
  final String id;
  final String name;
  final String description;
  final int minPlayers;
  final int maxPlayers;
  final int? defaultQuestions;
  final int defaultTimerSeconds;
  final bool isMultiplayer;

  const DeepDiveGameMode({
    required this.id,
    required this.name,
    required this.description,
    required this.minPlayers,
    required this.maxPlayers,
    this.defaultQuestions = 7,
    this.defaultTimerSeconds = 25,
    this.isMultiplayer = false,
  });

  factory DeepDiveGameMode.fromJson(Map<String, dynamic> json) {
    return DeepDiveGameMode(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      minPlayers: (json['min_players'] as num?)?.toInt() ?? 1,
      maxPlayers: (json['max_players'] as num?)?.toInt() ?? 1,
      defaultQuestions: (json['default_questions'] as num?)?.toInt(),
      defaultTimerSeconds: (json['default_timer_seconds'] as num?)?.toInt() ?? 25,
      isMultiplayer: json['is_multiplayer'] == true,
    );
  }
}
