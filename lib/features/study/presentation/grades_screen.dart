import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_error.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../subjects/data/subject_model.dart';
import '../../subjects/presentation/subjects_widgets.dart';
import '../data/grades_model.dart';
import '../data/study_repository.dart';
import 'study_widgets.dart';

class GradesScreen extends ConsumerWidget {
  const GradesScreen({super.key, required this.subject});

  final SubjectModel subject;

  static String _formatScore(double value) =>
      value.toStringAsFixed(1).replaceAll('.', ',');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gradesAsync = ref.watch(subjectGradesProvider(subject.id));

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
            subjectName: subject.name,
            section: 'Minhas notas',
            illustration: 'assets/illustrations/header_grades.svg',
          ),
          Expanded(
            child: gradesAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        formatApiError(
                          err,
                          fallback: 'Não foi possível carregar suas notas.',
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
                            ref.invalidate(subjectGradesProvider(subject.id)),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                        ),
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (grades) => RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () =>
                    ref.refresh(subjectGradesProvider(subject.id).future),
                child: _GradesContent(grades: grades),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradesContent extends StatelessWidget {
  const _GradesContent({required this.grades});

  final SubjectGradesModel grades;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.gradeChart;
    final topics = grades.topics;

    if (topics.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
        children: [
          const Center(
            child: FaIcon(
              FontAwesomeIcons.chartColumn,
              size: 46,
              color: AppColors.primaryLight,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Nenhuma nota registrada ainda',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Complete os quizzes desta matéria para acompanhar sua evolução aqui.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textDark.withValues(alpha: 0.75),
            ),
          ),
        ],
      );
    }

    final barWidth = topics.length <= 4
        ? 40.0
        : (topics.length <= 7 ? 32.0 : 20.0);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 6,
          children: [
            for (var i = 0; i < topics.length; i++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: colors[i % colors.length],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    topics[i].topic,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textDarkest,
                    ),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 300,
          child: BarChart(
            BarChartData(
              minY: 0,
              maxY: 10,
              alignment: topics.length == 1
                  ? BarChartAlignment.center
                  : BarChartAlignment.spaceAround,
              borderData: FlBorderData(show: false),
              gridData: const FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: 2,
              ),
              titlesData: const FlTitlesData(show: false),
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final t = topics[group.x];
                    final scoreText = t.score == null
                        ? 'Sem tentativas'
                        : GradesScreen._formatScore(t.score!);
                    return BarTooltipItem(
                      '${t.topic}\n$scoreText',
                      const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  },
                ),
              ),
              barGroups: [
                for (var i = 0; i < topics.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: (topics[i].score ?? 0.0).clamp(0.0, 10.0),
                        color: colors[i % colors.length],
                        width: barWidth,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            'Média: ${GradesScreen._formatScore(grades.average)}',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
        ),
        if (grades.totalAttempts > 0) ...[
          const SizedBox(height: 4),
          Center(
            child: Text(
              '${grades.totalAttempts} '
              '${grades.totalAttempts == 1 ? 'tentativa avaliada' : 'tentativas avaliadas'}',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textDark.withValues(alpha: 0.7),
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        Center(
          child: FilledButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text('Compartilhar notas — em breve'),
                  ),
                );
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 10,
              ),
              textStyle: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            label: const Text('Compartilhar notas'),
            icon: const FaIcon(FontAwesomeIcons.share, size: 22),
          ),
        ),
      ],
    );
  }
}
