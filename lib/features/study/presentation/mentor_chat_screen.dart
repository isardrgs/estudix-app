import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../subjects/data/subject_model.dart';
import '../../subjects/presentation/subjects_widgets.dart';
import '../data/mentor_model.dart';
import '../data/study_repository.dart';

/// Tela de conversa com o Mentor Virtual IA por matéria (ligada à Tela 8 — POST /mentor/chat).
class MentorChatScreen extends ConsumerStatefulWidget {
  const MentorChatScreen({super.key, required this.subject});

  final SubjectModel subject;

  @override
  ConsumerState<MentorChatScreen> createState() => _MentorChatScreenState();
}

class _MentorChatScreenState extends ConsumerState<MentorChatScreen> {
  static const _quickPrompts = [
    'Resuma os pontos principais desta matéria',
    'Me dê um exemplo prático do conteúdo',
    'Crie uma dica para memorizar melhor',
  ];

  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<MentorMessageModel> _messages = [];
  bool _loadingHistory = true;
  bool _sending = false;
  String? _historyError;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _loadingHistory = true;
      _historyError = null;
    });
    try {
      final history = await ref
          .read(studyRepositoryProvider)
          .fetchMentorChatHistory(widget.subject.id);
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(history);
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _historyError = formatApiError(
          e,
          fallback: 'Não foi possível carregar o histórico da conversa.',
        );
      });
    } finally {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  Future<void> _sendMessage([String? preset]) async {
    if (_sending) return;
    final text = (preset ?? _inputController.text).trim();
    if (text.isEmpty) return;

    if (preset == null) {
      _inputController.clear();
    }

    final optimisticId = 'local-${DateTime.now().microsecondsSinceEpoch}';
    final optimisticMsg = MentorMessageModel(
      id: optimisticId,
      subjectId: widget.subject.id,
      role: 'user',
      content: text,
      createdAt: DateTime.now().toIso8601String(),
    );

    setState(() {
      _messages.add(optimisticMsg);
      _sending = true;
    });
    _scrollToBottom();

    try {
      final reply = await ref.read(studyRepositoryProvider).sendMentorMessage(
            subjectId: widget.subject.id,
            message: text,
          );
      if (!mounted) return;
      setState(() {
        _messages.add(reply);
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.removeWhere((m) => m.id == optimisticId);
      });
      if (preset == null) {
        _inputController.text = text;
        _inputController.selection =
            TextSelection.collapsed(offset: text.length);
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              formatApiError(
                e,
                fallback: 'Não foi possível enviar sua mensagem ao Mentor IA.',
              ),
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/subject/${widget.subject.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _MentorHeader(
            subjectName: widget.subject.name,
            onBack: () => _handleBack(context),
          ),
          Expanded(
            child: _loadingHistory
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _historyError != null && _messages.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _historyError!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 16),
                              FilledButton(
                                onPressed: _loadHistory,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                ),
                                child: const Text('Tentar novamente'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                        itemCount: _messages.length +
                            (_messages.isEmpty ? 1 : 0) +
                            (_sending ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (_messages.isEmpty && index == 0) {
                            return _WelcomeBanner(
                              subjectName: widget.subject.name,
                              prompts: _quickPrompts,
                              onSelectPrompt: (p) => _sendMessage(p),
                            );
                          }

                          final msgIndex =
                              _messages.isEmpty ? index - 1 : index;
                          if (msgIndex >= _messages.length) {
                            return const _TypingBubble();
                          }

                          final msg = _messages[msgIndex];
                          return _ChatBubble(message: msg);
                        },
                      ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Color(0xFFECECF2)),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      enabled: !_sending,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Tire sua dúvida sobre ${widget.subject.name}...',
                        filled: true,
                        fillColor: const Color(0xFFF6F4FD),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                            width: 1.6,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: FilledButton(
                      onPressed: _sending ? null : () => _sendMessage(),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.zero,
                        shape: const CircleBorder(),
                      ),
                      child: _sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const FaIcon(
                              FontAwesomeIcons.paperPlane,
                              size: 17,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MentorHeader extends StatelessWidget {
  const _MentorHeader({
    required this.subjectName,
    required this.onBack,
  });

  final String subjectName;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return CurvedHeader(
      height: 112,
      color: AppColors.primary,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 2, 16, 20),
        child: Row(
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
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                child: FaIcon(
                  FontAwesomeIcons.robot,
                  color: Colors.white,
                  size: 19,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Mentor IA',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    subjectName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({
    required this.subjectName,
    required this.prompts,
    required this.onSelectPrompt,
  });

  final String subjectName;
  final List<String> prompts;
  final ValueChanged<String> onSelectPrompt;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFF6F4FD),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.primaryLight),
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
                    'Olá! Sou seu Mentor Estudix',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Posso tirar dúvidas, explicar conceitos passo a passo e ajudar você a dominar $subjectName usando os materiais que você enviou.',
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Sugestões para começar:',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final prompt in prompts)
              ActionChip(
                onPressed: () => onSelectPrompt(prompt),
                backgroundColor: AppColors.accent.withValues(alpha: 0.12),
                side: BorderSide(
                  color: AppColors.accent.withValues(alpha: 0.45),
                ),
                label: Text(
                  prompt,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDarkest,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message});

  final MentorMessageModel message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        decoration: BoxDecoration(
          color: isUser ? AppColors.primary : const Color(0xFFF6F4FD),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 18),
          ),
          border: isUser
              ? null
              : Border.all(color: AppColors.primaryLight, width: 1.1),
        ),
        child: isUser
            ? Text(
                message.content,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
              )
            : MarkdownBody(
                data: message.content,
                selectable: true,
                styleSheet: MarkdownStyleSheet(
                  p: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 14.5,
                    height: 1.45,
                    color: AppColors.textDarkest,
                  ),
                  strong: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                  listBullet: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontWeight: FontWeight.w700,
                    color: AppColors.accent,
                  ),
                  code: const TextStyle(
                    fontSize: 13,
                    color: AppColors.primary,
                    backgroundColor: Color(0xFFECE7FA),
                  ),
                ),
              ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xFFF6F4FD),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primaryLight),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Mentor IA está pensando...',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
