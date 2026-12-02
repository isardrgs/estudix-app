import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_error.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/data/auth_service.dart';
import '../../subjects/data/subjects_repository.dart';
import '../../subjects/presentation/subjects_widgets.dart';
import '../data/profile_model.dart';
import '../data/profile_repository.dart';

/// Tela de Perfil, Medalhas/Conquistas e Configurações (RNG07, RNG08, RNF07).
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  static const _minDailyGoal = 10;
  static const _maxDailyGoal = 180;
  static const _goalPresets = [10, 15, 30, 45, 60];

  int? _draftDailyGoal;
  bool? _draftNotifications;
  bool _saving = false;
  bool _deleting = false;

  void _onTab(EstudixTab tab) {
    switch (tab) {
      case EstudixTab.favorites:
      case EstudixTab.home:
        context.go(AppRoutes.home);
      case EstudixTab.ranking:
        context.go(AppRoutes.ranking);
      case EstudixTab.chat:
        context.push(AppRoutes.bot);
      case EstudixTab.profile:
        break;
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _saveDailyGoal(int minutes) async {
    final safeMinutes = minutes.clamp(_minDailyGoal, _maxDailyGoal);
    setState(() {
      _draftDailyGoal = safeMinutes;
      _saving = true;
    });
    try {
      await ref
          .read(profileProvider.notifier)
          .updateSettings(dailyGoalMinutes: safeMinutes);
      _showSnack('Meta diária atualizada para $safeMinutes min.');
    } catch (e) {
      _showSnack(
        formatApiError(e, fallback: 'Não foi possível salvar a meta diária.'),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleNotifications(bool enabled) async {
    setState(() {
      _draftNotifications = enabled;
      _saving = true;
    });
    try {
      await ref
          .read(profileProvider.notifier)
          .updateSettings(notificationsEnabled: enabled);
      _showSnack(
        enabled
            ? 'Notificações de estudo ativadas.'
            : 'Notificações de estudo desativadas.',
      );
    } catch (e) {
      setState(() => _draftNotifications = !enabled);
      _showSnack(
        formatApiError(
          e,
          fallback: 'Não foi possível atualizar as notificações.',
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    await AuthService.instance.signOut();
    ref.invalidate(subjectsProvider);
    ref.invalidate(profileProvider);
    ref.invalidate(rankingProvider);
    if (mounted) context.go(AppRoutes.welcome);
  }

  Future<void> _confirmAndDeleteAccount() async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text(
          'Excluir conta e dados?',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: const Text(
          'Em conformidade com a LGPD (RNF07), esta ação excluirá '
          'permanentemente sua conta e todos os seus dados (matérias, '
          'arquivos enviados, aulas, quizzes, notas, flashcards, mensagens '
          'e medalhas). Esta operação não pode ser desfeita.',
          style: TextStyle(fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD9383A),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Excluir definitivamente'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await ref.read(profileProvider.notifier).deleteAccount();
      await AuthService.instance.signOut();
      ref.invalidate(subjectsProvider);
      ref.invalidate(profileProvider);
      ref.invalidate(rankingProvider);
      if (!mounted) return;
      _showSnack('Sua conta e todos os seus dados foram excluídos.');
      context.go(AppRoutes.welcome);
    } catch (e) {
      if (!mounted) return;
      _showSnack(
        formatApiError(
          e,
          fallback: 'Não foi possível excluir sua conta agora.',
        ),
      );
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final profile = profileAsync.asData?.value;

    final goalMinutes =
        (_draftDailyGoal ?? profile?.dailyGoalMinutes ?? _minDailyGoal)
            .clamp(_minDailyGoal, _maxDailyGoal);
    final notificationsEnabled =
        _draftNotifications ?? profile?.notificationsEnabled ?? true;

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: EstudixBottomBar(
        current: EstudixTab.profile,
        onSelected: _onTab,
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          _draftDailyGoal = null;
          _draftNotifications = null;
          await ref.read(profileProvider.notifier).refresh();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            _ProfileHeader(profile: profile),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
              child: profileAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          formatApiError(
                            err,
                            fallback: 'Não foi possível carregar seu perfil.',
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: () =>
                              ref.read(profileProvider.notifier).refresh(),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                          ),
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (data) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _StatsRow(profile: data),
                    const SizedBox(height: 22),
                    const _SectionTitle(
                      icon: FontAwesomeIcons.medal,
                      title: 'Minhas Conquistas',
                    ),
                    const SizedBox(height: 10),
                    _AchievementsList(achievements: data.achievements),
                    const SizedBox(height: 24),
                    const _SectionTitle(
                      icon: FontAwesomeIcons.sliders,
                      title: 'Configurações de Estudo',
                    ),
                    const SizedBox(height: 10),
                    _DailyGoalCard(
                      minutes: goalMinutes,
                      presets: _goalPresets,
                      saving: _saving,
                      onSelect: _saveDailyGoal,
                    ),
                    const SizedBox(height: 12),
                    _NotificationsCard(
                      enabled: notificationsEnabled,
                      saving: _saving,
                      onChanged: _toggleNotifications,
                    ),
                    const SizedBox(height: 24),
                    const _SectionTitle(
                      icon: FontAwesomeIcons.shieldHalved,
                      title: 'Conta e Privacidade (LGPD)',
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _deleting ? null : _signOut,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const FaIcon(
                          FontAwesomeIcons.rightFromBracket,
                          size: 16,
                        ),
                        label: const Text(
                          'Sair da conta',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed:
                            _deleting ? null : _confirmAndDeleteAccount,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFD9383A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: _deleting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const FaIcon(
                                FontAwesomeIcons.trashCan,
                                size: 15,
                              ),
                        label: Text(
                          _deleting
                              ? 'Excluindo conta e dados...'
                              : 'Excluir minha conta e dados',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({this.profile});

  final ProfileModel? profile;

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;
    final displayName = (profile?.name.trim().isNotEmpty == true)
        ? profile!.name
        : (user?.userMetadata?['name']?.toString().trim() ?? 'Usuário');
    final email = user?.email ?? '';

    return CurvedHeader(
      height: 165,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
        child: Row(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.cyan,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const FaIcon(
                FontAwesomeIcons.dog,
                size: 36,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (email.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 13,
                      ),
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

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.profile});

  final ProfileModel profile;

  @override
  Widget build(BuildContext context) {
    Widget stat(FaIconData icon, Color color, String value, String label) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE6E6F0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              FaIcon(icon, size: 20, color: color),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textDark.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        stat(FontAwesomeIcons.bolt, AppColors.primary, '${profile.totalXp}', 'XP Total'),
        const SizedBox(width: 10),
        stat(
          FontAwesomeIcons.fire,
          AppColors.accent,
          '${profile.streakDays}d',
          'Ofensiva',
        ),
        const SizedBox(width: 10),
        stat(
          FontAwesomeIcons.medal,
          const Color(0xFF2E9E4F),
          '${profile.medalsCount}',
          'Medalhas',
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final FaIconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        FaIcon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }
}

class _AchievementsList extends StatelessWidget {
  const _AchievementsList({required this.achievements});

  final List<AchievementModel> achievements;

  FaIconData _iconFor(String key) {
    switch (key) {
      case 'rocket':
        return FontAwesomeIcons.rocket;
      case 'trophy':
        return FontAwesomeIcons.trophy;
      case 'fire':
        return FontAwesomeIcons.fire;
      default:
        return FontAwesomeIcons.medal;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (achievements.isEmpty) {
      return const Text(
        'Nenhuma conquista cadastrada ainda.',
        style: TextStyle(fontSize: 13.5, color: AppColors.textDark),
      );
    }

    return Column(
      children: [
        for (final ach in achievements) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ach.earned
                  ? AppColors.primaryLight.withValues(alpha: 0.35)
                  : const Color(0xFFF6F7FA),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: ach.earned ? AppColors.primary : const Color(0xFFE4E6EE),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: ach.earned
                        ? AppColors.accent
                        : const Color(0xFFD5DAE3),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: FaIcon(
                    _iconFor(ach.icon),
                    size: 20,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ach.name,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: ach.earned
                              ? AppColors.textDark
                              : AppColors.textDark.withValues(alpha: 0.55),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ach.description,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textDark.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FaIcon(
                      ach.earned
                          ? FontAwesomeIcons.circleCheck
                          : FontAwesomeIcons.lock,
                      size: 16,
                      color: ach.earned
                          ? const Color(0xFF2E9E4F)
                          : const Color(0xFF9AA4B2),
                    ),
                    if (ach.xpReward > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        '+${ach.xpReward} XP',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _DailyGoalCard extends StatelessWidget {
  const _DailyGoalCard({
    required this.minutes,
    required this.presets,
    required this.saving,
    required this.onSelect,
  });

  final int minutes;
  final List<int> presets;
  final bool saving;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6E6F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Meta diária de estudos',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Mínimo de 10 minutos por dia (RNG07)',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Diminuir 5 minutos',
                    onPressed:
                        saving || minutes <= 10 ? null : () => onSelect(minutes - 5),
                    icon: const FaIcon(FontAwesomeIcons.circleMinus, size: 20),
                    color: AppColors.primary,
                  ),
                  Text(
                    '$minutes min',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Aumentar 5 minutos',
                    onPressed: saving || minutes >= 180
                        ? null
                        : () => onSelect(minutes + 5),
                    icon: const FaIcon(FontAwesomeIcons.circlePlus, size: 20),
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in presets)
                ChoiceChip(
                  label: Text('$preset min'),
                  selected: minutes == preset,
                  selectedColor: AppColors.primaryLight,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: minutes == preset
                        ? AppColors.primary
                        : AppColors.textDark,
                  ),
                  onSelected: saving ? null : (_) => onSelect(preset),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NotificationsCard extends StatelessWidget {
  const _NotificationsCard({
    required this.enabled,
    required this.saving,
    required this.onChanged,
  });

  final bool enabled;
  final bool saving;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6E6F0)),
      ),
      child: SwitchListTile(
        value: enabled,
        activeThumbColor: AppColors.primary,
        onChanged: saving ? null : onChanged,
        title: const Text(
          'Notificações e lembretes',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        subtitle: const Text(
          'Receba lembretes da sua meta diária e ofensiva (RNG08).',
          style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
        ),
      ),
    );
  }
}
