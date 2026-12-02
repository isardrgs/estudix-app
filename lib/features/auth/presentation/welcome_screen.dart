import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import 'auth_widgets.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 700;
            final illustrationHeight = compact ? 180.0 : 280.0;
            final illustrationOverlap = compact ? -54.0 : -90.0;
            final bottomTopPadding = compact ? 64.0 : 100.0;

            return Column(
              children: [
                // Parte superior roxa com título e ilustração sobreposta.
                Expanded(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: ColoredBox(
                          color: AppColors.primary,
                          child: SafeArea(
                            bottom: false,
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                24,
                                compact ? 16 : 24,
                                24,
                                0,
                              ),
                              child: const Align(
                                alignment: Alignment.topCenter,
                                child: AuthHeader(),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 24,
                        right: 24,
                        bottom: illustrationOverlap,
                        height: illustrationHeight,
                        child: const _WelcomeIllustration(),
                      ),
                    ],
                  ),
                ),
                // Parte inferior branca com botões.
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    32,
                    bottomTopPadding,
                    32,
                    compact ? 20 : 24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AuthButton(
                        label: 'ENTRAR',
                        color: AppColors.primary,
                        onPressed: () => context.push(AppRoutes.login),
                      ),
                      const SizedBox(height: 16),
                      AuthButton(
                        label: 'CRIAR UMA CONTA',
                        onPressed: () => context.push(AppRoutes.register),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _WelcomeIllustration extends StatelessWidget {
  const _WelcomeIllustration();

  static const _asset = 'assets/illustrations/welcome_laptop.svg';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      _asset,
      fit: BoxFit.contain,
      placeholderBuilder: (_) => const SizedBox.shrink(),
      errorBuilder: (_, _, _) => const _FallbackIllustration(),
    );
  }
}

/// Fallback exibido enquanto welcome_laptop.svg não existir.
class _FallbackIllustration extends StatelessWidget {
  const _FallbackIllustration();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 200,
        height: 200,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(color: AppColors.primaryLight, width: 6),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: const Icon(
          Icons.laptop_mac_rounded,
          size: 96,
          color: AppColors.accent,
        ),
      ),
    );
  }
}
