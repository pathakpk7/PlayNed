class DeepDiveQuestion {
  final String id;
  final String questionText;
  final String category;
  final String difficulty;
  final int answerTimer;
  final int questionNumber;
  final int? totalQuestions;
  final double? deadlineAt;
  final double remainingSeconds;

  const DeepDiveQuestion({
    required this.id,
    required this.questionText,
    required this.category,
    required this.difficulty,
    this.answerTimer = 25,
    this.questionNumber = 1,
    this.totalQuestions = 7,
    this.deadlineAt,
    this.remainingSeconds = 25.0,
  });

  factory DeepDiveQuestion.fromJson(Map<String, dynamic> json) {
    return DeepDiveQuestion(
      id: json['id']?.toString() ?? '',
      questionText: json['question_text']?.toString() ?? '',
      category: json['category']?.toString() ?? 'General Knowledge',
      difficulty: json['difficulty']?.toString() ?? 'medium',
      answerTimer: (json['answer_timer'] as num?)?.toInt() ?? 25,
      questionNumber: (json['question_number'] as num?)?.toInt() ?? 1,
      totalQuestions: (json['total_questions'] as num?)?.toInt(),
      deadlineAt: (json['deadline_at'] as num?)?.toDouble(),
      remainingSeconds: (json['remaining_seconds'] as num?)?.toDouble() ??
          ((json['answer_timer'] as num?)?.toDouble() ?? 25.0),
    );
  }
}

class DeepDiveCategoryInfo {
  final String name;
  final int questionCount;

  const DeepDiveCategoryInfo({
    required this.name,
    required this.questionCount,
  });

  factory DeepDiveCategoryInfo.fromJson(Map<String, dynamic> json) {
    return DeepDiveCategoryInfo(
      name: json['name']?.toString() ?? '',
      questionCount: (json['question_count'] as num?)?.toInt() ?? 0,
    );
  }
}
