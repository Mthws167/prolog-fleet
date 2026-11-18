import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:prolog_fleet/main.dart' as app;

/// E2E no emulador/aparelho contra a API real (stack Docker). Credenciais locais de avaliação,
/// as mesmas do docker-compose; em outro ambiente, passe --dart-define=E2E_USER/E2E_PASSWORD.
const user = String.fromEnvironment('E2E_USER', defaultValue: 'admin');
const password = String.fromEnvironment('E2E_PASSWORD', defaultValue: 'Prolog@2026');

Future<void> waitFor(WidgetTester tester, Finder finder, {Duration timeout = const Duration(seconds: 20)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty) return;
  }
  final visible = find.byType(Text).evaluate().map((e) => (e.widget as Text).data).whereType<String>().take(40).join(' | ');
  throw TestFailure('Não apareceu a tempo: $finder\nNa tela: $visible');
}

Future<void> waitGone(WidgetTester tester, Finder finder) async {
  final end = DateTime.now().add(const Duration(seconds: 10));
  while (DateTime.now().isBefore(end) && finder.evaluate().isNotEmpty) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  await tester.pumpAndSettle();
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// No aparelho, um toque durante a transição de rota pode não chegar ao botão: tenta até a gaveta abrir.
Future<void> openMenuAndGo(WidgetTester tester, String item) async {
  for (var attempt = 0; attempt < 5 && find.byType(Drawer).evaluate().isEmpty; attempt++) {
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Abrir menu'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 600));
  }
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: find.byType(Drawer), matching: find.text(item)));
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login, diagrama do veículo, regra do eixo e listas contra a API real', (tester) async {
    await app.main();
    await waitFor(tester, find.text('Entrar'));

    // Se ficou uma sessão salva de outra execução, sai para começar do login.
    if (find.byTooltip('Abrir menu').evaluate().isNotEmpty) {
      await tester.tap(find.byTooltip('Abrir menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Sair'));
      await waitFor(tester, find.text('Entrar'));
    }

    await tester.enterText(find.widgetWithText(TextFormField, 'Usuário *'), user);
    await tester.enterText(find.widgetWithText(TextFormField, 'Senha *'), password);
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await waitFor(tester, find.textContaining('Olá,'));
    expect(find.text('Veículos ativos'), findsOneWidget);

    // Menu em gaveta no celular → Veículos
    await openMenuAndGo(tester, 'Veículos');
    await waitFor(tester, find.text('QWE4F56'));
    await tester.scrollUntilVisible(find.text('QWE4F56'), 300, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('QWE4F56'));
    await waitFor(tester, find.text('Dados do veículo'));

    // Eixo 3 completo: o desvínculo fica bloqueado e a troca é pela substituição.
    final slot311 = find.bySemanticsLabel(RegExp('posição 311: pneu'));
    await tester.scrollUntilVisible(slot311, 300, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(slot311);
    await tester.pumpAndSettle();
    await tester.tap(slot311);
    await waitFor(tester, find.textContaining('precisam ter a mesma quantidade de pneus'));
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Desvincular pneu')).onPressed, isNull);
    await tapVisible(tester, find.widgetWithText(OutlinedButton, 'Substituir pneu'));
    await waitFor(tester, find.textContaining('somente pneus disponíveis dessa medida'));
    await tapVisible(tester, find.widgetWithText(OutlinedButton, 'Voltar'));
    await waitFor(tester, find.widgetWithText(FilledButton, 'Desvincular pneu'));
    await tapVisible(tester, find.widgetWithText(OutlinedButton, 'Fechar'));
    await waitGone(tester, find.byType(BottomSheet));

    // Pneus e ordens de serviço carregam da API.
    await openMenuAndGo(tester, 'Pneus');
    await waitFor(tester, find.text('PN0001'));
    await openMenuAndGo(tester, 'Ordens de serviço');
    await waitFor(tester, find.text('#1'));
  });
}
