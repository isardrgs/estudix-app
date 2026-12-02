import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_error.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../subjects/data/subject_model.dart';
import '../../subjects/presentation/subjects_widgets.dart';
import '../data/study_repository.dart';
import 'study_widgets.dart';

class ExercisesListScreen extends ConsumerWidget {
  const ExercisesListScreen({super.key, required this.subject});

  final SubjectModel subject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quizzesAsync = ref.watch(subjectQuizzesProvider(subject.id));

    return quizzesAsync.when(
      loading: () => _ExercisesStateScaffold(
        subjectName: subject.name,
        child: const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
      error: (err, _) => _ExercisesStateScaffold(
        subjectName: subject.name,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatApiError(
                    err,
                    fallback: 'Não foi possível carregar os exercícios.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () =>
                      ref.invalidate(subjectQuizzesProvider(subject.id)),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (quizzes) {
        final items = [
          for (final quiz in quizzes)
            StudyItem(
              title: quiz.title,
              percent: quiz.progressPercent,
              onTap: () => context.push(
                AppRoutes.quizPlayer(subject.id, quiz.id),
              ),
            ),
        ];

        return StudyListScaffold(
          subjectName: subject.name,
          section: 'Exercícios',
          illustration: 'assets/illustrations/header_exercises.svg',
          listTitle: 'Exercícios',
          items: items,
          color: AppColors.primary,
          progressLabel: 'Exercícios concluídos',
          emptyMessage:
              'Nenhum quiz gerado ainda para ${subject.name}.\nEnvie um material no Estudix Bot para começar.',
          onRefresh: () =>
              ref.refresh(subjectQuizzesProvider(subject.id).future),
          onGrades: () => context.push(AppRoutes.subjectGrades(subject.id)),
          trailing: FilledButton.icon(
            onPressed: () =>
                context.push(AppRoutes.subjectFlashcards(subject.id)),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const FaIcon(FontAwesomeIcons.layerGroup, size: 14),
            label: const Text(
              'Flashcards',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        );
      },
    );
  }
}

class _ExercisesStateScaffold extends StatelessWidget {
  const _ExercisesStateScaffold({
    required this.subjectName,
    required this.child,
  });

  final String subjectName;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: EstudixBottomBar(
        current: EstudixTab.home,
        onSelected: (tab) {
          switch (tab) {
            case EstudixTab.favorites:
            case EstudixTab.home:
              context.go(AppRoutes.home);
            case EstudixTab.ranking:
              context.go(AppRoutes.ranking);
            case EstudixTab.chat:
              context.push(AppRoutes.bot);
            case EstudixTab.profile:
              context.go(AppRoutes.profile);
          }
        },
      ),
      body: Column(
        children: [
          StudyHeader(
            subjectName: subjectName,
            section: 'Exercícios',
            illustration: 'assets/illustrations/header_exercises.svg',
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
