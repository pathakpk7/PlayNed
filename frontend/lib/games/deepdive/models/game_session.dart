import 'answer.dart';
import 'question.dart';

class DeepDiveSoloSession {
  final String sessionId;
  final String mode;
  final String status;
  final bool isReplay;
  final String? challengeDate;
  final String? category;
  final String? difficulty;
  final int answerTimer;
  final int currentIndex;
  final int? totalQuestions;
  final int totalScore;
  final int correctAnswers;
  final int incorrectAnswers;
  final String? rarestAnswer;
  final int rarestScore;
  final double averageRarity;
  final double completionTimeSeconds;
  final DeepDiveQuestion? currentQuestion;
  final List<DeepDiveHistoryItem> history;

  const DeepDiveSoloSession({
    required this.sessionId,
    required this.mode,
    required this.status,
    this.isReplay = false,
    this.challengeDate,
    this.category,
    this.difficulty,
    this.answerTimer = 25,
    this.currentIndex = 0,
    this.totalQuestions = 7,
    this.totalScore = 0,
    this.correctAnswers = 0,
    this.incorrectAnswers = 0,
    this.rarestAnswer,
    this.rarestScore = 0,
    this.averageRarity = 0.0,
    this.completionTimeSeconds = 0.0,
    this.currentQuestion,
    this.history = const [],
  });

  factory DeepDiveSoloSession.fromJson(Map<String, dynamic> json) {
    return DeepDiveSoloSession(
      sessionId: json['session_id']?.toString() ?? '',
      mode: json['mode']?.toString() ?? 'quick',
      status: json['status']?.toString() ?? 'in_progress',
      isReplay: json['is_replay'] == true,
      challengeDate: json['challenge_date']?.toString(),
      category: json['category']?.toString(),
      difficulty: json['difficulty']?.toString(),
      answerTimer: (json['answer_timer'] as num?)?.toInt() ?? 25,
      currentIndex: (json['current_index'] as num?)?.toInt() ?? 0,
      totalQuestions: (json['total_questions'] as num?)?.toInt(),
      totalScore: (json['total_score'] as num?)?.toInt() ?? 0,
      correctAnswers: (json['correct_answers'] as num?)?.toInt() ?? 0,
      incorrectAnswers: (json['incorrect_answers'] as num?)?.toInt() ?? 0,
      rarestAnswer: json['rarest_answer']?.toString(),
      rarestScore: (json['rarest_score'] as num?)?.toInt() ?? 0,
      averageRarity: (json['average_rarity'] as num?)?.toDouble() ?? 0.0,
      completionTimeSeconds: (json['completion_time_seconds'] as num?)?.toDouble() ?? 0.0,
      currentQuestion: json['current_question'] != null
          ? DeepDiveQuestion.fromJson(json['current_question'] as Map<String, dynamic>)
          : null,
      history: (json['history'] as List<dynamic>? ?? [])
          .map((e) => DeepDiveHistoryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
