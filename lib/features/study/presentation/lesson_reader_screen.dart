import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_error.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../subjects/presentation/subjects_widgets.dart';
import '../data/lesson_model.dart';
import '../data/study_repository.dart';

/// Tela de leitura de aula em Markdown com marcação de conclusão persistida.
class LessonReaderScreen extends ConsumerStatefulWidget {
  const LessonReaderScreen({
    super.key,
    required this.subjectId,
    required this.lessonId,
  });

  final String subjectId;
  final String lessonId;

  @override
  ConsumerState<LessonReaderScreen> createState() => _LessonReaderScreenState();
}

class _LessonReaderScreenState extends ConsumerState<LessonReaderScreen> {
  bool _saving = false;

  Future<void> _toggleCompleted(LessonModel lesson) async {
    if (_saving) return;
    setState(() => _saving = true);
    final nextState = !lesson.completed;

    try {
      await ref.read(studyRepositoryProvider).setLessonCompleted(
            lesson.id,
            completed: nextState,
          );
      ref.invalidate(lessonDetailProvider(lesson.id));
      ref.invalidate(subjectLessonsProvider(widget.subjectId));

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              nextState
                  ? 'Aula marcada como concluída!'
                  : 'Conclusão da aula removida.',
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              formatApiError(
                e,
                fallback: 'Não foi possível atualizar o status da aula.',
              ),
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lessonAsync = ref.watch(lessonDetailProvider(widget.lessonId));

    return Scaffold(
      backgroundColor: Colors.white,
      body: lessonAsync.when(
        loading: () => Column(
          children: [
            _ReaderHeader(
              title: 'Carregando aula...',
              subjectId: widget.subjectId,
            ),
            const Expanded(
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
          ],
        ),
        error: (err, _) => Column(
          children: [
            _ReaderHeader(
              title: 'Aula',
              subjectId: widget.subjectId,
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        formatApiError(
                          err,
                          fallback: 'Não foi possível abrir esta aula.',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => ref.invalidate(
                          lessonDetailProvider(widget.lessonId),
                        ),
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
          ],
        ),
        data: (lesson) {
          final markdown = lesson.content.trim().isEmpty
              ? '_Esta aula ainda não possui conteúdo em texto._'
              : lesson.content;

          return Column(
            children: [
              _ReaderHeader(
                title: lesson.title,
                durationMinutes: lesson.durationMinutes,
                completed: lesson.completed,
                subjectId: widget.subjectId,
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
                  child: MarkdownBody(
                    data: markdown,
                    selectable: true,
                    styleSheet: _markdownStyle(context),
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(color: Color(0xFFECECF2)),
                    ),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: _saving ? null : () => _toggleCompleted(lesson),
                      style: FilledButton.styleFrom(
                        backgroundColor: lesson.completed
                            ? AppColors.primaryLight
                            : AppColors.green,
                        foregroundColor: lesson.completed
                            ? AppColors.primary
                            : AppColors.textDarkest,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: AppColors.textDark,
                              ),
                            )
                          : FaIcon(
                              lesson.completed
                                  ? FontAwesomeIcons.solidCircleCheck
                                  : FontAwesomeIcons.check,
                              size: 18,
                            ),
                      label: Text(
                        lesson.completed
                            ? 'Aula concluída'
                            : 'Marcar como concluída',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  MarkdownStyleSheet _markdownStyle(BuildContext context) {
    return MarkdownStyleSheet(
      p: const TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 15.5,
        height: 1.6,
        color: AppColors.textDark,
      ),
      h1: const TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
        height: 1.3,
      ),
      h2: const TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: AppColors.textDarkest,
        height: 1.35,
      ),
      h3: const TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
        color: AppColors.textDark,
        height: 1.35,
      ),
      strong: const TextStyle(
        fontFamily: 'Montserrat',
        fontWeight: FontWeight.w700,
        color: AppColors.textDarkest,
      ),
      em: const TextStyle(
        fontFamily: 'Montserrat',
        fontStyle: FontStyle.italic,
        color: AppColors.textDark,
      ),
      listBullet: const TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 15.5,
        color: AppColors.primary,
        fontWeight: FontWeight.w700,
      ),
      blockquote: const TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 15,
        fontStyle: FontStyle.italic,
        color: AppColors.textDark,
        height: 1.5,
      ),
      blockquoteDecoration: BoxDecoration(
        color: AppColors.primaryLight.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(8),
        border: const Border(
          left: BorderSide(color: AppColors.primary, width: 4),
        ),
      ),
      blockquotePadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 10,
      ),
      code: const TextStyle(
        fontSize: 13.5,
        color: AppColors.primary,
        backgroundColor: Color(0xFFF3F0FC),
      ),
      codeblockDecoration: BoxDecoration(
        color: const Color(0xFFF5F6FA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE3E5F0)),
      ),
      codeblockPadding: const EdgeInsets.all(14),
    );
  }
}

class _ReaderHeader extends StatelessWidget {
  const _ReaderHeader({
    required this.title,
    required this.subjectId,
    this.durationMinutes,
    this.completed = false,
  });

  final String title;
  final String subjectId;
  final int? durationMinutes;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    return CurvedHeader(
      height: 120,
      color: AppColors.cyan,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 16, 20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Voltar',
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(AppRoutes.subjectLessons(subjectId)),
              icon: const FaIcon(
                FontAwesomeIcons.arrowLeft,
                color: AppColors.textDark,
                size: 22,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                      height: 1.15,
                    ),
                  ),
                  if (durationMinutes != null || completed) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (durationMinutes != null) ...[
                          const FaIcon(
                            FontAwesomeIcons.clock,
                            size: 12,
                            color: AppColors.textDark,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '$durationMinutes min',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                        if (durationMinutes != null && completed)
                          const SizedBox(width: 12),
                        if (completed)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.green,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Concluída',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDarkest,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
