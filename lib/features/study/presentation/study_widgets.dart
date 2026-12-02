import 'package:flutter_svg/flutter_svg.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../subjects/presentation/subjects_widgets.dart';

/// Item de lista (exercício ou aula).
class StudyItem {
  const StudyItem({
    required this.title,
    required this.percent,
    this.durationMin,
    this.onTap,
  });

  final String title;
  final int percent;
  final int? durationMin;
  final VoidCallback? onTap;

  bool get done => percent >= 100;
}

/// Header ciano "Matéria / Seção" com ilustração SVG e voltar.
class StudyHeader extends StatelessWidget {
  const StudyHeader({
    super.key,
    required this.subjectName,
    required this.section,
    required this.illustration,
  });

  final String subjectName;
  final String section;
  final String illustration;

  @override
  Widget build(BuildContext context) {
    return CurvedHeader(
      height: 150,
      color: AppColors.cyan,
      child: Stack(
        children: [
          Positioned(
            top: 6,
            bottom: 14,
            right: 24,
            width: 150,
            child: SvgPicture.asset(
              illustration,
              alignment: Alignment.bottomRight,
              fit: BoxFit.contain,
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            child: IconButton(
              tooltip: 'Voltar',
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(AppRoutes.home),
              icon: const FaIcon(
                FontAwesomeIcons.arrowLeft,
                color: AppColors.textDark,
                size: 22,
              ),
            ),
          ),
          Positioned(
            left: 24,
            bottom: 34,
            right: 170,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  width: 4,
                  height: 62,
                  margin: const EdgeInsets.only(right: 6),
                  color: AppColors.accent,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        subjectName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                          height: 1.1,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          section,
                          style: const TextStyle(
                            fontSize: 28,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Linha da lista: check colorido, título, (duração) e porcentagem.
class StudyItemTile extends StatelessWidget {
  const StudyItemTile({super.key, required this.item, required this.color});

  final StudyItem item;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFDDE7EA))),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: item.done ? color : const Color(0xFFD5E3E8),
                ),
                child: item.done
                    ? const Center(
                        child: FaIcon(
                          FontAwesomeIcons.check,
                          color: Colors.white,
                          size: 15,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                    if (item.durationMin != null)
                      Text(
                        '${item.durationMin.toString().padLeft(2, '0')}:00 min',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textDark,
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                '${item.percent}%',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w400,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botão "Minhas notas" + barra de progresso com medalhas.
class StudyFooter extends StatelessWidget {
  const StudyFooter({
    super.key,
    required this.color,
    required this.completed,
    required this.total,
    required this.label,
    required this.onGrades,
  });

  final Color color;
  final int completed;
  final int total;
  final String label;
  final VoidCallback onGrades;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Material(
            color: color,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onGrades,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Text(
                  'Minhas notas',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const FaIcon(
              FontAwesomeIcons.medal,
              color: AppColors.primarySoft,
              size: 26,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : completed / total,
                      minHeight: 14,
                      color: color,
                      backgroundColor: const Color(0xFFD5E3E8),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$label $completed/$total',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const FaIcon(
              FontAwesomeIcons.medal,
              color: AppColors.accent,
              size: 30,
            ),
          ],
        ),
      ],
    );
  }
}

/// Scaffold comum às telas de lista (exercícios e aulas).
class StudyListScaffold extends StatelessWidget {
  const StudyListScaffold({
    super.key,
    required this.subjectName,
    required this.section,
    required this.illustration,
    required this.listTitle,
    required this.items,
    required this.color,
    required this.progressLabel,
    required this.onGrades,
    this.trailing,
    this.onRefresh,
    this.emptyMessage,
  });

  final String subjectName;
  final String section;
  final String illustration;
  final String listTitle;
  final List<StudyItem> items;
  final Color color;
  final String progressLabel;
  final VoidCallback onGrades;
  final Widget? trailing;
  final Future<void> Function()? onRefresh;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    final completed = items.where((e) => e.done).length;
    final listView = ListView(
      physics: onRefresh != null ? const AlwaysScrollableScrollPhysics() : null,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                listTitle,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 4),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 36),
            child: Center(
              child: Text(
                emptyMessage ?? 'Nenhum conteúdo disponível ainda.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.5,
                  color: AppColors.textDark.withValues(alpha: 0.75),
                ),
              ),
            ),
          )
        else
          for (final item in items) StudyItemTile(item: item, color: color),
        const SizedBox(height: 20),
        StudyFooter(
          color: color,
          completed: completed,
          total: items.length,
          label: progressLabel,
          onGrades: onGrades,
        ),
      ],
    );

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
            section: section,
            illustration: illustration,
          ),
          Expanded(
            child: onRefresh != null
                ? RefreshIndicator(
                    color: color,
                    onRefresh: onRefresh!,
                    child: listView,
                  )
                : listView,
          ),
        ],
      ),
    );
  }
}

