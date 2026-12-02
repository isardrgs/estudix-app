/// Modelos de Quiz, Questões, Correção e Explicação do Mentor IA.
enum QuestionType {
  multipleChoice,
  trueFalse,
  openEnded;

  static QuestionType fromApi(String raw) {
    switch (raw) {
      case 'multiple_choice':
        return QuestionType.multipleChoice;
      case 'true_false':
        return QuestionType.trueFalse;
      case 'open_ended':
        return QuestionType.openEnded;
      default:
        return QuestionType.openEnded;
    }
  }

  String get label {
    switch (this) {
      case QuestionType.multipleChoice:
        return 'Múltipla escolha';
      case QuestionType.trueFalse:
        return 'Verdadeiro ou Falso';
      case QuestionType.openEnded:
        return 'Discursiva';
    }
  }
}

class QuizSummaryModel {
  const QuizSummaryModel({
    required this.id,
    required this.title,
    this.subjectId,
    this.lessonId,
    this.materialId,
    this.createdAt = '',
    this.questionsCount = 0,
    this.attemptsCount = 0,
    this.latestScore,
    this.bestScore,
  });

  final String id;
  final String title;
  final String? subjectId;
  final String? lessonId;
  final String? materialId;
  final String createdAt;
  final int questionsCount;
  final int attemptsCount;
  final double? latestScore;
  final double? bestScore;

  /// Percentual (0..100) exibido na tela de Exercícios (Tela 9).
  int get progressPercent {
    final score = bestScore ?? latestScore;
    if (score == null) return 0;
    return (score * 10).round().clamp(0, 100);
  }

  factory QuizSummaryModel.fromJson(Map<String, dynamic> json) {
    return QuizSummaryModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Quiz',
      subjectId: json['subject_id']?.toString(),
      lessonId: json['lesson_id']?.toString(),
      materialId: json['material_id']?.toString(),
      createdAt: json['created_at']?.toString() ?? '',
      questionsCount: (json['questions_count'] as num?)?.toInt() ?? 0,
      attemptsCount: (json['attempts_count'] as num?)?.toInt() ?? 0,
      latestScore: (json['latest_score'] as num?)?.toDouble(),
      bestScore: (json['best_score'] as num?)?.toDouble(),
    );
  }
}

class QuizQuestionModel {
  const QuizQuestionModel({
    required this.id,
    required this.type,
    required this.statement,
    this.options,
    this.position = 0,
  });

  final String id;
  final QuestionType type;
  final String statement;
  final List<String>? options;
  final int position;

  factory QuizQuestionModel.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'];
    List<String>? parsedOptions;
    if (rawOptions is List) {
      parsedOptions = rawOptions.map((e) => e.toString()).toList();
    }
    return QuizQuestionModel(
      id: json['id']?.toString() ?? '',
      type: QuestionType.fromApi(json['type']?.toString() ?? ''),
      statement: json['statement']?.toString() ?? '',
      options: parsedOptions,
      position: (json['position'] as num?)?.toInt() ?? 0,
    );
  }
}

class QuizDetailModel {
  const QuizDetailModel({
    required this.id,
    required this.title,
    required this.questions,
    this.subjectId,
    this.lessonId,
    this.materialId,
    this.createdAt = '',
  });

  final String id;
  final String title;
  final List<QuizQuestionModel> questions;
  final String? subjectId;
  final String? lessonId;
  final String? materialId;
  final String createdAt;

  factory QuizDetailModel.fromJson(Map<String, dynamic> json) {
    final rawQuestions = json['questions'] as List<dynamic>? ?? const [];
    return QuizDetailModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Quiz',
      subjectId: json['subject_id']?.toString(),
      lessonId: json['lesson_id']?.toString(),
      materialId: json['material_id']?.toString(),
      createdAt: json['created_at']?.toString() ?? '',
      questions: rawQuestions
          .whereType<Map<String, dynamic>>()
          .map(QuizQuestionModel.fromJson)
          .toList(),
    );
  }
}

