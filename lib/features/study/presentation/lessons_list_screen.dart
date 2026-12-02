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

class LessonsListScreen extends ConsumerWidget {
  const LessonsListScreen({super.key, required this.subject});

  final SubjectModel subject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessonsAsync = ref.watch(subjectLessonsProvider(subject.id));

    return lessonsAsync.when(
      loading: () => _LessonsStateScaffold(
        subjectName: subject.name,
        child: const Center(
          child: CircularProgressIndicator(color: AppColors.accent),
        ),
      ),
      error: (err, _) => _LessonsStateScaffold(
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
                    fallback: 'Não foi possível carregar as aulas.',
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
                      ref.invalidate(subjectLessonsProvider(subject.id)),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                  ),
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (lessons) {
        final items = [
          for (final lesson in lessons)
            StudyItem(
              title: lesson.title,
              percent: lesson.completed ? 100 : 0,
              durationMin: lesson.durationMinutes,
              onTap: () => context.push(
                AppRoutes.lessonReader(subject.id, lesson.id),
              ),
            ),
        ];

        return StudyListScaffold(
          subjectName: subject.name,
          section: 'Aulas',
          illustration: 'assets/illustrations/header_lessons.svg',
          listTitle: 'Aulas',
          items: items,
          color: AppColors.accent,
          progressLabel: 'Aulas concluídas',
          emptyMessage:
              'Nenhuma aula gerada ainda para ${subject.name}.\nEnvie um material no Estudix Bot para começar.',
          onRefresh: () =>
              ref.refresh(subjectLessonsProvider(subject.id).future),
          onGrades: () => context.push(AppRoutes.subjectGrades(subject.id)),
          trailing: IconButton(
            tooltip: 'Atualizar aulas',
            onPressed: () =>
                ref.invalidate(subjectLessonsProvider(subject.id)),
            icon: const FaIcon(
              FontAwesomeIcons.arrowsRotate,
              color: AppColors.accent,
              size: 20,
            ),
          ),
        );
      },
    );
  }
}

class _LessonsStateScaffold extends StatelessWidget {
  const _LessonsStateScaffold({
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
            section: 'Aulas',
            illustration: 'assets/illustrations/header_lessons.svg',
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
