import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_error.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../data/subject_model.dart';
import '../data/subjects_repository.dart';
import 'subjects_widgets.dart';

class SubjectHubScreen extends ConsumerWidget {
  const SubjectHubScreen({super.key, required this.subject});

  final SubjectModel subject;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir estudo?'),
        content: Text(
          'Tem certeza que deseja excluir "${subject.name}"? Todas as aulas, '
          'exercícios, flashcards e histórico dessa matéria serão removidos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(subjectsProvider.notifier).deleteSubject(subject.id);
      if (!context.mounted) return;
      context.go(AppRoutes.home);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              formatApiError(
                e,
                fallback: 'Não foi possível excluir a matéria.',
              ),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          CurvedHeader(
            height: 102,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 22),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Voltar',
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go(AppRoutes.home),
                    icon: const FaIcon(
                      FontAwesomeIcons.arrowLeft,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      subject.name,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Opções da matéria',
                    icon: const FaIcon(
                      FontAwesomeIcons.barsStaggered,
                      color: Colors.white,
                      size: 22,
                    ),
                    onSelected: (value) {
                      if (value == 'grades') {
                        context.push(AppRoutes.subjectGrades(subject.id));
                      } else if (value == 'delete') {
                        _confirmDelete(context, ref);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'grades',
                        child: Row(
                          children: [
                            FaIcon(
                              FontAwesomeIcons.chartColumn,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 10),
                            Text('Minhas notas'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            FaIcon(
                              FontAwesomeIcons.trashCan,
                              size: 16,
                              color: Colors.redAccent,
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Excluir estudo',
                              style: TextStyle(color: Colors.redAccent),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
              children: [
                _HubCard(
                  title: 'Praticar',
                  color: AppColors.primary,
                  highlightColor: AppColors.primarySoft,
                  asset: 'assets/illustrations/hub_practice.svg',
                  onTap: () => context.push(AppRoutes.subjectExercises(subject.id)),
                ),
                const SizedBox(height: 18),
                _HubCard(
                  title: 'Estudar',
                  color: AppColors.green,
                  highlightColor: const Color(0xFFA6F285),
                  asset: 'assets/illustrations/hub_study.svg',
                  onTap: () => context.push(AppRoutes.subjectLessons(subject.id)),
                ),
                const SizedBox(height: 18),
                _HubCard(
                  title: 'Conversar\ncom a IA',
                  color: AppColors.cyan,
                  highlightColor: const Color(0xFF7BEBFB),
                  asset: 'assets/illustrations/hub_ai_chat.svg',
                  onTap: () =>
                      context.push(AppRoutes.subjectMentorChat(subject.id)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HubCard extends StatelessWidget {
  const _HubCard({
    required this.title,
    required this.color,
    required this.highlightColor,
    required this.asset,
    required this.onTap,
  });

  final String title;
  final Color color;
  final Color highlightColor;
  final String asset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 158,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: RadialGradient(
          center: const Alignment(-0.35, 0.25),
          radius: 0.95,
          colors: [highlightColor, color],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                top: 10,
                bottom: 10,
                right: 12,
                left: 115,
                child: SvgPicture.asset(
                  asset,
                  alignment: Alignment.centerRight,
                  fit: BoxFit.contain,
                ),
              ),
              Positioned(
                left: 14,
                bottom: 12,
                right: 110,
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 26,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


