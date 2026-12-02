import 'dart:math' as math;

import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// Recorte curvo da base do header roxo (ombros inclinados + cantos suaves).
class CurvedHeaderClipper extends CustomClipper<Path> {
  const CurvedHeaderClipper();

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final inset = w * 0.13;
    final shoulderY = h * 0.56;
    final dx = inset;
    final dy = h - shoulderY;
    final diagLen = math.sqrt(dx * dx + dy * dy);
    final c = math.min(28.0, diagLen * 0.45);
    final ux = dx / diagLen;
    final uy = dy / diagLen;

    return Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, shoulderY)
      ..lineTo(w - inset + ux * c, h - uy * c)
      ..quadraticBezierTo(w - inset, h, w - inset - c, h)
      ..lineTo(inset + c, h)
      ..quadraticBezierTo(inset, h, inset - ux * c, h - uy * c)
      ..lineTo(0, shoulderY)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class CurvedHeader extends StatelessWidget {
  const CurvedHeader({
    super.key,
    required this.height,
    required this.child,
    this.color = AppColors.primary,
  });

  final double height;
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    return ClipPath(
      clipper: const CurvedHeaderClipper(),
      child: Container(
        height: height + topPad,
        width: double.infinity,
        color: color,
        padding: EdgeInsets.only(top: topPad),
        child: child,
      ),
    );
  }
}

enum EstudixTab { favorites, ranking, home, chat, profile }

class EstudixBottomBar extends StatelessWidget {
  const EstudixBottomBar({
    super.key,
    required this.current,
    required this.onSelected,
  });

  final EstudixTab current;
  final ValueChanged<EstudixTab> onSelected;

  @override
  Widget build(BuildContext context) {
    Widget item(EstudixTab tab, FaIconData icon, String label) {
      final selected = tab == current;
      return Expanded(
        child: Semantics(
          button: true,
          label: label,
          child: InkWell(
            onTap: () => onSelected(tab),
            child: SizedBox(
              height: 56,
              child: Align(
                alignment: Alignment.center,
                child: FaIcon(
                  icon,
                  size: 26,
                  color: selected
                      ? AppColors.accent
                      : AppColors.accent.withValues(alpha: 0.75),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFECECF2))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: Material(
            color: Colors.transparent,
            child: Row(
              children: [
                item(EstudixTab.favorites, FontAwesomeIcons.solidStar,
                    'Favoritos'),
                item(EstudixTab.ranking, FontAwesomeIcons.trophy, 'Ranking'),
                item(EstudixTab.home, FontAwesomeIcons.house, 'Home'),
                item(EstudixTab.chat, FontAwesomeIcons.solidCommentDots,
                    'Chat / Fórum'),
                item(EstudixTab.profile, FontAwesomeIcons.solidUser, 'Perfil'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
