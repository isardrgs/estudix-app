import 'package:material_ui/material_ui.dart';

/// Paleta oficial do Estudix (AGENTS.md).
abstract final class AppColors {
  static const Color primary = Color(0xFF6040DE);
  static const Color primarySoft = Color(0xFF8E78EC);
  static const Color primaryLight = Color(0xFFD8D0F6);
  static const Color accent = Color(0xFFF68826);
  static const Color cyan = Color(0xFF3AE2F8);
  static const Color cyanMid = Color(0xFF4ED4F4);
  static const Color green = Color(0xFF88E862);
  static const Color textDark = Color(0xFF2E2E40);
  static const Color textDarkest = Color(0xFF080814);

  /// Gráfico de notas (7 barras).
  static const List<Color> gradeChart = [
    Color(0xFF6CE4E8),
    Color(0xFF40B8D4),
    Color(0xFF2C8ABA),
    Color(0xFF506E9A),
    Color(0xFF625A92),
    Color(0xFF7E468A),
    Color(0xFF942270),
  ];
}
