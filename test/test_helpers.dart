import 'package:dio/dio.dart';
import 'package:estudix/core/network/api_client.dart';
import 'package:estudix/core/router/app_router.dart';
import 'package:estudix/core/theme/app_colors.dart';
import 'package:estudix/features/profile/data/profile_model.dart';
import 'package:estudix/features/profile/data/profile_repository.dart';
import 'package:estudix/features/study/data/flashcard_model.dart';
import 'package:estudix/features/study/data/grades_model.dart';
import 'package:estudix/features/study/data/lesson_model.dart';
import 'package:estudix/features/study/data/mentor_model.dart';
import 'package:estudix/features/study/data/quiz_model.dart';
import 'package:estudix/features/study/data/study_repository.dart';
import 'package:estudix/features/subjects/data/subject_model.dart';
import 'package:estudix/features/subjects/data/subjects_repository.dart';
import 'package:estudix/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Largura de celular pequeno (360x640) e padrão (412x915).
const kSmallPhoneSize = Size(360, 640);
const kStandardPhoneSize = Size(412, 915);

const kViewportSizes = <String, Size>{
  '360x640': kSmallPhoneSize,
  '412x915': kStandardPhoneSize,
};

List<SubjectModel> buildSampleSubjects() => [
      const SubjectModel(
        id: 'sub-equacoes',
        name: 'Equações',
        illustration: 'assets/illustrations/course_math.svg',
        cardColor: Colors.white,
        accentBarColor: AppColors.accent,
        isFavorite: false,
      ),
      const SubjectModel(
        id: 'sub-java',
        name: 'Java',
        illustration: 'assets/illustrations/course_tech.svg',
        cardColor: AppColors.accent,
        accentBarColor: AppColors.primary,
        isFavorite: false,
      ),
      const SubjectModel(
        id: 'sub-design',
        name: 'Design',
        illustration: 'assets/illustrations/course_design.svg',
        cardColor: AppColors.cyan,
        accentBarColor: AppColors.cyanMid,
        isFavorite: false,
      ),
    ];

const kSampleProfile = ProfileModel(
  id: 'user-1',
  name: 'Usuário',
  totalXp: 320,
  streakDays: 5,
  dailyGoalMinutes: 15,
  notificationsEnabled: true,
  medalsCount: 4,
);

List<QuizSummaryModel> buildSampleQuizzes(String subjectId) => [
      QuizSummaryModel(
        id: 'quiz-1',
        subjectId: subjectId,
        title: 'Fundamentos',
        questionsCount: 5,
        attemptsCount: 2,
        latestScore: 10.0,
        bestScore: 10.0,
      ),
      QuizSummaryModel(
        id: 'quiz-2',
        subjectId: subjectId,
        title: 'Cores e Tipografia',
        questionsCount: 5,
        attemptsCount: 1,
        latestScore: 6.0,
        bestScore: 6.0,
      ),
      QuizSummaryModel(
        id: 'quiz-3',
        subjectId: subjectId,
        title: 'Prototipação',
        questionsCount: 5,
        attemptsCount: 0,
      ),
    ];

List<LessonModel> buildSampleLessons(String subjectId) => [
      LessonModel(
        id: 'lesson-1',
        subjectId: subjectId,
        title: 'Introdução ao Design',
        content: '# Introdução\nConteúdo de teste.',
        durationMinutes: 8,
        position: 0,
        completed: true,
      ),
      LessonModel(
        id: 'lesson-2',
        subjectId: subjectId,
        title: 'Hierarquia Visual',
        content: '# Hierarquia\nConteúdo de teste.',
        durationMinutes: 12,
        position: 1,
        completed: false,
      ),
    ];

SubjectGradesModel buildSampleGrades(SubjectModel subject) =>
    SubjectGradesModel(
      subjectId: subject.id,
      subjectName: subject.name,
      average: 8.2,
      totalAttempts: 4,
      topics: const [
        TopicGradeModel(
          quizId: 'quiz-1',
          topic: 'Fundamentos',
          score: 9.0,
          bestScore: 9.0,
          attemptsCount: 2,
        ),
        TopicGradeModel(
          quizId: 'quiz-2',
          topic: 'Tipografia',
          score: 7.5,
          bestScore: 8.0,
          attemptsCount: 1,
        ),
        TopicGradeModel(
          quizId: 'quiz-3',
          topic: 'Cores',
          score: 8.1,
          bestScore: 8.1,
          attemptsCount: 1,
        ),
      ],
    );

