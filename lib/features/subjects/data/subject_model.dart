import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// Matéria/estudo do aluno sincronizada com o backend FastAPI.
class SubjectModel {
  const SubjectModel({
    required this.id,
    required this.name,
    required this.illustration,
    required this.cardColor,
    required this.accentBarColor,
    this.isFavorite = false,
    this.colorHex,
    this.iconKey,
  });

  final String id;
  final String name;
  final String illustration;
  final Color cardColor;
  final Color accentBarColor;
  final bool isFavorite;
  final String? colorHex;
  final String? iconKey;

  SubjectModel copyWith({
    String? name,
    bool? isFavorite,
    Color? cardColor,
    Color? accentBarColor,
    String? illustration,
  }) =>
      SubjectModel(
        id: id,
        name: name ?? this.name,
        illustration: illustration ?? this.illustration,
        cardColor: cardColor ?? this.cardColor,
        accentBarColor: accentBarColor ?? this.accentBarColor,
        isFavorite: isFavorite ?? this.isFavorite,
        colorHex: colorHex,
        iconKey: iconKey,
      );

  factory SubjectModel.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    final name = json['name']?.toString() ?? '';
    final colorHex = json['color'] as String?;
    final iconKey = json['icon'] as String?;
    final isFavorite = json['is_favorite'] == true;

    final palette = _resolveVisuals(
      id: id,
      name: name,
      colorHex: colorHex,
      iconKey: iconKey,
    );

    return SubjectModel(
      id: id,
      name: name,
      illustration: palette.illustration,
      cardColor: palette.cardColor,
      accentBarColor: palette.accentBarColor,
      isFavorite: isFavorite,
      colorHex: colorHex,
      iconKey: iconKey,
    );
  }

  static ({String illustration, Color cardColor, Color accentBarColor})
      _resolveVisuals({
    required String id,
    required String name,
    String? colorHex,
    String? iconKey,
  }) {
    final illustration = _pickIllustration(iconKey ?? name);

    final parsedColor = _parseHexColor(colorHex);
    if (parsedColor != null) {
      final accent = parsedColor == Colors.white
          ? AppColors.accent
          : parsedColor == AppColors.accent
              ? AppColors.primary
              : AppColors.cyanMid;
      return (
        illustration: illustration,
        cardColor: parsedColor,
        accentBarColor: accent,
      );
    }

    const presets = [
      (card: Colors.white, accent: AppColors.accent),
      (card: AppColors.accent, accent: AppColors.primary),
      (card: AppColors.cyan, accent: AppColors.cyanMid),
      (card: AppColors.primaryLight, accent: AppColors.primary),
    ];

    final hash = (id.isNotEmpty ? id : name)
        .codeUnits
        .fold<int>(0, (acc, code) => acc + code);
    final preset = presets[hash % presets.length];

    return (
      illustration: illustration,
      cardColor: preset.card,
      accentBarColor: preset.accent,
    );
  }

  static String _pickIllustration(String hint) {
    final lower = hint.toLowerCase();
    if (lower.contains('math') ||
        lower.contains('matem') ||
        lower.contains('equa') ||
        lower.contains('cálc') ||
        lower.contains('calc') ||
        lower.contains('álge') ||
        lower.contains('alge')) {
      return 'assets/illustrations/course_math.svg';
    }
    if (lower.contains('tech') ||
        lower.contains('java') ||
        lower.contains('python') ||
        lower.contains('flutter') ||
        lower.contains('prog') ||
        lower.contains('código') ||
        lower.contains('codigo') ||
        lower.contains('comput')) {
      return 'assets/illustrations/course_tech.svg';
    }
    if (lower.contains('design') ||
        lower.contains('arte') ||
        lower.contains('ui') ||
        lower.contains('ux')) {
      return 'assets/illustrations/course_design.svg';
    }
    if (lower.contains('hist') ||
        lower.contains('geog') ||
        lower.contains('filos') ||
        lower.contains('sociol')) {
      return 'assets/illustrations/course_history.svg';
    }
    if (lower.contains('ingl') ||
        lower.contains('portug') ||
        lower.contains('espanh') ||
        lower.contains('idiom') ||
        lower.contains('lang') ||
        lower.contains('liter')) {
      return 'assets/illustrations/course_languages.svg';
    }
    if (lower.contains('ciênc') ||
        lower.contains('cienc') ||
        lower.contains('biolog') ||
        lower.contains('quím') ||
        lower.contains('quim') ||
        lower.contains('fís') ||
        lower.contains('fis')) {
      return 'assets/illustrations/course_science.svg';
    }
    if (lower.contains('negóc') ||
        lower.contains('negoc') ||
        lower.contains('econ') ||
        lower.contains('admin') ||
        lower.contains('finan') ||
        lower.contains('busin')) {
      return 'assets/illustrations/course_business.svg';
    }
    return 'assets/illustrations/course_general.svg';
  }

  static Color? _parseHexColor(String? hex) {
    if (hex == null || hex.trim().isEmpty) return null;
    final cleaned = hex.trim().replaceFirst('#', '');
    if (cleaned.length != 6 && cleaned.length != 8) return null;
    final value = int.tryParse(
      cleaned.length == 6 ? 'FF$cleaned' : cleaned,
      radix: 16,
    );
    return value == null ? null : Color(value);
  }
}
