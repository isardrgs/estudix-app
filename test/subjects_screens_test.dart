import 'package:estudix/core/router/app_router.dart';
import 'package:estudix/features/subjects/presentation/home_screen.dart';
import 'package:estudix/features/subjects/presentation/subject_hub_screen.dart';
import 'package:estudix/features/subjects/presentation/subjects_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

void main() {
  testWidgets('HomeScreen e SubjectHubScreen renderizam com layout correto', (
    tester,
  ) async {
    await pumpEstudixApp(
      tester,
      size: const Size(412, 892),
      route: AppRoutes.home,
    );

    expect(find.byType(HomeScreen), findsOneWidget);

    // Garante que a bottom bar tem altura compacta (~57px) na base da tela.
    final barSize = tester.getSize(find.byType(EstudixBottomBar));
    final barRect = tester.getRect(find.byType(EstudixBottomBar));
    expect(barSize.height, lessThan(70));
    expect(barRect.bottom, equals(892));

    // Garante que header, busca e os 3 cards estão visíveis na tela.
    expect(find.text('Olá'), findsOneWidget);
    expect(find.text('Usuário'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('Medalhas'), findsOneWidget);
    expect(find.text('Meus estudos'), findsOneWidget);
    expect(find.text('Novo estudo'), findsOneWidget);
    expect(find.text('Equações'), findsOneWidget);
    expect(find.text('Java'), findsOneWidget);
    expect(find.text('Design'), findsOneWidget);

    // Navega para o Hub de Design ao clicar no card.
    await tester.tap(find.text('Design'));
    await tester.pumpAndSettle();

    expect(find.byType(SubjectHubScreen), findsOneWidget);
    expect(find.text('Praticar'), findsOneWidget);
    expect(find.text('Estudar'), findsOneWidget);
    expect(find.text('Conversar\ncom a IA'), findsOneWidget);

    // Volta para a Home.
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
