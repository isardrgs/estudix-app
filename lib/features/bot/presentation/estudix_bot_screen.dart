import 'dart:async';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_error.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../subjects/data/subject_model.dart';
import '../../subjects/data/subjects_repository.dart';

enum _Step { askSubject, chooseOption, upload, processing, done }

class _Msg {
  const _Msg(this.text, {required this.fromBot});
  final String text;
  final bool fromBot;
}

/// Chatbot de início (telas 3–6) integrado ao FastAPI via Riverpod.
class EstudixBotScreen extends ConsumerStatefulWidget {
  const EstudixBotScreen({super.key});

  @override
  ConsumerState<EstudixBotScreen> createState() => _EstudixBotScreenState();
}

class _EstudixBotScreenState extends ConsumerState<EstudixBotScreen> {
  static const _grey = Color(0xFFE9E9E9);
  static const _quickSubjects = [
    'Design',
    'Java',
    'Equações',
    'História',
    'Inglês',
    'Ciências',
  ];

  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<_Msg> _messages = [
    const _Msg(
      'Olá!\nPronto para começar seus estudos hoje?\n\n'
      'Escolha uma matéria para iniciar, envie seus materiais ou se '
      'preferir posso criar o conteúdo pra você!',
      fromBot: true,
    ),
  ];

  _Step _step = _Step.askSubject;
  String _subject = '';
  SubjectModel? _createdSubject;
  CancelToken? _generationCancelToken;

  double _progress = 0.0;
  String _progressLabel = '';
  Timer? _progressTimer;

  @override
  void dispose() {
    _progressTimer?.cancel();
    _generationCancelToken?.cancel('Screen disposed');
    if (_step != _Step.done && _createdSubject != null) {
      final orphanId = _createdSubject!.id;
      _createdSubject = null;
      unawaited(
        ref.read(subjectsProvider.notifier).deleteSubject(orphanId).catchError((_) {}),
      );
    }
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _cleanupOrphanSubject() async {
    if (_step == _Step.done || _createdSubject == null) return;
    final orphanId = _createdSubject!.id;
    _createdSubject = null;
    try {
      await ref.read(subjectsProvider.notifier).deleteSubject(orphanId);
    } catch (_) {
      // Melhor esforço: se já não existir ou falhar rede, ignora.
    }
  }

  void _add(_Msg m) {
    if (!mounted) return;
    setState(() => _messages.add(m));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _startSmoothGenerationProgress({
    required double from,
    required List<String> stages,
  }) {
    _progressTimer?.cancel();
    var elapsedTicks = 0;
    setState(() {
      _progress = from;
      _progressLabel = stages.first;
    });

    _progressTimer = Timer.periodic(const Duration(milliseconds: 350), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      elapsedTicks += 1;
      setState(() {
        // Avança suavemente de forma assintótica até 94% enquanto a IA responde.
        final remaining = 0.94 - _progress;
        if (remaining > 0.004) {
          _progress += remaining * 0.08;
        }
        final stageIndex = (elapsedTicks ~/ 8).clamp(0, stages.length - 1);
        _progressLabel = stages[stageIndex];
      });
    });
  }

  void _stopProgressTimer() {
    _progressTimer?.cancel();
    _progressTimer = null;
  }

  static final _studyPrefixRe = RegExp(
    r'^(eu\s+)?(quero|gostaria\s+de|preciso|vou)\s+(estudar|aprender|revisar)\s*(sobre\s+|de\s+)?|^(estudar|aprender|revisar)\s+(sobre\s+|de\s+)?',
    caseSensitive: false,
  );

  static const _smallTalkPhrases = {
    'oi',
    'ola',
    'alo',
    'eae',
    'eai',
    'e ai',
    'fala',
    'fala ai',
    'salve',
    'opa',
    'hey',
    'hi',
    'hello',
    'tudo bem',
    'td bem',
    'tudo bom',
    'td bom',
    'como vai',
    'como voce esta',
    'como vc esta',
    'como vc ta',
    'como voce ta',
    'beleza',
    'blz',
    'suave',
    'bom dia',
    'boa tarde',
    'boa noite',
    'obrigado',
    'obrigada',
    'valeu',
    'vlw',
    'ok',
    'okay',
    'sim',
    'nao',
    'tchau',
    'ate mais',
    'flw',
    'kkk',
    'haha',
    'rs',
    'rsrs',
    'teste',
    'testando',
    'nada',
    'sei la',
  };

  String _normalizeForCheck(String raw) {
    var s = raw.toLowerCase().trim();
    const accentMap = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'é': 'e',
      'ê': 'e',
      'í': 'i',
      'ó': 'o',
      'ô': 'o',
      'õ': 'o',
      'ú': 'u',
      'ç': 'c',
    };
    accentMap.forEach((k, v) => s = s.replaceAll(k, v));
    s = s.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    // Reduz letras repetidas excessivamente (ex.: "oiii" -> "oi", "olaaa" -> "ola").
    s = s.replaceAllMapped(RegExp(r'([a-z])\1{1,}'), (m) => m.group(1)!);
    return s;
  }

