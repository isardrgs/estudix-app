import 'package:estudix/core/router/app_router.dart';
import 'package:estudix/features/auth/presentation/login_screen.dart';
import 'package:estudix/features/auth/presentation/register_screen.dart';
import 'package:estudix/features/auth/presentation/welcome_screen.dart';
import 'package:estudix/features/bot/presentation/estudix_bot_screen.dart';
import 'package:estudix/features/study/presentation/exercises_list_screen.dart';
import 'package:estudix/features/study/presentation/flashcards_screen.dart';
import 'package:estudix/features/study/presentation/grades_screen.dart';
import 'package:estudix/features/study/presentation/lessons_list_screen.dart';
import 'package:estudix/features/subjects/presentation/home_screen.dart';
import 'package:estudix/features/subjects/presentation/subject_hub_screen.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

void main() {
  const designSubjectId = 'sub-design';

  group('Renderização sem overflow em 360x640 e 412x915', () {
    for (final entry in kViewportSizes.entries) {
      final label = entry.key;
      final size = entry.value;

      testWidgets('WelcomeScreen renderiza sem overflow ($label)', (
        tester,
      ) async {
        await pumpEstudixApp(tester, size: size, route: AppRoutes.welcome);
        expect(find.byType(WelcomeScreen), findsOneWidget);
        expect(find.text('ESTUDE\nDO SEU JEITO!'), findsOneWidget);
        expect(find.text('ENTRAR'), findsOneWidget);
        expect(find.text('CRIAR UMA CONTA'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('LoginScreen renderiza sem overflow ($label)', (
        tester,
      ) async {
        await pumpEstudixApp(tester, size: size, route: AppRoutes.login);
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.text('Seu e-mail'), findsOneWidget);
        expect(find.text('Sua senha'), findsOneWidget);
        expect(find.text('ENTRAR'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('EstudixBotScreen renderiza sem overflow ($label)', (
        tester,
      ) async {
        await pumpEstudixApp(tester, size: size, route: AppRoutes.bot);
        expect(find.byType(EstudixBotScreen), findsOneWidget);
        expect(find.text('Sugestões rápidas:'), findsOneWidget);
        expect(find.text('Design'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('HomeScreen renderiza sem overflow ($label)', (
        tester,
      ) async {
        await pumpEstudixApp(tester, size: size, route: AppRoutes.home);
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.text('Meus estudos'), findsOneWidget);
        expect(find.text('Novo estudo'), findsOneWidget);
        expect(find.text('Equações'), findsOneWidget);
        expect(find.text('Java'), findsOneWidget);
        expect(find.text('Design'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('SubjectHubScreen renderiza sem overflow ($label)', (
        tester,
      ) async {
        await pumpEstudixApp(
          tester,
          size: size,
          route: '/subject/$designSubjectId',
        );
        expect(find.byType(SubjectHubScreen), findsOneWidget);
        expect(find.text('Design'), findsOneWidget);
        expect(find.text('Praticar'), findsOneWidget);
        expect(find.text('Estudar'), findsOneWidget);
        expect(find.text('Conversar\ncom a IA'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('ExercisesListScreen renderiza sem overflow ($label)', (
        tester,
      ) async {
        await pumpEstudixApp(
          tester,
          size: size,
          route: AppRoutes.subjectExercises(designSubjectId),
        );
        expect(find.byType(ExercisesListScreen), findsOneWidget);
        expect(find.text('Exercícios'), findsWidgets);
        expect(find.text('Fundamentos'), findsOneWidget);
        expect(find.text('100%'), findsOneWidget);
        expect(find.text('Minhas notas'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('LessonsListScreen renderiza sem overflow ($label)', (
        tester,
      ) async {
        await pumpEstudixApp(
          tester,
          size: size,
          route: AppRoutes.subjectLessons(designSubjectId),
        );
        expect(find.byType(LessonsListScreen), findsOneWidget);
        expect(find.text('Aulas'), findsWidgets);
        expect(find.text('Introdução ao Design'), findsOneWidget);
        expect(find.text('08:00 min'), findsOneWidget);
        expect(find.text('Minhas notas'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('GradesScreen renderiza sem overflow ($label)', (
        tester,
      ) async {
        await pumpEstudixApp(
          tester,
          size: size,
          route: AppRoutes.subjectGrades(designSubjectId),
        );
        expect(find.byType(GradesScreen), findsOneWidget);
        expect(find.text('Minhas notas'), findsOneWidget);
        expect(find.byType(BarChart), findsOneWidget);
        expect(find.text('Média: 8,2'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Compartilhar notas'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Compartilhar notas'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Interações básicas das telas', () {
    testWidgets('Welcome: botões ENTRAR e CRIAR UMA CONTA navegam', (
      tester,
    ) async {
      await pumpEstudixApp(
        tester,
        size: kStandardPhoneSize,
        route: AppRoutes.welcome,
      );

      await tester.tap(find.text('ENTRAR'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsOneWidget);

      await tester.tap(find.text('CRIAR UMA CONTA'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);
    });

    testWidgets('Login: digita e-mail/senha, valida e interage com botões', (
      tester,
    ) async {
      await pumpEstudixApp(
        tester,
        size: kSmallPhoneSize,
        route: AppRoutes.login,
      );

      // Submeter vazio exibe erros de validação.
      await tester.ensureVisible(find.text('ENTRAR'));
      await tester.tap(find.text('ENTRAR'));
      await tester.pumpAndSettle();
      expect(find.text('E-mail inválido'), findsOneWidget);
      expect(find.text('Informe sua senha'), findsOneWidget);

      // Digita e-mail e senha nos campos.
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(2));
      await tester.enterText(fields.at(0), 'aluno@estudix.app');
      await tester.enterText(fields.at(1), 'Senha123!');
      await tester.pumpAndSettle();

      expect(find.text('aluno@estudix.app'), findsOneWidget);
      expect(find.text('Senha123!'), findsOneWidget);

      // Submete o formulário preenchido (sem Supabase configurado, exibe SnackBar amigável).
      await tester.ensureVisible(find.text('ENTRAR'));
      await tester.tap(find.text('ENTRAR'));
      await tester.pumpAndSettle();
      expect(find.text('E-mail inválido'), findsNothing);
      expect(find.text('Informe sua senha'), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);

      // Oculta o SnackBar antes de clicar em "Criar uma conta".
      ScaffoldMessenger.of(
        tester.element(find.byType(LoginScreen)),
      ).hideCurrentSnackBar();
      await tester.pumpAndSettle();

      // Navega para criar conta.
      await tester.ensureVisible(find.text('Criar uma conta'));
      await tester.tap(find.text('Criar uma conta'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);
    });

    testWidgets('Bot: seleciona sugestão rápida e gera estudo com o Estudix', (
      tester,
    ) async {
      await pumpEstudixApp(
        tester,
        size: kStandardPhoneSize,
        route: AppRoutes.bot,
      );

      await tester.tap(find.text('Design'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.text('Enviar arquivo'), findsOneWidget);
      expect(find.text('Criar com o Estudix'), findsOneWidget);
      expect(find.text('Trocar matéria'), findsOneWidget);

      await tester.tap(find.text('Criar com o Estudix'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.text('CONTINUAR'), findsOneWidget);

      await tester.tap(find.text('CONTINUAR'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('Home: favoritar matéria atualiza estrela e filtro de favoritos', (
      tester,
    ) async {
      final subjectsRepo = FakeSubjectsRepository();
      await pumpEstudixApp(
        tester,
        size: kStandardPhoneSize,
        route: AppRoutes.home,
        subjectsRepo: subjectsRepo,
      );

      expect(find.byTooltip('Favoritar'), findsNWidgets(3));
      expect(find.byTooltip('Remover dos favoritos'), findsNothing);

      // Favorita a primeira matéria.
      await tester.tap(find.byTooltip('Favoritar').first);
      await tester.pumpAndSettle();

      expect(subjectsRepo.toggledFavoriteIds, hasLength(1));
      expect(find.byTooltip('Remover dos favoritos'), findsOneWidget);
      expect(find.byTooltip('Favoritar'), findsNWidgets(2));

      // Filtra apenas favoritos pelo botão de filtro.
      await tester.tap(find.bySemanticsLabel('Filtrar favoritos'));
      await tester.pumpAndSettle();
      expect(find.text('Estudos favoritos'), findsOneWidget);
      expect(find.byTooltip('Remover dos favoritos'), findsOneWidget);
      expect(find.byTooltip('Favoritar'), findsNothing);

      // Abre o Estudix Bot pelo botão Novo estudo.
      await tester.tap(find.text('Novo estudo'));
      await tester.pumpAndSettle();
      expect(find.byType(EstudixBotScreen), findsOneWidget);
    });

    testWidgets('Hub, Exercícios, Aulas e Minhas Notas: navegação e botões principais', (
      tester,
    ) async {
      await pumpEstudixApp(
        tester,
        size: kStandardPhoneSize,
        route: '/subject/$designSubjectId',
      );

      // Hub -> Exercícios.
      await tester.tap(find.text('Praticar'));
      await tester.pumpAndSettle();
      expect(find.byType(ExercisesListScreen), findsOneWidget);

      // Exercícios -> Flashcards.
      await tester.tap(find.text('Flashcards'));
      await tester.pumpAndSettle();
      expect(find.byType(FlashcardsScreen), findsOneWidget);

      // Volta para Exercícios -> Minhas notas.
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
      expect(find.byType(ExercisesListScreen), findsOneWidget);

      await tester.ensureVisible(find.text('Minhas notas'));
      await tester.tap(find.text('Minhas notas'));
      await tester.pumpAndSettle();
      expect(find.byType(GradesScreen), findsOneWidget);

      // Minhas notas -> Compartilhar notas.
      await tester.ensureVisible(find.text('Compartilhar notas'));
      await tester.tap(find.text('Compartilhar notas'));
      await tester.pumpAndSettle();
      expect(find.text('Compartilhar notas — em breve'), findsOneWidget);

      // Volta para Exercícios -> Hub -> Aulas.
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
      expect(find.byType(SubjectHubScreen), findsOneWidget);

      await tester.tap(find.text('Estudar'));
      await tester.pumpAndSettle();
      expect(find.byType(LessonsListScreen), findsOneWidget);

      // Aulas -> Minhas notas.
      await tester.ensureVisible(find.text('Minhas notas'));
      await tester.tap(find.text('Minhas notas'));
      await tester.pumpAndSettle();
      expect(find.byType(GradesScreen), findsOneWidget);
    });
  });
}
