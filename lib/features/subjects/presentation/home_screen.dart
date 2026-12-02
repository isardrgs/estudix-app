import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_error.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/data/auth_service.dart';
import '../../profile/data/profile_repository.dart';
import '../data/subject_model.dart';
import '../data/subjects_repository.dart';
import 'subjects_widgets.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  bool _onlyFavorites = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _userName {
    final user = AuthService.instance.currentUser;
    final meta = user?.userMetadata;
    final raw = (meta?['name'] ?? meta?['full_name'])?.toString().trim();
    if (raw != null && raw.isNotEmpty) return raw;
    final email = user?.email;
    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }
    return 'Usuário';
  }

  Future<void> _toggleFavorite(SubjectModel s) async {
    try {
      await ref.read(subjectsProvider.notifier).toggleFavorite(s);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              formatApiError(
                e,
                fallback: 'Não foi possível atualizar o favorito.',
              ),
            ),
          ),
        );
    }
  }

  Future<void> _confirmDeleteSubject(SubjectModel s) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir estudo?'),
        content: Text(
          'Tem certeza que deseja excluir "${s.name}"? Todas as aulas, '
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
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(subjectsProvider.notifier).deleteSubject(s.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Estudo "${s.name}" excluído.')),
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
                fallback: 'Não foi possível excluir a matéria.',
              ),
            ),
          ),
        );
    }
  }

  void _onTab(EstudixTab tab) {
    switch (tab) {
      case EstudixTab.favorites:
        setState(() => _onlyFavorites = !_onlyFavorites);
      case EstudixTab.ranking:
        context.go(AppRoutes.ranking);
      case EstudixTab.home:
        setState(() => _onlyFavorites = false);
      case EstudixTab.chat:
        context.push(AppRoutes.bot);
      case EstudixTab.profile:
        context.go(AppRoutes.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjectsAsync = ref.watch(subjectsProvider);
    final profile = ref.watch(profileProvider).asData?.value;
    final displayName = (profile?.name.trim().isNotEmpty == true)
        ? profile!.name
        : _userName;
    final medalsCount = profile?.medalsCount ?? 0;

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: EstudixBottomBar(
        current: _onlyFavorites ? EstudixTab.favorites : EstudixTab.home,
        onSelected: _onTab,
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await Future.wait([
            ref.read(subjectsProvider.notifier).refresh(),
            ref.read(profileProvider.notifier).refresh(),
          ]);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            _HomeHeader(
              userName: displayName,
              medals: medalsCount,
              onProfileTap: () => context.go(AppRoutes.profile),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SearchBar(
                    controller: _searchController,
                    hasQuery: _query.isNotEmpty,
                    onChanged: (v) => setState(() => _query = v.trim()),
                    onClear: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                    onFilter: () =>
                        setState(() => _onlyFavorites = !_onlyFavorites),
                    filterActive: _onlyFavorites,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _onlyFavorites ? 'Estudos favoritos' : 'Meus estudos',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textDark.withValues(alpha: 0.75),
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => context.push(AppRoutes.bot),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const FaIcon(FontAwesomeIcons.plus, size: 12),
                        label: const Text(
                          'Novo estudo',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  subjectsAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 64),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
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
                                fallback:
                                    'Não foi possível carregar suas matérias.',
                              ),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              onPressed: () => ref
                                  .read(subjectsProvider.notifier)
                                  .refresh(),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                              ),
                              child: const Text('Tentar novamente'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    data: (subjects) {
                      final normalizedQuery = _query.toLowerCase();
                      final visible = subjects.where((s) {
                        final matches = normalizedQuery.isEmpty ||
                            s.name.toLowerCase().contains(normalizedQuery);
                        return matches && (!_onlyFavorites || s.isFavorite);
                      }).toList();

                      if (subjects.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 48),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Você ainda não criou nenhum estudo.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Toque em "Novo estudo" para criar com o Estudix Bot.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: AppColors.textDark
                                        .withValues(alpha: 0.7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      if (visible.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: Text(
                              'Nenhum estudo encontrado',
                              style: TextStyle(
                                fontSize: 14.5,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        );
                      }

                      return _SubjectGrid(
                        subjects: visible,
                        onFavorite: _toggleFavorite,
                        onDelete: _confirmDeleteSubject,
                      );
                    },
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

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.userName,
    required this.medals,
    required this.onProfileTap,
  });

  final String userName;
  final int medals;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    return CurvedHeader(
      height: 165,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onProfileTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 24, 26),
            child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 82,
                  height: 82,
                  decoration: const BoxDecoration(
                    color: AppColors.cyan,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const FaIcon(
                    FontAwesomeIcons.dog,
                    size: 42,
                    color: AppColors.accent,
                  ),
                ),
                Positioned(
                  right: 2,
                  top: 0,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Olá',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w400,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    userName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const FaIcon(
                      FontAwesomeIcons.medal,
                      size: 30,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$medals',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Medalhas',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.hasQuery,
    required this.onChanged,
    required this.onClear,
    required this.onFilter,
    required this.filterActive,
  });

  final TextEditingController controller;
  final bool hasQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onFilter;
  final bool filterActive;

  @override
  Widget build(BuildContext context) {
    const fill = Color(0xFFD5E2E8);
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: BorderSide.none,
    );

    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Filtrar favoritos',
          child: Material(
            color: filterActive ? AppColors.primaryLight : fill,
            borderRadius: BorderRadius.circular(6),
            child: InkWell(
              onTap: onFilter,
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                width: 36,
                height: 36,
                child: Align(
                  alignment: Alignment.center,
                  child: FaIcon(
                    FontAwesomeIcons.sliders,
                    size: 16,
                    color: filterActive ? AppColors.primary : AppColors.textDark,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SizedBox(
            height: 36,
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
              decoration: InputDecoration(
                hintText: 'Procurar estudo',
                hintStyle: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF7B8B95),
                ),
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(left: 10, right: 8),
                  child: FaIcon(
                    FontAwesomeIcons.magnifyingGlass,
                    size: 15,
                    color: AppColors.textDark,
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 32,
                  minHeight: 36,
                ),
                suffixIcon: hasQuery
                    ? IconButton(
                        tooltip: 'Limpar busca',
                        padding: EdgeInsets.zero,
                        onPressed: onClear,
                        icon: const FaIcon(
                          FontAwesomeIcons.xmark,
                          size: 14,
                          color: AppColors.textDark,
                        ),
                      )
                    : null,
                isDense: true,
                filled: true,
                fillColor: fill,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 9,
                ),
                border: inputBorder,
                enabledBorder: inputBorder,
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Grid assimétrico: linhas alternando 2 cards verticais e 1 card horizontal.
class _SubjectGrid extends StatelessWidget {
  const _SubjectGrid({
    required this.subjects,
    required this.onFavorite,
    required this.onDelete,
  });

  final List<SubjectModel> subjects;
  final ValueChanged<SubjectModel> onFavorite;
  final ValueChanged<SubjectModel> onDelete;

  @override
  Widget build(BuildContext context) {
    const gap = 14.0;
    final rows = <Widget>[];
    var i = 0;
    var wide = false;
    while (i < subjects.length) {
      if (wide) {
        rows.add(
          SizedBox(
            height: 168,
            child: _SubjectCard(
              subject: subjects[i],
              onFavorite: onFavorite,
              onDelete: onDelete,
              isWide: true,
            ),
          ),
        );
        i += 1;
      } else {
        final a = subjects[i];
        final b = i + 1 < subjects.length ? subjects[i + 1] : null;
        rows.add(
          SizedBox(
            height: 215,
            child: Row(
              children: [
                Expanded(
                  child: _SubjectCard(
                    subject: a,
                    onFavorite: onFavorite,
                    onDelete: onDelete,
                    isWide: false,
                  ),
                ),
                const SizedBox(width: gap),
                Expanded(
                  child: b == null
                      ? const SizedBox.shrink()
                      : _SubjectCard(
                          subject: b,
                          onFavorite: onFavorite,
                          onDelete: onDelete,
                          isWide: false,
                        ),
                ),
              ],
            ),
          ),
        );
        i += 2;
      }
      wide = !wide;
      if (i < subjects.length) rows.add(const SizedBox(height: gap));
    }
    return Column(children: rows);
  }
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({
    required this.subject,
    required this.onFavorite,
    required this.onDelete,
    required this.isWide,
  });

  final SubjectModel subject;
  final ValueChanged<SubjectModel> onFavorite;
  final ValueChanged<SubjectModel> onDelete;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final isWhite = subject.cardColor == Colors.white;
    final starColor = isWhite ? AppColors.accent : Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: subject.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: isWhite ? Border.all(color: const Color(0xFFE6E6F0)) : null,
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push('/subject/${subject.id}'),
          child: Stack(
            children: [
              Positioned(
                left: isWide ? 110 : 14,
                top: isWide ? 8 : 34,
                right: 8,
                bottom: isWide ? 8 : 38,
                child: SvgPicture.asset(
                  subject.illustration,
                  alignment:
                      isWide ? Alignment.centerRight : Alignment.center,
                  fit: BoxFit.contain,
                ),
              ),
              Positioned(
                left: 12,
                right: 8,
                bottom: 10,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 3,
                      height: 22,
                      decoration: BoxDecoration(
                        color: subject.accentBarColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        subject.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 2,
                top: 2,
                child: IconButton(
                  tooltip: subject.isFavorite
                      ? 'Remover dos favoritos'
                      : 'Favoritar',
                  onPressed: () => onFavorite(subject),
                  icon: FaIcon(
                    subject.isFavorite
                        ? FontAwesomeIcons.solidStar
                        : FontAwesomeIcons.star,
                    size: 24,
                    color: subject.isFavorite
                        ? starColor
                        : (isWhite ? Colors.black38 : Colors.white70),
                  ),
                ),
              ),
              Positioned(
                right: 2,
                top: 2,
                child: IconButton(
                  tooltip: 'Excluir estudo',
                  onPressed: () => onDelete(subject),
                  icon: FaIcon(
                    FontAwesomeIcons.trashCan,
                    size: 18,
                    color: isWhite ? Colors.black38 : Colors.white70,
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
