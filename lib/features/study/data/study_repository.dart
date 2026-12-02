import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'flashcard_model.dart';
import 'grades_model.dart';
import 'lesson_model.dart';
import 'mentor_model.dart';
import 'quiz_model.dart';

/// Repositório de Aulas, Quizzes, Flashcards, Mentor IA e Notas via FastAPI.
class StudyRepository {
  StudyRepository(this._api);

  final ApiClient _api;

  // ----------------------------- Aulas -----------------------------
  Future<List<LessonModel>> fetchLessons(String subjectId) async {
    final res = await _api.get<List<dynamic>>('/subjects/$subjectId/lessons');
    final data = res.data ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(LessonModel.fromJson)
        .toList();
  }

  Future<LessonModel> fetchLesson(String lessonId) async {
    final res = await _api.get<Map<String, dynamic>>('/lessons/$lessonId');
    return LessonModel.fromJson(res.data ?? const {});
  }

  Future<LessonModel> setLessonCompleted(
    String lessonId, {
    required bool completed,
  }) async {
    final res = await _api.patch<Map<String, dynamic>>(
      '/lessons/$lessonId/complete',
      data: {'completed': completed},
    );
    return LessonModel.fromJson(res.data ?? const {});
  }

  // ----------------------------- Notas -----------------------------
  Future<SubjectGradesModel> fetchGrades(String subjectId) async {
    final res = await _api.get<Map<String, dynamic>>(
      '/subjects/$subjectId/grades',
    );
    return SubjectGradesModel.fromJson(res.data ?? const {});
  }

  // ----------------------------- Quizzes -----------------------------
  Future<List<QuizSummaryModel>> fetchQuizzes(String subjectId) async {
    final res = await _api.get<List<dynamic>>('/subjects/$subjectId/quizzes');
    final data = res.data ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(QuizSummaryModel.fromJson)
        .toList();
  }

  Future<QuizDetailModel> fetchQuizDetail(String quizId) async {
    final res = await _api.get<Map<String, dynamic>>('/quizzes/$quizId');
    return QuizDetailModel.fromJson(res.data ?? const {});
  }

  Future<AnswerResultModel> checkQuizAnswer({
    required String quizId,
    required String questionId,
    required String answer,
  }) async {
    final res = await _api.post<Map<String, dynamic>>(
      '/quizzes/$quizId/check-answer',
      data: {'question_id': questionId, 'answer': answer},
    );
    return AnswerResultModel.fromJson(res.data ?? const {});
  }

  Future<QuizSubmitResultModel> submitQuiz({
    required String quizId,
    required Map<String, String> answers,
  }) async {
    final payload = [
      for (final entry in answers.entries)
        {'question_id': entry.key, 'answer': entry.value},
    ];
    final res = await _api.post<Map<String, dynamic>>(
      '/quizzes/$quizId/submit',
      data: {'answers': payload},
    );
    return QuizSubmitResultModel.fromJson(res.data ?? const {});
  }

  // ----------------------------- Flashcards (SM-2) -----------------------------
  Future<List<FlashcardModel>> fetchFlashcards(
    String subjectId, {
    bool dueOnly = false,
  }) async {
    final res = await _api.get<List<dynamic>>(
      '/subjects/$subjectId/flashcards',
      queryParameters: dueOnly ? {'due_only': true} : null,
    );
    final data = res.data ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(FlashcardModel.fromJson)
        .toList();
  }

  Future<FlashcardModel> reviewFlashcard({
    required String flashcardId,
    required bool remembered,
  }) async {
    final res = await _api.post<Map<String, dynamic>>(
      '/flashcards/$flashcardId/review',
      data: {'remembered': remembered},
    );
    return FlashcardModel.fromJson(res.data ?? const {});
  }

  // ----------------------------- Mentor IA -----------------------------
  Future<MentorMistakeExplanationModel> explainMistake({
    required String questionId,
    required String studentAnswer,
  }) async {
    final res = await _api.post<Map<String, dynamic>>(
      '/mentor/explain-mistake',
      data: {
        'question_id': questionId,
        'student_answer': studentAnswer,
      },
    );
    return MentorMistakeExplanationModel.fromJson(res.data ?? const {});
  }

  Future<List<MentorMessageModel>> fetchMentorChatHistory(
    String subjectId,
  ) async {
    final res = await _api.get<List<dynamic>>('/mentor/chat/$subjectId');
    final data = res.data ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(MentorMessageModel.fromJson)
        .toList();
  }

  Future<MentorMessageModel> sendMentorMessage({
    required String subjectId,
    required String message,
  }) async {
    final res = await _api.post<Map<String, dynamic>>(
      '/mentor/chat',
      data: {'subject_id': subjectId, 'message': message},
    );
    return MentorMessageModel.fromJson(res.data ?? const {});
  }
}

final studyRepositoryProvider = Provider<StudyRepository>(
  (_) => StudyRepository(ApiClient.instance),
);

final subjectLessonsProvider =
    FutureProvider.family<List<LessonModel>, String>((ref, subjectId) {
  return ref.read(studyRepositoryProvider).fetchLessons(subjectId);
});

final lessonDetailProvider =
    FutureProvider.family<LessonModel, String>((ref, lessonId) {
  return ref.read(studyRepositoryProvider).fetchLesson(lessonId);
});

final subjectGradesProvider =
    FutureProvider.family<SubjectGradesModel, String>((ref, subjectId) {
  return ref.read(studyRepositoryProvider).fetchGrades(subjectId);
});

final subjectQuizzesProvider =
    FutureProvider.family<List<QuizSummaryModel>, String>((ref, subjectId) {
  return ref.read(studyRepositoryProvider).fetchQuizzes(subjectId);
});

final quizDetailProvider =
    FutureProvider.family<QuizDetailModel, String>((ref, quizId) {
  return ref.read(studyRepositoryProvider).fetchQuizDetail(quizId);
});

final subjectFlashcardsProvider =
    FutureProvider.family<List<FlashcardModel>, String>((ref, subjectId) {
  return ref.read(studyRepositoryProvider).fetchFlashcards(subjectId);
});