class FakeSubjectsRepository extends SubjectsRepository {
  FakeSubjectsRepository({List<SubjectModel>? initialSubjects})
      : _subjects = List<SubjectModel>.from(
          initialSubjects ?? buildSampleSubjects(),
        ),
        super(ApiClient.instance);

  final List<SubjectModel> _subjects;
  final List<String> toggledFavoriteIds = [];

  @override
  Future<List<SubjectModel>> fetchSubjects() async =>
      List<SubjectModel>.from(_subjects);

  @override
  Future<SubjectModel> createSubject({
    required String name,
    String? color,
    String? icon,
  }) async {
    final created = SubjectModel(
      id: 'sub-${_subjects.length + 1}',
      name: name.trim(),
      illustration: 'assets/illustrations/course_general.svg',
      cardColor: AppColors.primaryLight,
      accentBarColor: AppColors.primary,
    );
    _subjects.add(created);
    return created;
  }

  @override
  Future<SubjectModel> toggleFavorite(
    String subjectId, {
    bool? isFavorite,
  }) async {
    toggledFavoriteIds.add(subjectId);
    final idx = _subjects.indexWhere((s) => s.id == subjectId);
    if (idx == -1) {
      throw StateError('Subject $subjectId not found');
    }
    final current = _subjects[idx];
    final updated = current.copyWith(
      isFavorite: isFavorite ?? !current.isFavorite,
    );
    _subjects[idx] = updated;
    return updated;
  }

  @override
  Future<GenerationResult> generateFromTopic(
    String subjectId,
    String topic, {
    CancelToken? cancelToken,
  }) async {
    return const GenerationResult(
      quizId: 'quiz-gen-1',
      lessonIds: ['lesson-gen-1', 'lesson-gen-2'],
      flashcardIds: ['fc-1', 'fc-2', 'fc-3'],
      questionsCount: 5,
    );
  }
}

class FakeStudyRepository extends StudyRepository {
  FakeStudyRepository({
    List<SubjectModel>? subjects,
  })  : _subjects = subjects ?? buildSampleSubjects(),
        super(ApiClient.instance);

  final List<SubjectModel> _subjects;

  @override
  Future<List<QuizSummaryModel>> fetchQuizzes(String subjectId) async =>
      buildSampleQuizzes(subjectId);

  @override
  Future<List<LessonModel>> fetchLessons(String subjectId) async =>
      buildSampleLessons(subjectId);

  @override
  Future<SubjectGradesModel> fetchGrades(String subjectId) async {
    final subject = _subjects.firstWhere(
      (s) => s.id == subjectId,
      orElse: () => _subjects.first,
    );
    return buildSampleGrades(subject);
  }

  @override
  Future<List<FlashcardModel>> fetchFlashcards(
    String subjectId, {
    bool dueOnly = false,
  }) async =>
      const [
        FlashcardModel(
          id: 'fc-1',
          subjectId: 'sub-design',
          front: 'O que é contraste?',
          back: 'Diferença visual entre elementos.',
        ),
      ];

  @override
  Future<List<MentorMessageModel>> fetchMentorChatHistory(
    String subjectId,
  ) async =>
      const [];
}

class FakeProfileRepository extends ProfileRepository {
  FakeProfileRepository({this.profile = kSampleProfile})
      : super(ApiClient.instance);

  final ProfileModel profile;

  @override
  Future<ProfileModel> fetchProfile() async => profile;

  @override
  Future<RankingModel> fetchRanking({int limit = 50}) async =>
      const RankingModel();
}

void setTestViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Future<void> pumpEstudixApp(
  WidgetTester tester, {
  required Size size,
  String? route,
  FakeSubjectsRepository? subjectsRepo,
  FakeStudyRepository? studyRepo,
  FakeProfileRepository? profileRepo,
}) async {
  setTestViewport(tester, size);

  final fakeSubjects = subjectsRepo ?? FakeSubjectsRepository();
  final fakeStudy = studyRepo ?? FakeStudyRepository();
  final fakeProfile = profileRepo ?? FakeProfileRepository();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        subjectsRepositoryProvider.overrideWithValue(fakeSubjects),
        studyRepositoryProvider.overrideWithValue(fakeStudy),
        profileRepositoryProvider.overrideWithValue(fakeProfile),
      ],
      child: const EstudixApp(),
    ),
  );

  if (route != null) {
    appRouter.go(route);
  }
  await tester.pumpAndSettle();
}
