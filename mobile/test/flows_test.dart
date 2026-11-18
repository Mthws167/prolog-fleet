import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

Finder slot(String text) => find.bySemanticsLabel(RegExp(text));

void main() {
  setUpAll(setUpLocale);
  late FakeApi api;
  setUp(() => api = FakeApi());

  group('Autenticação', () {
    testWidgets('rota protegida leva ao login e credencial inválida mostra a mensagem da API', (tester) async {
      await pumpApp(tester, api, authenticated: false);
      expect(find.text('Entrar'), findsWidgets);

      await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
      await tester.pumpAndSettle();
      expect(find.text('Informe o usuário'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'Usuário *'), 'admin');
      await tester.enterText(find.widgetWithText(TextFormField, 'Senha *'), 'errada');
      await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
      await tester.pumpAndSettle();
      expect(find.text('Usuário ou senha inválidos'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'Senha *'), 'Senha@123');
      await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
      await tester.pumpAndSettle();
      expect(find.text('Olá, Administrador'), findsOneWidget);
    });
  });

  group('Veículos', () {
    testWidgets('lista veículos e abre o detalhe com o diagrama', (tester) async {
      await pumpApp(tester, api, location: '/veiculos');
      expect(find.text('ABC1D23'), findsOneWidget);
      await tester.tap(find.text('ABC1D23'));
      await tester.pumpAndSettle();
      expect(find.text('Diagrama de pneus'), findsOneWidget);
      expect(slot('posição 111: pneu PN0001'), findsOneWidget);
      expect(slot('posição 121: livre'), findsOneWidget);
    });

    testWidgets('vínculo lista só pneus da medida do eixo', (tester) async {
      await pumpApp(tester, api, location: '/veiculos/1');
      await tester.tap(slot('posição 121: livre'));
      await tester.pumpAndSettle();
      expect(find.textContaining('O eixo 1 usa pneus 295/80 R22.5'), findsOneWidget);
      expect(find.text('PN0002'), findsOneWidget);
      expect(find.text('PN0004'), findsNothing);

      await tester.tap(find.text('PN0002'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Vincular'));
      await tester.pumpAndSettle();
      expect(slot('posição 121: pneu PN0002'), findsOneWidget);
      expect(find.textContaining('Pneu PN0002 vinculado'), findsOneWidget);
    });

    testWidgets('desvínculo que desbalanceia o eixo fica bloqueado e a troca é pela substituição', (tester) async {
      // Eixo 1 completo: PN0001 (111) e PN0002 (121)
      final slots = (api.vehicles.first['positions'] as List).cast<Map<String, dynamic>>();
      slots.firstWhere((s) => (s['position'] as Map)['code'] == '121')['tire'] = api.tires[1]..['status'] = 'IN_USE';
      api.vehicles.first['mountedTires'] = 2;

      await pumpApp(tester, api, location: '/veiculos/1');
      await tester.tap(slot('posição 111: pneu PN0001'));
      await tester.pumpAndSettle();
      expect(find.textContaining('precisam ter a mesma quantidade de pneus'), findsOneWidget);
      final unmount = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Desvincular pneu'));
      expect(unmount.onPressed, isNull);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Substituir pneu'));
      await tester.pumpAndSettle();
      expect(find.text('Substituir pneu PN0001'), findsOneWidget);
      expect(find.text('PN0004'), findsNothing);
      await tester.tap(find.text('PN0003'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Substituir'));
      await tester.pumpAndSettle();
      expect(slot('posição 111: pneu PN0003'), findsOneWidget);
      expect(find.textContaining('substituído por PN0003'), findsOneWidget);
    });

    testWidgets('veículo inexistente mostra "não encontrado" sem tentar de novo', (tester) async {
      await pumpApp(tester, api, location: '/veiculos/999');
      expect(find.text('Veículo não encontrado'), findsOneWidget);
      expect(find.text('Veículo 999 não encontrado'), findsOneWidget);
      expect(find.text('Tentar novamente'), findsNothing);
      await tester.tap(find.text('Ver veículos'));
      await tester.pumpAndSettle();
      expect(find.text('Unidades da frota identificadas pela placa'), findsOneWidget);
    });

    testWidgets('edição mostra o tipo mesmo quando os tipos chegam depois do veículo', (tester) async {
      api.delays['/vehicle-types'] = const Duration(milliseconds: 300);
      await pumpApp(tester, api, location: '/veiculos/1/editar');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Toco (6 pneus)'), findsOneWidget);
      expect(find.text('Desvincule os pneus para alterar o tipo'), findsOneWidget);
    });

    testWidgets('formulário valida no client antes de chamar a API', (tester) async {
      await pumpApp(tester, api, location: '/veiculos/novo');
      await tester.tap(find.widgetWithText(FilledButton, 'Cadastrar veículo'));
      await tester.pumpAndSettle();
      expect(find.text('Placa inválida. Use ABC1234 ou ABC1D23'), findsOneWidget);
      expect(find.text('Informe a marca'), findsOneWidget);
      expect(find.text('Selecione o tipo'), findsOneWidget);
      expect(api.calls.where((c) => c == 'POST /vehicles'), isEmpty);
    });
  });

  group('Ordens de serviço', () {
    testWidgets('resolver os dois itens fecha a OS automaticamente', (tester) async {
      await pumpApp(tester, api, location: '/ordens-servico/7');
      expect(find.text('OS #7'), findsOneWidget);

      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Resolver').first);
      await tester.tap(find.widgetWithText(FilledButton, 'Resolver').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Custo de mão de obra *'), '90');
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.byKey(const ValueKey('estimate'))).data, 'R\$ 90,00');
      await tester.tap(find.widgetWithText(FilledButton, 'Marcar como resolvido'));
      await tester.pumpAndSettle();
      expect(find.text('Item resolvido.'), findsOneWidget);

      // O segundo item abre um formulário novo, sem herdar a mão de obra do anterior.
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Resolver'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Resolver'));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.byKey(const ValueKey('estimate'))).data, 'R\$ 0,00');
      await tester.tap(find.widgetWithText(FilledButton, 'Marcar como resolvido'));
      await tester.pumpAndSettle();
      // O aviso fica no topo da tela (a lista foi rolada até o segundo item).
      await tester.drag(find.text('Custos'), const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(find.textContaining('OS fechada automaticamente'), findsOneWidget);
    });

    testWidgets('OS inexistente mostra "não encontrada" com link para a lista', (tester) async {
      await pumpApp(tester, api, location: '/ordens-servico/999');
      expect(find.text('Ordem de serviço não encontrada'), findsOneWidget);
      expect(find.text('Ver ordens de serviço'), findsOneWidget);
    });
  });

  group('Seletores com busca', () {
    testWidgets('buscar no seletor de veículo da OS não quebra (setState síncrono)', (tester) async {
      await pumpApp(tester, api, location: '/ordens-servico/nova');
      await tester.tap(find.text('Toque para buscar').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'abc');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('ABC1D23'), findsOneWidget);
    });
  });

  group('Seletores com busca (teclado aberto)', () {
    testWidgets('sem resultados e com o teclado aberto, a lista não estoura a altura', (tester) async {
      await pumpApp(tester, api, location: '/ordens-servico/nova', size: const Size(360, 640));
      await tester.tap(find.text('Toque para buscar').first);
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.enterText(find.byType(TextField).last, 'zzz-sem-resultado');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Nenhum resultado'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Cadastros e layout', () {
    testWidgets('diagrama com rodado duplo cabe num celular pequeno (360 px)', (tester) async {
      await pumpApp(tester, api, location: '/veiculos/1', size: const Size(360, 740));
      await tester.scrollUntilVisible(slot('posição 222: livre'), 300, scrollable: find.byType(Scrollable).last);
      expect(tester.takeException(), isNull);
    });

    testWidgets('fornecedor com CNPJ inválido não é enviado', (tester) async {
      await pumpApp(tester, api, location: '/cadastros/fornecedores');
      await tester.tap(find.widgetWithText(FilledButton, 'Novo fornecedor'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Razão social *'), 'Borracharia Teste');
      await tester.enterText(find.widgetWithText(TextFormField, 'CNPJ *'), '12345678000100');
      await tester.pumpAndSettle();
      expect(find.text('12.345.678/0001-00'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
      await tester.pumpAndSettle();
      expect(find.text('CNPJ inválido'), findsOneWidget);
      expect(api.calls.where((c) => c == 'POST /suppliers'), isEmpty);
    });

    testWidgets('no celular o menu vira gaveta e a lista vira cartões', (tester) async {
      await pumpApp(tester, api, location: '/veiculos', size: const Size(390, 844));
      expect(tester.takeException(), isNull);
      expect(find.byTooltip('Abrir menu'), findsOneWidget);
      await tester.tap(find.byTooltip('Abrir menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pneus'));
      await tester.pumpAndSettle();
      expect(find.text('Rastreados individualmente pelo número de fogo'), findsOneWidget);
      expect(find.byTooltip('Fechar menu'), findsNothing);
    });
  });
}
