import 'package:estudix/core/router/app_router.dart';
import 'package:estudix/features/auth/presentation/welcome_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  testWidgets('abre na rota /welcome', (tester) async {
    await pumpEstudixApp(
      tester,
      size: kStandardPhoneSize,
      route: AppRoutes.welcome,
    );
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('ESTUDE\nDO SEU JEITO!'), findsOneWidget);
    expect(find.text('ENTRAR'), findsOneWidget);
  });
}
