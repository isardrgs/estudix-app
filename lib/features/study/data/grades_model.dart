/// Nota por tópico (quiz) retornada por `GET /subjects/{id}/grades` (RNG10).
class TopicGradeModel {
  const TopicGradeModel({
    required this.quizId,
    required this.topic,
    this.score,
    this.bestScore,
    this.attemptsCount = 0,
    this.lastAttemptAt,
  });

  final String quizId;
  final String topic;
  final double? score;
  final double? bestScore;
  final int attemptsCount;
  final String? lastAttemptAt;

  factory TopicGradeModel.fromJson(Map<String, dynamic> json) {
    return TopicGradeModel(
      quizId: json['quiz_id']?.toString() ?? '',
      topic: json['topic']?.toString() ?? '',
      score: (json['score'] as num?)?.toDouble(),
      bestScore: (json['best_score'] as num?)?.toDouble(),
      attemptsCount: (json['attempts_count'] as num?)?.toInt() ?? 0,
      lastAttemptAt: json['last_attempt_at']?.toString(),
    );
  }
}

/// Desempenho consolidado de uma matéria (média calculada no backend — RNG10).
class SubjectGradesModel {
  const SubjectGradesModel({
    required this.subjectId,
    required this.subjectName,
    required this.average,
    required this.totalAttempts,
    required this.topics,
  });

  final String subjectId;
  final String subjectName;
  final double average;
  final int totalAttempts;
  final List<TopicGradeModel> topics;

  factory SubjectGradesModel.fromJson(Map<String, dynamic> json) {
    final rawTopics = json['topics'] as List<dynamic>? ?? const [];
    return SubjectGradesModel(
      subjectId: json['subject_id']?.toString() ?? '',
      subjectName: json['subject_name']?.toString() ?? '',
      average: (json['average'] as num?)?.toDouble() ?? 0.0,
      totalAttempts: (json['total_attempts'] as num?)?.toInt() ?? 0,
      topics: rawTopics
          .whereType<Map<String, dynamic>>()
          .map(TopicGradeModel.fromJson)
          .toList(),
    );
  }
}
