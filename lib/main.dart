import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/supabase_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();
  runApp(const ProviderScope(child: EstudixApp()));
}

class EstudixApp extends StatelessWidget {
  const EstudixApp({super.key});

  static const double maxWidth = 430;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Estudix',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: appRouter,
      builder: (context, child) {
        return ColoredBox(
          color: AppColors.textDark,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: maxWidth),
              child: ClipRect(child: child ?? const SizedBox.shrink()),
            ),
          ),
        );
      },
    );
  }
}
