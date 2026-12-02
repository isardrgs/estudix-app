import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_error.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../subjects/data/subject_model.dart';
import '../../subjects/presentation/subjects_widgets.dart';
import '../data/flashcard_model.dart';
import '../data/study_repository.dart';

/// Tela de Flashcards com animação flip 3D e agendamento SM-2 no backend (RF04, RNG04).
class FlashcardsScreen extends ConsumerStatefulWidget {
  const FlashcardsScreen({super.key, required this.subject});

  final SubjectModel subject;

  @override
  ConsumerState<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends ConsumerState<FlashcardsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  late final Animation<double> _flipAnimation;

  int _currentIndex = 0;
  int _rememberedCount = 0;
  int _reviewAgainCount = 0;
  bool _isFlipped = false;
  bool _saving = false;
  bool _sessionDone = false;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _flipAnimation = CurvedAnimation(
      parent: _flipController,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _toggleFlip() {
    if (_saving) return;
    if (_isFlipped) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    setState(() => _isFlipped = !_isFlipped);
  }

  Future<void> _submitReview(
    List<FlashcardModel> cards, {
    required bool remembered,
  }) async {
    if (_saving || _currentIndex >= cards.length) return;
    final card = cards[_currentIndex];
    setState(() => _saving = true);

    try {
      final updated = await ref.read(studyRepositoryProvider).reviewFlashcard(
            flashcardId: card.id,
            remembered: remembered,
          );
      if (!mounted) return;

      final intervalText = updated.intervalDays <= 1
          ? 'amanhã'
          : 'em ${updated.intervalDays} dias';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            content: Text(
              remembered
                  ? 'Lembrado! Próxima revisão $intervalText.'
                  : 'Marcado para revisar novamente $intervalText.',
            ),
          ),
        );

      final isLast = _currentIndex >= cards.length - 1;
      _flipController.value = 0;
      setState(() {
        if (remembered) {
          _rememberedCount += 1;
        } else {
          _reviewAgainCount += 1;
        }
        _isFlipped = false;
        if (isLast) {
          _sessionDone = true;
        } else {
          _currentIndex += 1;
        }
      });

      if (isLast) {
        ref.invalidate(subjectFlashcardsProvider(widget.subject.id));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              formatApiError(
                e,
                fallback: 'Não foi possível registrar a revisão do flashcard.',
              ),
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _restartSession() {
    _flipController.value = 0;
    setState(() {
      _currentIndex = 0;
      _rememberedCount = 0;
      _reviewAgainCount = 0;
      _isFlipped = false;
      _sessionDone = false;
    });
    ref.invalidate(subjectFlashcardsProvider(widget.subject.id));
  }

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.subjectExercises(widget.subject.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cardsAsync = ref.watch(subjectFlashcardsProvider(widget.subject.id));

    return Scaffold(
      backgroundColor: Colors.white,
      body: cardsAsync.when(
        loading: () => Column(
          children: [
            _FlashcardsHeader(
              subjectName: widget.subject.name,
              progress: 0,
              counterLabel: '',
              onBack: () => _handleBack(context),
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
            _FlashcardsHeader(
              subjectName: widget.subject.name,
              progress: 0,
              counterLabel: '',
              onBack: () => _handleBack(context),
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
                          fallback: 'Não foi possível carregar os flashcards.',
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
                          subjectFlashcardsProvider(widget.subject.id),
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
        data: (cards) {
          if (cards.isEmpty) {
            return Column(
              children: [
                _FlashcardsHeader(
                  subjectName: widget.subject.name,
                  progress: 0,
                  counterLabel: '0/0',
                  onBack: () => _handleBack(context),
                ),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const FaIcon(
                            FontAwesomeIcons.layerGroup,
                            size: 46,
                            color: AppColors.primaryLight,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Nenhum flashcard disponível',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Envie um material ou gere conteúdo no Estudix Bot para criar flashcards automáticos para ${widget.subject.name}.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.45,
                              color: AppColors.textDark.withValues(alpha: 0.75),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          if (_sessionDone) {
            return _buildSessionComplete(context, cards.length);
          }

          final safeIndex = _currentIndex.clamp(0, cards.length - 1);
          final card = cards[safeIndex];
          final progress = (safeIndex + 1) / cards.length;

          return Column(
            children: [
              _FlashcardsHeader(
                subjectName: widget.subject.name,
                progress: progress,
                counterLabel: '${safeIndex + 1}/${cards.length}',
                onBack: () => _handleBack(context),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _Sm2Chip(
                            icon: FontAwesomeIcons.repeat,
                            label: 'Revisões: ${card.repetitions}',
                          ),
                          const SizedBox(width: 10),
                          _Sm2Chip(
                            icon: FontAwesomeIcons.calendarDay,
                            label: card.intervalDays == 0
                                ? 'Novo card'
                                : 'Intervalo: ${card.intervalDays}d',
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Expanded(
                        child: GestureDetector(
                          onTap: _toggleFlip,
                          child: AnimatedBuilder(
                            animation: _flipAnimation,
                            builder: (context, _) {
                              final angle = _flipAnimation.value * math.pi;
                              final isFront = angle <= math.pi / 2;
                              return Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.identity()
                                  ..setEntry(3, 2, 0.0012)
                                  ..rotateY(angle),
                                child: isFront
                                    ? _FlashcardFace(
                                        isFront: true,
                                        text: card.front,
                                      )
                                    : Transform(
                                        alignment: Alignment.center,
                                        transform: Matrix4.identity()
                                          ..rotateY(math.pi),
                                        child: _FlashcardFace(
                                          isFront: false,
                                          text: card.back,
                                        ),
                                      ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (!_isFlipped)
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton.icon(
                            onPressed: _toggleFlip,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const FaIcon(
                              FontAwesomeIcons.rotate,
                              size: 16,
                            ),
                            label: const Text(
                              'Virar cartão',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 54,
                                child: FilledButton.icon(
                                  onPressed: _saving
                                      ? null
                                      : () => _submitReview(
                                            cards,
                                            remembered: false,
                                          ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.accent,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: _saving
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const FaIcon(
                                          FontAwesomeIcons.rotateLeft,
                                          size: 15,
                                        ),
                                  label: const Text(
                                    'Preciso revisar',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: SizedBox(
                                height: 54,
                                child: FilledButton.icon(
                                  onPressed: _saving
                                      ? null
                                      : () => _submitReview(
                                            cards,
                                            remembered: true,
                                          ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF2E9E4F),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const FaIcon(
                                    FontAwesomeIcons.check,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Lembrei',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSessionComplete(BuildContext context, int total) {
    return Column(
      children: [
        _FlashcardsHeader(
          subjectName: widget.subject.name,
          progress: 1.0,
          counterLabel: '$total/$total',
          onBack: () => _handleBack(context),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.primary, AppColors.primarySoft],
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      children: [
                        const FaIcon(
                          FontAwesomeIcons.award,
                          size: 42,
                          color: AppColors.accent,
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Revisão concluída!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'O agendamento SM-2 foi atualizado automaticamente no servidor.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 13.5,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: _SessionCounterBox(
                                label: 'Lembrei',
                                count: _rememberedCount,
                                color: AppColors.green,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _SessionCounterBox(
                                label: 'Revisar',
                                count: _reviewAgainCount,
                                color: AppColors.accent,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: _restartSession,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const FaIcon(FontAwesomeIcons.rotateRight, size: 15),
                      label: const Text(
                        'Revisar novamente',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => _handleBack(context),
                    child: const Text(
                      'Voltar',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FlashcardsHeader extends StatelessWidget {
  const _FlashcardsHeader({
    required this.subjectName,
    required this.progress,
    required this.counterLabel,
    required this.onBack,
  });

  final String subjectName;
  final double progress;
  final String counterLabel;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return CurvedHeader(
      height: 132,
      color: AppColors.primary,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 2, 16, 22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Voltar',
                  onPressed: onBack,
                  icon: const FaIcon(
                    FontAwesomeIcons.arrowLeft,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subjectName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Text(
                        'Flashcards',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                if (counterLabel.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      counterLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 8,
                  color: AppColors.accent,
                  backgroundColor: Colors.white.withValues(alpha: 0.28),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FlashcardFace extends StatelessWidget {
  const _FlashcardFace({
    required this.isFront,
    required this.text,
  });

  final bool isFront;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        gradient: isFront
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primarySoft],
              )
            : null,
        color: isFront ? null : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: isFront
            ? null
            : Border.all(color: AppColors.accent, width: 2.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1E6040DE),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: isFront
                  ? Colors.white.withValues(alpha: 0.2)
                  : AppColors.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isFront ? 'FRENTE' : 'VERSO',
              style: TextStyle(
                color: isFront ? Colors.white : AppColors.accent,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isFront ? Colors.white : AppColors.textDarkest,
                    fontSize: isFront ? 21 : 18,
                    height: 1.45,
                    fontWeight: isFront ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FaIcon(
                FontAwesomeIcons.handPointer,
                size: 13,
                color: isFront
                    ? Colors.white.withValues(alpha: 0.8)
                    : AppColors.textDark.withValues(alpha: 0.55),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  isFront
                      ? 'Toque para ver a resposta'
                      : 'Toque para ver a frente',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isFront
                        ? Colors.white.withValues(alpha: 0.85)
                        : AppColors.textDark.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Sm2Chip extends StatelessWidget {
  const _Sm2Chip({required this.icon, required this.label});

  final FaIconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primaryLight.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FaIcon(icon, size: 11, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionCounterBox extends StatelessWidget {
  const _SessionCounterBox({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