  bool _isSmallTalkOrInvalidTopic(String raw) {
    final cleaned = raw.trim();
    if (cleaned.length < 2) return true;
    final norm = _normalizeForCheck(cleaned);
    if (norm.length < 2) return true;
    if (_smallTalkPhrases.contains(norm)) return true;
    // Detecta cumprimentos curtos combinados (ex.: "oi tudo bem", "ola bom dia").
    if (norm.startsWith('oi ') ||
        norm.startsWith('ola ') ||
        norm.contains('tudo bem') ||
        norm.contains('como vai') ||
        norm.contains('como voce esta')) {
      return true;
    }
    return false;
  }

  String _extractTopic(String raw) {
    final stripped = raw.replaceFirst(_studyPrefixRe, '').trim();
    return stripped.isEmpty ? raw.trim() : stripped;
  }

  void _exitScreen() {
    _stopProgressTimer();
    _generationCancelToken?.cancel('User exited');
    unawaited(_cleanupOrphanSubject());
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  void _resetToAskSubject({String? userText}) {
    unawaited(_cleanupOrphanSubject());
    if (userText != null) {
      _add(_Msg(userText, fromBot: false));
    }
    setState(() {
      _subject = '';
      _createdSubject = null;
      _step = _Step.askSubject;
    });
    _add(
      const _Msg(
        'Sem problemas! Qual matéria ou assunto você quer estudar agora?\n\n'
        'Digite o tema ou escolha uma das sugestões abaixo.',
        fromBot: true,
      ),
    );
  }

  void _send() {
    if (_step == _Step.processing) return;
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();

    if (_step == _Step.askSubject) {
      final parsed = _extractTopic(text);
      if (_isSmallTalkOrInvalidTopic(parsed)) {
        _add(_Msg(text, fromBot: false));
        _add(
          const _Msg(
            'Eu sou o Estudix Bot e meu foco aqui é montar seus estudos!\n\n'
            'Para começarmos, me diga qual matéria ou assunto você quer '
            'estudar (ex.: Python, Design, História ou Equações) ou toque '
            'em uma das sugestões abaixo.',
            fromBot: true,
          ),
        );
        return;
      }
      _selectSubject(parsed, userText: text);
    } else if (_step == _Step.chooseOption) {
      final lower = _normalizeForCheck(text);

      // Permite trocar a matéria se o usuário digitar outro tema ("quero estudar Python").
      if (_studyPrefixRe.hasMatch(text)) {
        final newTopic = _extractTopic(text);
        if (!_isSmallTalkOrInvalidTopic(newTopic)) {
          _subject = '';
          _createdSubject = null;
          setState(() => _step = _Step.askSubject);
          _selectSubject(newTopic, userText: text);
          return;
        }
      }

      if (lower.contains('trocar') ||
          lower.contains('outra materia') ||
          lower.contains('mudar') ||
          lower.contains('cancelar')) {
        _resetToAskSubject(userText: text);
        return;
      }

      if (lower.contains('enviar') ||
          lower.contains('arquivo') ||
          lower.contains('pdf') ||
          lower.contains('upload')) {
        _chooseUpload(userText: text);
      } else if (lower.contains('criar') ||
          lower.contains('estudix') ||
          lower.contains('gerar')) {
        _chooseCreate(userText: text);
      } else {
        _add(_Msg(text, fromBot: false));
        _add(
          _Msg(
            'Por aqui eu foco apenas em organizar seu estudo de "$_subject".\n\n'
            'Toque em "Enviar arquivo" ou "Criar com o Estudix" abaixo para '
            'continuar, ou em "Trocar matéria" se quiser escolher outro assunto.',
            fromBot: true,
          ),
        );
      }
    }
  }

  void _selectSubject(String subject, {required String userText}) {
    if (_step != _Step.askSubject) return;
    _subject = subject;
    _createdSubject = null;
    _add(_Msg(userText, fromBot: false));
    setState(() => _step = _Step.chooseOption);
    Future.delayed(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _add(_Msg(
        'Vamos começar seu estudo!\n\n'
        'Você escolheu $_subject, certo?\n'
        'Você pode enviar seus próprios materiais (como PDFs, textos ou '
        'imagens) ou, se preferir, eu posso criar o conteúdo pra você.\n\n'
        'O que você prefere fazer agora?',
        fromBot: true,
      ));
    });
  }

