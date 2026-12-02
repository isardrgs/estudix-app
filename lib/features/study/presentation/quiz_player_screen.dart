import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_error.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../profile/data/profile_repository.dart';
import '../../subjects/presentation/subjects_widgets.dart';
import '../data/quiz_model.dart';
import '../data/study_repository.dart';

/// Tela interativa de prática de Quiz (1 questão por vez, feedback imediato e Mentor IA).
class QuizPlayerScreen extends ConsumerStatefulWidget {
  const QuizPlayerScreen({
    super.key,
    required this.subjectId,
    required this.quizId,
  });

  final String subjectId;
  final String quizId;

  @override
  ConsumerState<QuizPlayerScreen> createState() => _QuizPlayerScreenState();
}

class _QuizPlayerScreenState extends ConsumerState<QuizPlayerScreen> {
  static const _correctColor = Color(0xFF2E9E4F);
  static const _correctBg = Color(0xFFEAF9EE);
  static const _wrongColor = Color(0xFFD9383A);
  static const _wrongBg = Color(0xFFFDECEC);

  int _currentIndex = 0;
  final Map<String, String> _answers = {};
  final Map<String, AnswerResultModel> _checkedResults = {};
  final Map<String, MentorMistakeExplanationModel> _mentorExplanations = {};

  final TextEditingController _openController = TextEditingController();
  bool _checking = false;
  bool _submitting = false;
  bool _loadingMentor = false;
  QuizSubmitResultModel? _submitResult;

  @override
  void dispose() {
    _openController.dispose();
    super.dispose();
  }

  void _syncOpenEndedController(QuizQuestionModel question) {
    final saved = _answers[question.id] ?? '';
    if (_openController.text != saved) {
      _openController.text = saved;
      _openController.selection = TextSelection.collapsed(offset: saved.length);
    }
  }

  void _selectAnswer(String questionId, String value) {
    if (_checkedResults.containsKey(questionId) || _checking) return;
    setState(() {
      _answers[questionId] = value;
    });
  }