class AnswerResultModel {
  const AnswerResultModel({
    required this.questionId,
    required this.answer,
    required this.correctAnswer,
    required this.isCorrect,
    required this.points,
    required this.feedback,
    required this.explanation,
  });

  final String questionId;
  final String answer;
  final String correctAnswer;
  final bool isCorrect;
  final double points;
  final String feedback;
  final String explanation;

  factory AnswerResultModel.fromJson(Map<String, dynamic> json) {
    return AnswerResultModel(
      questionId: json['question_id']?.toString() ?? '',
      answer: json['answer']?.toString() ?? '',
      correctAnswer: json['correct_answer']?.toString() ?? '',
      isCorrect: json['is_correct'] == true,
      points: (json['points'] as num?)?.toDouble() ?? 0.0,
      feedback: json['feedback']?.toString() ?? '',
      explanation: json['explanation']?.toString() ?? '',
    );
  }
}

class UnlockedAchievementModel {
  const UnlockedAchievementModel({
    required this.code,
    required this.name,
    this.description = '',
    this.icon = 'medal',
    this.xpReward = 0,
  });

  final String code;
  final String name;
  final String description;
  final String icon;
  final int xpReward;

  factory UnlockedAchievementModel.fromJson(Map<String, dynamic> json) {
    return UnlockedAchievementModel(
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Medalha',
      description: json['description']?.toString() ?? '',
      icon: json['icon']?.toString() ?? 'medal',
      xpReward: (json['xp_reward'] as num?)?.toInt() ?? 0,
    );
  }
}

class QuizSubmitResultModel {
  const QuizSubmitResultModel({
    required this.attemptId,
    required this.quizId,
    required this.score,
    required this.xpEarned,
    required this.feedback,
    required this.results,
    this.totalXp,
    this.unlockedAchievements = const [],
  });

  final String attemptId;
  final String quizId;
  final double score;
  final int xpEarned;
  final int? totalXp;
  final String feedback;
  final List<AnswerResultModel> results;
  final List<UnlockedAchievementModel> unlockedAchievements;

  int get correctCount => results.where((r) => r.isCorrect).length;

  factory QuizSubmitResultModel.fromJson(Map<String, dynamic> json) {
    final rawResults = json['results'] as List<dynamic>? ?? const [];
    final rawUnlocked =
        json['unlocked_achievements'] as List<dynamic>? ?? const [];
    return QuizSubmitResultModel(
      attemptId: json['attempt_id']?.toString() ?? '',
      quizId: json['quiz_id']?.toString() ?? '',
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
      xpEarned: (json['xp_earned'] as num?)?.toInt() ?? 0,
      totalXp: (json['total_xp'] as num?)?.toInt(),
      feedback: json['feedback']?.toString() ?? '',
      results: rawResults
          .whereType<Map<String, dynamic>>()
          .map(AnswerResultModel.fromJson)
          .toList(),
      unlockedAchievements: rawUnlocked
          .whereType<Map<String, dynamic>>()
          .map(UnlockedAchievementModel.fromJson)
          .toList(),
    );
  }
}

class MentorMistakeExplanationModel {
  const MentorMistakeExplanationModel({
    required this.questionId,
    required this.summary,
    required this.steps,
    required this.tip,
    required this.explanation,
  });

  final String questionId;
  final String summary;
  final List<String> steps;
  final String tip;
  final String explanation;

  factory MentorMistakeExplanationModel.fromJson(Map<String, dynamic> json) {
    final rawSteps = json['steps'] as List<dynamic>? ?? const [];
    return MentorMistakeExplanationModel(
      questionId: json['question_id']?.toString() ?? '',
      summary: json['summary']?.toString() ?? '',
      steps: rawSteps.map((e) => e.toString()).toList(),
      tip: json['tip']?.toString() ?? '',
      explanation: json['explanation']?.toString() ?? '',
    );
  }
}