  void _chooseUpload({String userText = 'Quero enviar meu arquivo'}) {
    _add(_Msg(userText, fromBot: false));
    setState(() => _step = _Step.upload);
  }

  Future<SubjectModel> _ensureSubjectCreated() async {
    if (_createdSubject != null) return _createdSubject!;
    final created = await ref
        .read(subjectsProvider.notifier)
        .createSubject(name: _subject);
    _createdSubject = created;
    return created;
  }

  Future<void> _chooseCreate({
    String userText = 'Quero criar com o Estudix',
  }) async {
    _add(_Msg(userText, fromBot: false));
    setState(() {
      _step = _Step.processing;
      _progress = 0.10;
      _progressLabel = 'Criando matéria "$_subject"...';
    });

    try {
      final subject = await _ensureSubjectCreated();
      if (!mounted) return;

      _startSmoothGenerationProgress(
        from: 0.25,
        stages: [
          'Planejando trilha de $_subject...',
          'Escrevendo aulas personalizadas com IA...',
          'Montando exercícios e flashcards...',
          'Finalizando seu pacote de estudos...',
        ],
      );

      _generationCancelToken?.cancel();
      final cancelToken = CancelToken();
      _generationCancelToken = cancelToken;

      final result = await ref
          .read(subjectsRepositoryProvider)
          .generateFromTopic(
            subject.id,
            _subject,
            cancelToken: cancelToken,
          );
      if (!mounted) return;

      _stopProgressTimer();
      _finish(result);
    } catch (e) {
      _stopProgressTimer();
      if (e is DioException && e.type == DioExceptionType.cancel) return;
      await _cleanupOrphanSubject();
      if (!mounted) return;
      _add(_Msg(
        'Ops! Não consegui gerar o conteúdo agora: '
        '${formatApiError(e, fallback: 'tente novamente em instantes.')}\n\n'
        'Você pode tentar novamente ou enviar um arquivo.',
        fromBot: true,
      ));
      setState(() {
        _step = _Step.chooseOption;
        _progress = 0;
        _progressLabel = '';
      });
    }
  }