  Future<void> _checkCurrentAnswer(QuizQuestionModel question) async {
    if (_checking || _checkedResults.containsKey(question.id)) return;
    final rawAnswer = question.type == QuestionType.openEnded
        ? _openController.text.trim()
        : (_answers[question.id] ?? '').trim();
    if (rawAnswer.isEmpty) return;

    _answers[question.id] = rawAnswer;
    setState(() => _checking = true);

    try {
      final result = await ref.read(studyRepositoryProvider).checkQuizAnswer(
            quizId: widget.quizId,
            questionId: question.id,
            answer: rawAnswer,
          );
      if (!mounted) return;
      setState(() {
        _checkedResults[question.id] = result;
      });
    } catch (e) {
      if (!mounted) return;
      _showSnack(
        formatApiError(e, fallback: 'Não foi possível verificar a resposta.'),
      );
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _askMentorExplanation(QuizQuestionModel question) async {
    if (_loadingMentor) return;
    final studentAnswer = (_answers[question.id] ?? '').trim();
    if (studentAnswer.isEmpty) return;

    setState(() => _loadingMentor = true);
    try {
      final explanation =
          await ref.read(studyRepositoryProvider).explainMistake(
                questionId: question.id,
                studentAnswer: studentAnswer,
              );
      if (!mounted) return;
      setState(() {
        _mentorExplanations[question.id] = explanation;
      });
    } catch (e) {
      if (!mounted) return;
      _showSnack(
        formatApiError(
          e,
          fallback: 'Não foi possível obter a explicação do Mentor IA.',
        ),
      );
    } finally {
      if (mounted) setState(() => _loadingMentor = false);
    }
  }

  Future<void> _goNextOrSubmit(QuizDetailModel quiz) async {
    if (_currentIndex < quiz.questions.length - 1) {
      final nextIndex = _currentIndex + 1;
      setState(() {
        _currentIndex = nextIndex;
      });
      final nextQ = quiz.questions[nextIndex];
      if (nextQ.type == QuestionType.openEnded) {
        _syncOpenEndedController(nextQ);
      }
      return;
    }

    if (_submitting) return;
    setState(() => _submitting = true);

    try {
      final submitOut = await ref.read(studyRepositoryProvider).submitQuiz(
            quizId: widget.quizId,
            answers: _answers,
          );
      // Atualiza "Minhas notas", lista de exercícios, perfil (medalhas/XP) e ranking.
      ref.invalidate(subjectGradesProvider(widget.subjectId));
      ref.invalidate(subjectQuizzesProvider(widget.subjectId));
      ref.invalidate(profileProvider);
      ref.invalidate(rankingProvider);

      if (!mounted) return;
      setState(() {
        _submitResult = submitOut;
      });
    } catch (e) {
      if (!mounted) return;
      _showSnack(
        formatApiError(e, fallback: 'Não foi possível finalizar o quiz.'),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _restartQuiz() {
    setState(() {
      _currentIndex = 0;
      _answers.clear();
      _checkedResults.clear();
      _mentorExplanations.clear();
      _openController.clear();
      _submitResult = null;
    });
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  static String _formatScore(double score) =>
      score.toStringAsFixed(1).replaceAll('.', ',');

  @override
  Widget build(BuildContext context) {
    final quizAsync = ref.watch(quizDetailProvider(widget.quizId));

    return Scaffold(
      backgroundColor: Colors.white,
      body: quizAsync.when(
        loading: () => Column(
          children: [
            _QuizHeader(
              title: 'Carregando quiz...',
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
            _QuizHeader(
              title: 'Quiz',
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
                          fallback: 'Não foi possível carregar este quiz.',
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
                            ref.invalidate(quizDetailProvider(widget.quizId)),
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
        data: (quiz) {
          if (quiz.questions.isEmpty) {
            return Column(
              children: [
                _QuizHeader(
                  title: quiz.title,
                  progress: 0,
                  counterLabel: '0/0',
                  onBack: () => _handleBack(context),
                ),
                const Expanded(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Este quiz ainda não possui questões.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          if (_submitResult != null) {
            return _buildSummary(context, quiz, _submitResult!);
          }

          final total = quiz.questions.length;
          final question = quiz.questions[_currentIndex];
          if (question.type == QuestionType.openEnded &&
              _openController.text.isEmpty &&
              (_answers[question.id]?.isNotEmpty ?? false)) {
            _syncOpenEndedController(question);
          }

          final result = _checkedResults[question.id];
          final mentorExplanation = _mentorExplanations[question.id];
          final currentAnswer = question.type == QuestionType.openEnded
              ? _openController.text.trim()
              : (_answers[question.id] ?? '').trim();
          final isLast = _currentIndex == total - 1;
          final progress = (_currentIndex + (result != null ? 1 : 0)) / total;

          return Column(
            children: [
              _QuizHeader(
                title: quiz.title,
                progress: progress.clamp(0.0, 1.0),
                counterLabel: '${_currentIndex + 1}/$total',
                onBack: () => _handleBack(context),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    _QuestionCard(
                      index: _currentIndex,
                      question: question,
                    ),
                    const SizedBox(height: 18),
                    _buildAnswerInput(question, result),
                    if (result != null) ...[
                      const SizedBox(height: 18),
                      _FeedbackCard(
                        result: result,
                        loadingMentor: _loadingMentor,
                        hasMentorExplanation: mentorExplanation != null,
                        onAskMentor: () => _askMentorExplanation(question),
                      ),
                    ],
                    if (mentorExplanation != null) ...[
                      const SizedBox(height: 14),
                      _MentorExplanationCard(explanation: mentorExplanation),
                    ],
                  ],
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
                    height: 52,
                    child: result == null
                        ? FilledButton(
                            onPressed: (_checking || currentAnswer.isEmpty)
                                ? null
                                : () => _checkCurrentAnswer(question),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor:
                                  AppColors.accent.withValues(alpha: 0.4),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _checking
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Responder',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          )
                        : FilledButton.icon(
                            onPressed: _submitting
                                ? null
                                : () => _goNextOrSubmit(quiz),
                            style: FilledButton.styleFrom(
                              backgroundColor: isLast
                                  ? AppColors.accent
                                  : AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: _submitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : FaIcon(
                                    isLast
                                        ? FontAwesomeIcons.flagCheckered
                                        : FontAwesomeIcons.arrowRight,
                                    size: 16,
                                  ),
                            label: Text(
                              isLast ? 'Finalizar quiz' : 'Próxima questão',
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

  Widget _buildAnswerInput(
    QuizQuestionModel question,
    AnswerResultModel? result,
  ) {
    final selected = _answers[question.id] ?? '';

    switch (question.type) {
      case QuestionType.multipleChoice:
        final options = question.options ?? const [];
        return Column(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              _OptionTile(
                prefix: String.fromCharCode(65 + i),
                text: options[i],
                selected: selected == options[i],
                state: _optionState(options[i], selected, result),
                onTap: () => _selectAnswer(question.id, options[i]),
              ),
              if (i < options.length - 1) const SizedBox(height: 10),
            ],
          ],
        );

      case QuestionType.trueFalse:
        const choices = ['Verdadeiro', 'Falso'];
        return Row(
          children: [
            for (var i = 0; i < choices.length; i++) ...[
              Expanded(
                child: _TrueFalseButton(
                  label: choices[i],
                  icon: i == 0
                      ? FontAwesomeIcons.check
                      : FontAwesomeIcons.xmark,
                  selected: selected == choices[i],
                  state: _tfOptionState(choices[i], selected, result),
                  onTap: () => _selectAnswer(question.id, choices[i]),
                ),
              ),
              if (i == 0) const SizedBox(width: 12),
            ],
          ],
        );

      case QuestionType.openEnded:
        final isLocked = result != null;
        return TextField(
          controller: _openController,
          enabled: !isLocked && !_checking,
          minLines: 4,
          maxLines: 7,
          onChanged: (v) {
            setState(() {
              _answers[question.id] = v;
            });
          },
          decoration: InputDecoration(
            hintText: 'Escreva sua resposta com suas próprias palavras...',
            filled: true,
            fillColor: isLocked
                ? (result.isCorrect ? _correctBg : _wrongBg)
                : const Color(0xFFF7F5FD),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.primaryLight,
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 2,
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: isLocked
                    ? (result.isCorrect ? _correctColor : _wrongColor)
                    : AppColors.primaryLight,
                width: 1.6,
              ),
            ),
          ),
        );
    }
  }

  _ChoiceVisualState _optionState(
    String option,
    String selected,
    AnswerResultModel? result,
  ) {
    if (result == null) {
      return selected == option
          ? _ChoiceVisualState.selected
          : _ChoiceVisualState.idle;
    }
    final normOpt = option.trim().toLowerCase();
    final normCorrect = result.correctAnswer.trim().toLowerCase();
    final normSel = selected.trim().toLowerCase();
    if (normOpt == normCorrect) return _ChoiceVisualState.correct;
    if (normOpt == normSel && !result.isCorrect) return _ChoiceVisualState.wrong;
    return _ChoiceVisualState.idle;
  }

  _ChoiceVisualState _tfOptionState(
    String choice,
    String selected,
    AnswerResultModel? result,
  ) {
    if (result == null) {
      return selected == choice
          ? _ChoiceVisualState.selected
          : _ChoiceVisualState.idle;
    }
    final isChoiceTrue = choice.toLowerCase().startsWith('v');
    final normCorrect = result.correctAnswer.trim().toLowerCase();
    final isCorrectTrue =
        normCorrect == 'true' || normCorrect.startsWith('v') || normCorrect == '1';
    if (isChoiceTrue == isCorrectTrue) return _ChoiceVisualState.correct;
    if (selected == choice && !result.isCorrect) return _ChoiceVisualState.wrong;
    return _ChoiceVisualState.idle;
  }

  Widget _buildSummary(
    BuildContext context,
    QuizDetailModel quiz,
    QuizSubmitResultModel summary,
  ) {
    final total = quiz.questions.length;
    final passed = summary.score >= 6.0;

    return Column(
      children: [
        _QuizHeader(
          title: 'Resultado do Quiz',
          progress: 1.0,
          counterLabel: '$total/$total',
          onBack: () => _handleBack(context),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.primarySoft],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x246040DE),
                      blurRadius: 14,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: FaIcon(
                          passed
                              ? FontAwesomeIcons.trophy
                              : FontAwesomeIcons.dumbbell,
                          color: AppColors.accent,
                          size: 30,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      quiz.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryStatPill(
                            label: 'Nota final',
                            value: '${_formatScore(summary.score)} / 10',
                            icon: FontAwesomeIcons.star,
                            accent: AppColors.cyan,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _SummaryStatPill(
                            label: 'XP ganho',
                            value: '+${summary.xpEarned} XP',
                            icon: FontAwesomeIcons.bolt,
                            accent: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${summary.correctCount} de $total acertos'
                      '${summary.totalXp != null ? ' • Total: ${summary.totalXp} XP' : ''}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F4FD),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primaryLight),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FaIcon(
                      FontAwesomeIcons.commentDots,
                      color: AppColors.primary,
                      size: 18,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        summary.feedback,
                        style: const TextStyle(
                          fontSize: 14.5,
                          height: 1.45,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (summary.unlockedAchievements.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF6EB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.accent),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          FaIcon(
                            FontAwesomeIcons.medal,
                            color: AppColors.accent,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Nova conquista desbloqueada!',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (final ach in summary.unlockedAchievements)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• ${ach.name}${ach.xpReward > 0 ? ' (+${ach.xpReward} XP)' : ''} — ${ach.description}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: () =>
                      context.push(AppRoutes.subjectGrades(widget.subjectId)),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const FaIcon(FontAwesomeIcons.chartColumn, size: 17),
                  label: const Text(
                    'Ver Minhas notas',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _restartQuiz,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const FaIcon(FontAwesomeIcons.rotateRight, size: 15),
                  label: const Text(
                    'Refazer quiz',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => _handleBack(context),
                child: const Text(
                  'Voltar aos exercícios',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.subjectExercises(widget.subjectId));
    }
  }
}

enum _ChoiceVisualState { idle, selected, correct, wrong }

class _QuizHeader extends StatelessWidget {
  const _QuizHeader({
    required this.title,
    required this.progress,
    required this.counterLabel,
    required this.onBack,
  });

  final String title;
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
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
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
                  value: progress,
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

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.index,
    required this.question,
  });

  final int index;
  final QuizQuestionModel question;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F5FD),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primaryLight, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Questão ${index + 1}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  question.type.label,
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            question.statement,
            style: const TextStyle(
              fontSize: 16.5,
              height: 1.45,
              fontWeight: FontWeight.w600,
              color: AppColors.textDarkest,
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.prefix,
    required this.text,
    required this.selected,
    required this.state,
    required this.onTap,
  });

  final String prefix;
  final String text;
  final bool selected;
  final _ChoiceVisualState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (borderColor, bgColor, badgeBg, badgeFg, trailingIcon) =
        switch (state) {
      _ChoiceVisualState.correct => (
          const Color(0xFF2E9E4F),
          const Color(0xFFEAF9EE),
          const Color(0xFF2E9E4F),
          Colors.white,
          FontAwesomeIcons.solidCircleCheck,
        ),
      _ChoiceVisualState.wrong => (
          const Color(0xFFD9383A),
          const Color(0xFFFDECEC),
          const Color(0xFFD9383A),
          Colors.white,
          FontAwesomeIcons.solidCircleXmark,
        ),
      _ChoiceVisualState.selected => (
          AppColors.primary,
          const Color(0xFFF1EDFC),
          AppColors.primary,
          Colors.white,
          null,
        ),
      _ChoiceVisualState.idle => (
          const Color(0xFFE2E0EC),
          Colors.white,
          AppColors.primaryLight.withValues(alpha: 0.6),
          AppColors.primary,
          null,
        ),
    };

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: borderColor,
              width: selected || state != _ChoiceVisualState.idle ? 2 : 1.2,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    prefix,
                    style: TextStyle(
                      color: badgeFg,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textDarkest,
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 8),
                FaIcon(trailingIcon, color: borderColor, size: 19),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TrueFalseButton extends StatelessWidget {
  const _TrueFalseButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.state,
    required this.onTap,
  });

  final String label;
  final FaIconData icon;
  final bool selected;
  final _ChoiceVisualState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (borderColor, bgColor, fgColor) = switch (state) {
      _ChoiceVisualState.correct => (
          const Color(0xFF2E9E4F),
          const Color(0xFFEAF9EE),
          const Color(0xFF2E9E4F),
        ),
      _ChoiceVisualState.wrong => (
          const Color(0xFFD9383A),
          const Color(0xFFFDECEC),
          const Color(0xFFD9383A),
        ),
      _ChoiceVisualState.selected => (
          AppColors.primary,
          const Color(0xFFF1EDFC),
          AppColors.primary,
        ),
      _ChoiceVisualState.idle => (
          const Color(0xFFE2E0EC),
          Colors.white,
          AppColors.textDark,
        ),
    };

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: borderColor,
              width: selected || state != _ChoiceVisualState.idle ? 2 : 1.2,
            ),
          ),
          child: Column(
            children: [
              FaIcon(icon, color: fgColor, size: 22),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: fgColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({
    required this.result,
    required this.loadingMentor,
    required this.hasMentorExplanation,
    required this.onAskMentor,
  });

  final AnswerResultModel result;
  final bool loadingMentor;
  final bool hasMentorExplanation;
  final VoidCallback onAskMentor;

  @override
  Widget build(BuildContext context) {
    final color =
        result.isCorrect ? const Color(0xFF2E9E4F) : const Color(0xFFD9383A);
    final bg =
        result.isCorrect ? const Color(0xFFEAF9EE) : const Color(0xFFFDECEC);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.6), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FaIcon(
                result.isCorrect
                    ? FontAwesomeIcons.solidCircleCheck
                    : FontAwesomeIcons.solidCircleXmark,
                color: color,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  result.isCorrect
                      ? 'Resposta correta!'
                      : 'Quase lá! Veja a correção',
                  style: TextStyle(
                    color: color,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (result.feedback.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              result.feedback,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: AppColors.textDark,
              ),
            ),
          ],
          if (!result.isCorrect && result.correctAnswer.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Gabarito: ${result.correctAnswer}',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDarkest,
              ),
            ),
          ],
          if (!result.isCorrect && !hasMentorExplanation) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: loadingMentor ? null : onAskMentor,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: loadingMentor
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const FaIcon(FontAwesomeIcons.robot, size: 15),
                label: Text(
                  loadingMentor
                      ? 'Consultando Mentor IA...'
                      : 'Pedir explicação ao Mentor IA',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MentorExplanationCard extends StatelessWidget {
  const _MentorExplanationCard({required this.explanation});

  final MentorMistakeExplanationModel explanation;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F1FD),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              FaIcon(
                FontAwesomeIcons.robot,
                color: AppColors.primary,
                size: 18,
              ),
              SizedBox(width: 8),
              Text(
                'Explicação do Mentor IA',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (explanation.summary.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              explanation.summary,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: AppColors.textDarkest,
              ),
            ),
          ],
          if (explanation.steps.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (var i = 0; i < explanation.steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${i + 1}. ',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        explanation.steps[i],
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.4,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (explanation.tip.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FaIcon(
                    FontAwesomeIcons.lightbulb,
                    color: AppColors.accent,
                    size: 15,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      explanation.tip,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDarkest,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryStatPill extends StatelessWidget {
  const _SummaryStatPill({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final FaIconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          FaIcon(icon, color: accent, size: 18),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
