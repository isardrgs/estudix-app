import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/auth_service.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/bot/presentation/estudix_bot_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/profile/presentation/ranking_screen.dart';
import '../../features/study/presentation/exercises_list_screen.dart';
import '../../features/study/presentation/flashcards_screen.dart';
import '../../features/study/presentation/grades_screen.dart';
import '../../features/study/presentation/lesson_reader_screen.dart';
import '../../features/study/presentation/lessons_list_screen.dart';
import '../../features/study/presentation/mentor_chat_screen.dart';
import '../../features/study/presentation/quiz_player_screen.dart';
import '../../features/subjects/presentation/home_screen.dart';
import '../../features/subjects/presentation/subject_hub_screen.dart';
import '../../features/subjects/presentation/subject_route_gate.dart';
import '../config/supabase_config.dart';

abstract final class AppRoutes {
  static const welcome = '/welcome';
  static const login = '/login';
  static const register = '/register';
  static const bot = '/bot';
  static const home = '/home';
  static const ranking = '/ranking';
  static const profile = '/profile';
  static String subjectExercises(String id) => '/subject/$id/exercises';
  static String subjectLessons(String id) => '/subject/$id/lessons';
  static String subjectGrades(String id) => '/subject/$id/grades';
  static String subjectFlashcards(String id) => '/subject/$id/flashcards';
  static String subjectMentorChat(String id) => '/subject/$id/mentor';
  static String lessonReader(String subjectId, String lessonId) =>
      '/subject/$subjectId/lessons/$lessonId';
  static String quizPlayer(String subjectId, String quizId) =>
      '/subject/$subjectId/quizzes/$quizId';
}

const _publicAuthRoutes = {
  AppRoutes.welcome,
  AppRoutes.login,
  AppRoutes.register,
};

/// Observer (RNF10) que notifica o [GoRouter] sempre que a sessão do Supabase muda.
class _AuthRefreshListenable extends ChangeNotifier {
  _AuthRefreshListenable() {
    _subscription = AuthService.instance.onAuthStateChange.listen((_) {
      notifyListeners();
    });
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

final _authRefreshListenable = _AuthRefreshListenable();

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.welcome,
  refreshListenable: _authRefreshListenable,
  redirect: (_, state) {
    final loggedIn = AuthService.instance.isAuthenticated;
    final isAuthRoute = _publicAuthRoutes.contains(state.matchedLocation);

    if (loggedIn && isAuthRoute) {
      return AppRoutes.home;
    }
    if (SupabaseConfig.isInitialized && !loggedIn && !isAuthRoute) {
      return AppRoutes.welcome;
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/',
      redirect: (_, _) =>
          AuthService.instance.isAuthenticated ? AppRoutes.home : AppRoutes.welcome,
    ),
    GoRoute(
      path: '/login-callback',
      redirect: (_, _) =>
          AuthService.instance.isAuthenticated ? AppRoutes.home : AppRoutes.welcome,
    ),
    GoRoute(
      path: AppRoutes.welcome,
      builder: (_, _) => const WelcomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (_, _) => const LoginScreen(),
    ),
    GoRoute(
      path: AppRoutes.register,
      builder: (_, _) => const RegisterScreen(),
    ),
    GoRoute(
      path: AppRoutes.bot,
      builder: (_, _) => const EstudixBotScreen(),
    ),
    GoRoute(
      path: AppRoutes.home,
      builder: (_, _) => const HomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.ranking,
      builder: (_, _) => const RankingScreen(),
    ),
    GoRoute(
      path: AppRoutes.profile,
      builder: (_, _) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/subject/:id',
      builder: (_, state) => SubjectRouteGate(
        subjectId: state.pathParameters['id'] ?? '',
        builder: (s) => SubjectHubScreen(subject: s),
      ),
    ),
    GoRoute(
      path: '/subject/:id/exercises',
      builder: (_, state) => SubjectRouteGate(
        subjectId: state.pathParameters['id'] ?? '',
        builder: (s) => ExercisesListScreen(subject: s),
      ),
    ),
    GoRoute(
      path: '/subject/:id/lessons',
      builder: (_, state) => SubjectRouteGate(
        subjectId: state.pathParameters['id'] ?? '',
        builder: (s) => LessonsListScreen(subject: s),
      ),
    ),
    GoRoute(
      path: '/subject/:id/lessons/:lessonId',
      builder: (_, state) => LessonReaderScreen(
        subjectId: state.pathParameters['id'] ?? '',
        lessonId: state.pathParameters['lessonId'] ?? '',
      ),
    ),
    GoRoute(
      path: '/subject/:id/grades',
      builder: (_, state) => SubjectRouteGate(
        subjectId: state.pathParameters['id'] ?? '',
        builder: (s) => GradesScreen(subject: s),
      ),
    ),
    GoRoute(
      path: '/subject/:id/quizzes/:quizId',
      builder: (_, state) => QuizPlayerScreen(
        subjectId: state.pathParameters['id'] ?? '',
        quizId: state.pathParameters['quizId'] ?? '',
      ),
    ),
    GoRoute(
      path: '/subject/:id/flashcards',
      builder: (_, state) => SubjectRouteGate(
        subjectId: state.pathParameters['id'] ?? '',
        builder: (s) => FlashcardsScreen(subject: s),
      ),
    ),
    GoRoute(
      path: '/subject/:id/mentor',
      builder: (_, state) => SubjectRouteGate(
        subjectId: state.pathParameters['id'] ?? '',
        builder: (s) => MentorChatScreen(subject: s),
      ),
    ),
  ],
);