  Future<void> _pickFile() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'txt', 'docx', 'png', 'jpg'],
    );
    if (files.isEmpty || !mounted) return;

    final file = files.first;
    _add(_Msg('Enviei o arquivo: ${file.name}', fromBot: false));

    setState(() {
      _step = _Step.processing;
      _progress = 0.08;
      _progressLabel = 'Criando matéria "$_subject"...';
    });

    try {
      final subject = await _ensureSubjectCreated();
      if (!mounted) return;

      setState(() {
        _progress = 0.18;
        _progressLabel = 'Enviando ${file.name}...';
      });

      final repo = ref.read(subjectsRepositoryProvider);
      final upload = await repo.uploadMaterial(
        subject.id,
        file,
        onSendProgress: (sent, total) {
          if (!mounted || total <= 0) return;
          final fraction = (sent / total).clamp(0.0, 1.0);
          setState(() {
            _progress = 0.18 + fraction * 0.27; // 18% -> 45%
          });
        },
      );
      if (!mounted) return;

      _startSmoothGenerationProgress(
        from: 0.48,
        stages: [
          'Lendo e analisando seu material...',
          'Criando aulas em Markdown com IA...',
          'Elaborando questões e flashcards...',
          'Salvando tudo na sua matéria...',
        ],
      );

      _generationCancelToken?.cancel();
      final cancelToken = CancelToken();
      _generationCancelToken = cancelToken;

      final result = await repo.generateFromMaterial(
        upload.materialId,
        cancelToken: cancelToken,
      );
      if (!mounted) return;

      _stopProgressTimer();
      _finish(result);
    } catch (e) {
      _stopProgressTimer();
      if (e is DioException && e.type == DioExceptionType.cancel) return;
      await _cleanupOrphanSubject();
      if (!mounted) return;
      _add(_Msg(
        'Não foi possível processar esse material: '
        '${formatApiError(e, fallback: 'verifique o arquivo e tente novamente.')}\n\n'
        'Tente escolher outro arquivo (PDF, TXT, DOCX, PNG ou JPG).',
        fromBot: true,
      ));
      setState(() {
        _step = _Step.upload;
        _progress = 0;
        _progressLabel = '';
      });
    }
  }

  void _finish(GenerationResult result) {
    setState(() {
      _progress = 1.0;
      _progressLabel = 'Tudo pronto!';
      _step = _Step.done;
    });
    final lessons = result.lessonIds.length;
    final questions = result.questionsCount;
    final cards = result.flashcardIds.length;

    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      _add(_Msg(
        'Tudo certo por aqui! Preparei $lessons '
        '${lessons == 1 ? 'aula' : 'aulas'}, $questions '
        '${questions == 1 ? 'questão' : 'questões'} e $cards flashcards '
        'para $_subject.\n\n'
        'Agora é só clicar em “Continuar” para começar seu estudo!',
        fromBot: true,
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          _BotHeader(onExit: _exitScreen),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
              itemCount: _messages.length,
              itemBuilder: (_, i) => _Bubble(_messages[i]),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _actions(),
                  _InputBar(
                    controller: _controller,
                    onSend: _send,
                    enabled: _step != _Step.processing,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actions() {
    switch (_step) {
      case _Step.chooseOption:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child:
                        _OrangeButton('Enviar arquivo', () => _chooseUpload()),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _OrangeButton(
                      'Criar com o Estudix',
                      () => _chooseCreate(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: () => _resetToAskSubject(),
                icon: const Icon(Icons.swap_horiz, size: 16),
                label: const Text(
                  'Trocar matéria',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        );
      case _Step.upload:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: const Color(0xFFC4C4C4),
            borderRadius: BorderRadius.circular(4),
            child: InkWell(
              borderRadius: BorderRadius.circular(4),
              onTap: _pickFile,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(
                      Icons.insert_drive_file,
                      color: AppColors.primarySoft,
                      size: 32,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Clique aqui para enviar seu(s) arquivo(s)',
                        style: TextStyle(
                          fontStyle: FontStyle.italic,
                          fontSize: 14,
                          color: AppColors.textDarkest,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      case _Step.processing:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _SmoothProgressCard(
            progress: _progress,
            label: _progressLabel,
          ),
        );
      case _Step.done:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primarySoft,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              onPressed: () {
                ref.invalidate(subjectsProvider);
                context.go(AppRoutes.home);
              },
              child: const Text(
                'CONTINUAR',
                style: TextStyle(
                  fontSize: 20,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        );
      case _Step.askSubject:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'Sugestões rápidas:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in _quickSubjects)
                      _QuickReplyChip(
                        label: s,
                        onTap: () => _selectSubject(
                          s,
                          userText: 'Quero estudar sobre $s',
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
    }
  }
}

/// Indicador de progresso suave para upload e geração com IA (RNF01).
class _SmoothProgressCard extends StatelessWidget {
  const _SmoothProgressCard({
    required this.progress,
    required this.label,
  });

  final double progress;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primarySoft.withValues(alpha: 0.4)),
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: progress.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        builder: (context, animatedValue, _) {
          final pct = (animatedValue * 100).round();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label.isEmpty ? 'Processando...' : label,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  Text(
                    '$pct%',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: animatedValue,
                  minHeight: 8,
                  color: AppColors.primary,
                  backgroundColor: Colors.white,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BotHeader extends StatelessWidget {
  const _BotHeader({required this.onExit});

  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12,
        bottom: 24,
      ),
      decoration: const BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 10,
            top: 0,
            child: IconButton(
              tooltip: 'Sair',
              onPressed: onExit,
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _RobotAvatar(),
              SizedBox(height: 6),
              Text(
                'ESTUDIX BOT',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Avatar do robô desenhado com widgets (círculo branco + visor escuro).
class _RobotAvatar extends StatelessWidget {
  const _RobotAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(left: 4, child: _ear()),
          Positioned(right: 4, child: _ear()),
          Container(
            width: 46,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.textDarkest, width: 1.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 24,
                  height: 7,
                  decoration: BoxDecoration(
                    color: AppColors.textDarkest,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 6),
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Dot(AppColors.textDarkest),
                    _Dot(AppColors.cyan),
                    _Dot(AppColors.primary),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ear() => Container(
        width: 5,
        height: 16,
        decoration: BoxDecoration(
          color: AppColors.textDarkest,
          borderRadius: BorderRadius.circular(3),
        ),
      );
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 4,
        height: 4,
        margin: const EdgeInsets.symmetric(horizontal: 1),
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.msg);
  final _Msg msg;

  @override
  Widget build(BuildContext context) {
    final bot = msg.fromBot;
    final maxW = MediaQuery.of(context).size.width * 0.78;
    return Align(
      alignment: bot ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxW),
        margin: const EdgeInsets.only(bottom: 14),
        padding: EdgeInsets.symmetric(
          horizontal: bot ? 14 : 16,
          vertical: bot ? 14 : 10,
        ),
        decoration: BoxDecoration(
          color: bot ? _EstudixBotScreenState._grey : AppColors.accent,
          borderRadius: BorderRadius.circular(bot ? 20 : 24),
        ),
        child: Text(
          msg.text,
          style: TextStyle(
            fontSize: 15,
            height: 1.25,
            color: bot ? AppColors.textDarkest : Colors.white,
            fontWeight: bot ? FontWeight.w400 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _QuickReplyChip extends StatelessWidget {
  const _QuickReplyChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _OrangeButton extends StatelessWidget {
  const _OrangeButton(this.label, this.onTap);
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accent,
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.onSend,
    this.enabled = true,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.6,
      child: Container(
        height: 52,
        padding: const EdgeInsets.only(left: 4, right: 4),
        decoration: BoxDecoration(
          color: _EstudixBotScreenState._grey,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFFBDBDBD)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                enabled: enabled,
                onSubmitted: (_) => onSend(),
                textInputAction: TextInputAction.send,
                decoration: const InputDecoration(
                  hintText: 'Escreva aqui...',
                  hintStyle: TextStyle(color: Color(0xFF6B6B7B), fontSize: 15),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
            ),
            Material(
              color: AppColors.accent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: enabled ? onSend : null,
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(Icons.send_rounded, color: Colors.white, size: 22),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
