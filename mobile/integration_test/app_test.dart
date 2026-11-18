import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/e2e.dart';

/// E2E do client Flutter no emulador/aparelho contra a API real (stack Docker), cobrindo todos os
/// caminhos do client React. Cada execução cria os próprios dados (placa, números de fogo e CNPJ únicos).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(setUpE2E);

  final plate = 'FLT$run';
  final shownPlate = 'FLT-$run';
  final tireA = 'F${run}A', tireB = 'F${run}B', tireC = 'F${run}C', tire275 = 'F${run}D', tireDiscard = 'F${run}E';

  testWidgets('1. Autenticação, navegação, painel e páginas inexistentes', (tester) async {
    final files = FakeFiles();
    final app = await startApp(tester, files);

    step('sessão anterior encerrada para começar do login');
    await waitFor(tester, find.textContaining(RegExp(r'^(Entrar|Olá,)')));
    if (find.text('Entrar').evaluate().isEmpty) {
      await menu(tester, 'Painel');
      await tester.tap(find.byTooltip('Sair'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 700));
      if (find.byType(Drawer).evaluate().isNotEmpty) {
        await tester.tap(find.byTooltip('Sair'));
      }
      await waitFor(tester, find.text('Entrar'));
    }

    step('rota protegida leva ao login');
    go(app, '/veiculos');
    await waitFor(tester, find.text('Use suas credenciais para acessar o painel.'));

    step('validação no client e credencial inválida');
    await button(tester, 'Entrar');
    expect(find.text('Informe o usuário'), findsOneWidget);
    expect(find.text('Informe a senha'), findsOneWidget);
    await enter(tester, 'Usuário *', e2eUser);
    await enter(tester, 'Senha *', 'senha-errada');
    await button(tester, 'Entrar');
    await waitFor(tester, find.text('Usuário ou senha inválidos'));

    step('login volta para a rota pedida (/veiculos)');
    await enter(tester, 'Senha *', e2ePassword);
    await button(tester, 'Entrar');
    await waitFor(tester, find.text('Unidades da frota identificadas pela placa'));

    step('painel com indicadores e atalhos filtrados');
    await menu(tester, 'Painel');
    await waitFor(tester, find.text('Veículos ativos'));
    expect(find.text('Pneus disponíveis'), findsOneWidget);
    await tapOn(tester, find.text('Pneus em análise'));
    await waitFor(tester, find.text('Rastreados individualmente pelo número de fogo'));
    expect(find.text('Em análise'), findsWidgets);

    step('menu em gaveta navega por todas as áreas');
    for (final (item, subtitle) in [
      ('Ordens de serviço', 'Ordens de serviço avulsas abertas para manutenção dos veículos'),
      ('Produtos', 'Estoque utilizado na resolução das ordens de serviço'),
      ('Fornecedores', 'Empresas que executam ordens de serviço externas'),
      ('Colaboradores', 'Responsáveis pelas ordens de serviço internas'),
      ('Veículos', 'Unidades da frota identificadas pela placa'),
    ]) {
      await menu(tester, item);
      await waitFor(tester, find.text(subtitle));
    }

    step('registros e rotas inexistentes');
    go(app, '/veiculos/999999');
    await waitFor(tester, find.text('Veículo não encontrado'));
    expect(find.text('Veículo 999999 não encontrado'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsNothing);
    go(app, '/pneus/999999');
    await waitFor(tester, find.text('Pneu não encontrado'));
    go(app, '/ordens-servico/999999');
    await waitFor(tester, find.text('Ordem de serviço não encontrada'));
    go(app, '/rota-que-nao-existe');
    await waitFor(tester, find.text('Página não encontrada'));
  });

  testWidgets('2. Cadastros de apoio: fornecedor (CNPJ), produto e colaborador', (tester) async {
    final files = FakeFiles();
    await startApp(tester, files);
    await ensureLoggedIn(tester);
    final cnpj = cnpjFor(run * 7919);

    step('fornecedor: CNPJ inválido é barrado no client');
    await menu(tester, 'Fornecedores');
    await button(tester, 'Novo fornecedor');
    await enter(tester, 'Razão social *', 'Borracharia E2E $run Ltda');
    await enter(tester, 'CNPJ *', '12345678000100');
    expect(find.text('12.345.678/0001-00'), findsOneWidget);
    await button(tester, 'Salvar');
    expect(find.text('CNPJ inválido'), findsOneWidget);

    step('fornecedor: CNPJ válido é cadastrado e aparece na busca');
    await enter(tester, 'CNPJ *', cnpj);
    await button(tester, 'Salvar');
    await expectToast(tester, 'Fornecedor cadastrado.');
    await enter(tester, 'Buscar', 'E2E $run');
    await revealData(tester, find.text('Borracharia E2E $run Ltda'));

    step('fornecedor: CNPJ duplicado é recusado pela API');
    await button(tester, 'Novo fornecedor');
    await enter(tester, 'Razão social *', 'Outra $run');
    await enter(tester, 'CNPJ *', cnpj);
    await button(tester, 'Salvar');
    await waitFor(tester, find.textContaining('CNPJ'));
    await tester.tap(find.text('Cancelar').last);
    await settle(tester);

    step('produto: validação e cadastro');
    await menu(tester, 'Produtos');
    await button(tester, 'Novo produto');
    await button(tester, 'Salvar');
    expect(find.text('Informe o nome'), findsOneWidget);
    expect(find.text('Selecione a unidade'), findsOneWidget);
    await enter(tester, 'Nome *', 'Lâmpada E2E $run');
    await choose(tester, 'Unidade *', 'Unidade');
    await enter(tester, 'Custo unitário *', '35,567');
    await enter(tester, 'Quantidade em estoque *', '2');
    await button(tester, 'Salvar');
    expect(find.text('Use no máximo duas casas decimais'), findsOneWidget);
    await enter(tester, 'Custo unitário *', '35,50');
    await button(tester, 'Salvar');
    await expectToast(tester, 'Produto cadastrado.');
    await enter(tester, 'Buscar', 'lampada e2e $run');
    await revealData(tester, find.text('Lâmpada E2E $run'));

    step('colaborador: cadastro e filtro por função');
    await menu(tester, 'Colaboradores');
    await button(tester, 'Novo colaborador');
    await enter(tester, 'Nome *', 'Mecânico E2E $run');
    await choose(tester, 'Função *', 'Borracheiro');
    await button(tester, 'Salvar');
    await expectToast(tester, 'Colaborador cadastrado.');
    await choose(tester, 'Função', 'Borracheiro');
    await enter(tester, 'Buscar', 'E2E $run');
    await revealData(tester, find.text('Mecânico E2E $run'));
  });

  testWidgets('3. Pneus: cadastro, conflito, pressão, movimentação e descarte', (tester) async {
    final files = FakeFiles();
    await startApp(tester, files);
    await ensureLoggedIn(tester);

    Future<void> createTire(String fire, {int width = 295, String rim = '22,5', String? current}) async {
      await menu(tester, 'Pneus');
      await button(tester, 'Novo pneu');
      await enter(tester, 'Número de fogo *', fire);
      await enter(tester, 'Marca *', 'Michelin');
      await enter(tester, 'Largura *', '$width');
      await enter(tester, 'Altura (perfil) *', '80');
      await enter(tester, 'Aro *', rim);
      await enter(tester, 'Custo de aquisição *', '2890');
      await enter(tester, 'Pressão recomendada *', '110');
      if (current != null) await enter(tester, 'Pressão atual (opcional)', current);
      await button(tester, 'Cadastrar pneu');
      await expectToast(tester, 'Pneu cadastrado.');
      await waitFor(tester, find.text('Dados do pneu'));
    }

    step('validações do formulário de pneu');
    await menu(tester, 'Pneus');
    await button(tester, 'Novo pneu');
    await enter(tester, 'Número de fogo *', 'pn 1');
    await enter(tester, 'Largura *', '50');
    await enter(tester, 'Aro *', '22,55');
    await enter(tester, 'Pressão recomendada *', '0');
    await button(tester, 'Cadastrar pneu');
    expect(find.text('Use apenas letras, números e hífen'), findsOneWidget);
    expect(find.text('Mínimo 100 mm'), findsOneWidget);
    expect(find.text('Use no máximo uma casa decimal'), findsOneWidget);
    expect(find.text('Deve ser maior que zero'), findsOneWidget);

    step('cadastro de cinco pneus desta execução (um de 275/80)');
    await createTire(tireA, current: '104');
    expect(find.text('Disponível'), findsWidgets);
    await createTire(tireB);
    await createTire(tireC);
    await createTire(tire275, width: 275);
    await createTire(tireDiscard);

    step('número de fogo duplicado é recusado pela API');
    await menu(tester, 'Pneus');
    await button(tester, 'Novo pneu');
    for (final (label, value) in [
      ('Número de fogo *', tireA),
      ('Marca *', 'Pirelli'),
      ('Largura *', '295'),
      ('Altura (perfil) *', '80'),
      ('Aro *', '22,5'),
      ('Custo de aquisição *', '100'),
      ('Pressão recomendada *', '110'),
    ]) {
      await enter(tester, label, value);
    }
    await button(tester, 'Cadastrar pneu');
    await waitFor(tester, find.textContaining(tireA));
    await waitFor(tester, find.textContaining('número de fogo'));

    step('lista com busca e filtro de status');
    await menu(tester, 'Pneus');
    await enter(tester, 'Buscar', tireDiscard.toLowerCase());
    await revealData(tester, listItem(tireDiscard));
    await tapOn(tester, listItem(tireDiscard));
    await waitFor(tester, find.text('Dados do pneu'));

    step('pressão: faixa validada e medição registrada');
    await button(tester, 'Registrar pressão');
    await enter(tester, 'Pressão medida *', '250');
    await button(tester, 'Registrar');
    expect(find.text('Máximo 200 PSI'), findsOneWidget);
    await enter(tester, 'Pressão medida *', '107,5');
    await button(tester, 'Registrar');
    await expectToast(tester, 'Pressão registrada.');
    await waitFor(tester, find.text('107,5 PSI'));

    step('movimentação: análise e descarte (estado final, sem ações)');
    await button(tester, 'Movimentar');
    await choose(tester, 'Nova situação', 'Em análise (recapadora)');
    await button(tester, 'Confirmar');
    await expectToast(tester, 'Em análise');
    await button(tester, 'Movimentar');
    await choose(tester, 'Nova situação', 'Descartado (definitivo)');
    expect(find.text('O descarte é definitivo: o pneu não poderá mais ser alterado.'), findsOneWidget);
    await button(tester, 'Confirmar');
    await expectToast(tester, 'Descartado');
    await waitGone(tester, buttonFinder('Movimentar'));
    expect(buttonFinder('Editar'), findsNothing);
    expect(buttonFinder('Registrar pressão'), findsNothing);
  });

  testWidgets('4. Veículos: cadastro, regras do diagrama, substituição, fotos e edição', (tester) async {
    final files = FakeFiles();
    await startApp(tester, files);
    await ensureLoggedIn(tester);

    step('validações do formulário de veículo');
    await menu(tester, 'Veículos');
    await button(tester, 'Novo veículo');
    await button(tester, 'Cadastrar veículo');
    expect(find.text('Placa inválida. Use ABC1234 ou ABC1D23'), findsOneWidget);
    expect(find.text('Informe a marca'), findsOneWidget);
    expect(find.text('Selecione o tipo'), findsOneWidget);

    step('cadastro de um Truck sem pneus');
    await enter(tester, 'Placa *', plate.toLowerCase());
    await enter(tester, 'Marca *', 'Volvo');
    await enter(tester, 'Modelo *', 'FH 540 E2E');
    await choose(tester, 'Tipo *', 'Truck (10 pneus)');
    expect(find.text('Diagrama com 10 posições'), findsOneWidget);
    await enter(tester, 'Ano de fabricação *', '2024');
    await enter(tester, 'Ano modelo *', '2026');
    await enter(tester, 'Quilometragem *', '1000');
    await button(tester, 'Cadastrar veículo');
    expect(find.text('Deve ser o ano de fabricação ou o seguinte'), findsOneWidget);
    await enter(tester, 'Ano modelo *', '2025');
    await button(tester, 'Cadastrar veículo');
    await expectToast(tester, 'Veículo cadastrado.');
    await waitFor(tester, find.text(shownPlate));
    expect(find.text('0 de 10'), findsOneWidget);

    step('placa duplicada é recusada pela API');
    await menu(tester, 'Veículos');
    await button(tester, 'Novo veículo');
    await enter(tester, 'Placa *', plate);
    await enter(tester, 'Marca *', 'Volvo');
    await enter(tester, 'Modelo *', 'Duplicado');
    await choose(tester, 'Tipo *', 'Van (4 pneus)');
    await enter(tester, 'Ano de fabricação *', '2024');
    await enter(tester, 'Ano modelo *', '2024');
    await enter(tester, 'Quilometragem *', '1');
    await button(tester, 'Cadastrar veículo');
    await waitFor(tester, find.textContaining('Já existe um veículo com a placa'));

    step('lista: busca pela placa e filtro de status');
    await menu(tester, 'Veículos');
    await choose(tester, 'Status', 'Inativo');
    await revealData(tester, find.text('OLD-1234'));
    await choose(tester, 'Status', 'Todos');
    await enter(tester, 'Buscar', plate);
    await revealData(tester, listItem(shownPlate));
    expect(find.text('OLD-1234'), findsNothing);
    await tapOn(tester, listItem(shownPlate));
    await waitFor(tester, find.text('Dados do veículo'));

    Future<void> mount(String code, String fire, {String? expectedAxleText}) async {
      await tapOn(tester, find.bySemanticsLabel(RegExp('posição $code: livre')));
      await waitFor(tester, find.text('Vincular pneu na posição $code'));
      if (expectedAxleText != null) expect(find.textContaining(expectedAxleText), findsOneWidget);
      await enter(tester, 'Buscar pneu', fire);
      await waitFor(tester, tireRow(fire));
      await tapOn(tester, tireRow(fire));
      await button(tester, 'Vincular');
      await expectToast(tester, 'Pneu $fire vinculado na posição $code.');
      await waitFor(tester, find.bySemanticsLabel(RegExp('posição $code: pneu $fire')));
    }

    step('vínculo: primeiro pneu do eixo 1 aceita qualquer medida disponível');
    await mount('111', tireA, expectedAxleText: 'Somente pneus disponíveis em estoque');

    step('vínculo: eixo com medida definida não oferece pneu de outra medida');
    await tapOn(tester, find.bySemanticsLabel(RegExp('posição 121: livre')));
    await waitFor(tester, find.textContaining('O eixo 1 usa pneus 295/80 R22.5'));
    await enter(tester, 'Buscar pneu', tire275);
    await waitFor(tester, find.text('Nenhum pneu 295/80 R22.5 disponível'));
    await enter(tester, 'Buscar pneu', tireB);
    await waitFor(tester, tireRow(tireB));
    await tapOn(tester, tireRow(tireB));
    await button(tester, 'Vincular');
    await expectToast(tester, 'Pneu $tireB vinculado na posição 121.');

    step('regra dos lados do eixo: desvínculo bloqueado no eixo completo');
    await tapOn(tester, find.bySemanticsLabel(RegExp('posição 111: pneu $tireA')));
    await waitFor(tester, find.textContaining('precisam ter a mesma quantidade de pneus'));
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Desvincular pneu')).onPressed, isNull);

    step('substituição: troca o pneu na mesma posição e envia o antigo para análise');
    await button(tester, 'Substituir pneu');
    await waitFor(tester, find.text('Substituir pneu $tireA'));
    await choose(tester, 'Destino do pneu $tireA', 'Enviar para análise (recapadora)');
    await enter(tester, 'Buscar pneu', tireC);
    await waitFor(tester, tireRow(tireC));
    await tapOn(tester, tireRow(tireC));
    await button(tester, 'Substituir');
    await expectToast(tester, 'substituído por $tireC');
    await waitFor(tester, find.bySemanticsLabel(RegExp('posição 111: pneu $tireC')));

    step('eixo vazio aceita outra medida; único pneu do eixo pode ser desvinculado');
    await mount('211', tire275, expectedAxleText: 'Somente pneus disponíveis em estoque');
    await tapOn(tester, find.bySemanticsLabel(RegExp('posição 211: pneu $tire275')));
    await waitFor(tester, find.text('Posição 211'));
    expect(find.textContaining('precisam ter a mesma quantidade'), findsNothing);
    await button(tester, 'Desvincular pneu');
    await expectToast(tester, 'Pneu $tire275 desvinculado da posição 211.');
    await waitFor(tester, find.bySemanticsLabel(RegExp('posição 211: livre')));
    await reveal(tester, find.text('Dados do veículo'));
    expect(find.text('2 de 10'), findsOneWidget);

    step('fotos: arquivo falso recusado pela API, PNG real aceito');
    files.next.add((bytes: fakePngBytes, name: 'falso.png'));
    await tapOn(tester, buttonFinder('Adicionar foto'));
    await expectToast(tester, 'Tipo de arquivo');
    files.next.add((bytes: pngBytes, name: 'frente.png'));
    await tapOn(tester, buttonFinder('Adicionar foto'));
    await expectToast(tester, 'Foto enviada.');
    await waitFor(tester, find.text('1 foto(s)'));
    files.next.add((bytes: pngBytes, name: 'documento.gif'));
    await tapOn(tester, buttonFinder('Adicionar foto'));
    await expectToast(tester, 'Tipo de arquivo não permitido');

    step('edição: km não diminui e tipo fica travado com pneus aplicados');
    await reveal(tester, buttonFinder('Editar'));
    await button(tester, 'Editar');
    await waitFor(tester, find.text('Editar veículo'));
    expect(find.text('Desvincule os pneus para alterar o tipo'), findsOneWidget);
    expect(find.text('Truck (10 pneus)'), findsOneWidget);
    await enter(tester, 'Quilometragem *', '900');
    await button(tester, 'Salvar alterações');
    expect(find.textContaining('Não pode ser menor que a atual'), findsOneWidget);
    await enter(tester, 'Quilometragem *', '1500');
    await enter(tester, 'Modelo *', 'FH 540 E2E Editado');
    await button(tester, 'Salvar alterações');
    await expectToast(tester, 'Veículo atualizado.');
    await waitFor(tester, find.text('FH 540 E2E Editado'));

    step('histórico do pneu substituído');
    await menu(tester, 'Pneus');
    await enter(tester, 'Buscar', tireA);
    await revealData(tester, listItem(tireA));
    await tapOn(tester, listItem(tireA));
    await waitFor(tester, find.text('Dados do pneu'));
    expect(find.text('Em análise'), findsWidgets);
    await reveal(tester, find.text('Histórico de aplicações'));
    await reveal(tester, find.text(shownPlate));
  });

  testWidgets('5. Ordens de serviço: abertura, itens, resolução com estoque, fechamento e anexos', (tester) async {
    final files = FakeFiles();
    await startApp(tester, files);
    await ensureLoggedIn(tester);

    step('produto com estoque pequeno para a resolução');
    await menu(tester, 'Produtos');
    await button(tester, 'Novo produto');
    await enter(tester, 'Nome *', 'Filtro E2E $run');
    await choose(tester, 'Unidade *', 'Unidade');
    await enter(tester, 'Custo unitário *', '50');
    await enter(tester, 'Quantidade em estoque *', '3');
    await button(tester, 'Salvar');
    await expectToast(tester, 'Produto cadastrado.');

    step('OS externa exige fornecedor');
    await menu(tester, 'Ordens de serviço');
    await button(tester, 'Abrir OS');
    await waitFor(tester, find.text('Abrir ordem de serviço'));
    await pick(tester, 'Veículo *', plate, shownPlate);
    await tapOn(tester, find.text('Externa (fornecedor)'));
    await button(tester, 'Abrir OS');
    expect(find.text('Selecione o fornecedor'), findsOneWidget);
    expect(find.text('Descreva o problema'), findsOneWidget);

    step('OS interna: km não pode ser menor que a do veículo');
    await tapOn(tester, find.text('Interna (pátio)'));
    await pick(tester, 'Responsável *', 'Mecânico E2E $run', 'Mecânico E2E $run');
    final km = valueOf(tester, 'Quilometragem na abertura *');
    await enter(tester, 'Quilometragem na abertura *', '10');
    await button(tester, 'Abrir OS');
    expect(find.textContaining('Não pode ser menor que a atual'), findsOneWidget);
    await enter(tester, 'Quilometragem na abertura *', '${int.parse(km) + 100}');

    step('três itens e abertura');
    await enter(tester, 'Item 1 *', 'Farol queimado E2E');
    await button(tester, 'Adicionar item');
    await enter(tester, 'Item 2 *', 'Freio chiando E2E');
    await button(tester, 'Abrir OS');
    await waitFor(tester, find.textContaining(RegExp(r'^OS #\d+$')));
    await revealData(tester, find.text('2 pendente(s) de 2'));

    step('adicionar item com a OS aberta');
    await button(tester, 'Adicionar item');
    await enter(tester, 'Descrição *', 'Retrovisor trincado E2E');
    await choose(tester, 'Prioridade', 'Alta');
    await button(tester, 'Adicionar');
    await expectToast(tester, 'Item adicionado.');
    await revealData(tester, find.text('3 pendente(s) de 3'));

    step('resolver item 1: serviço, produto acima do estoque é barrado, prévia de custo');
    await tapOn(tester, buttonFinder('Resolver').first);
    await waitFor(tester, find.text('Resolver item'));
    await button(tester, 'Serviço');
    await choose(tester, 'Serviço *', 'Troca de óleo');
    await enter(tester, 'Custo *', '100');
    await button(tester, 'Produto');
    await pick(tester, 'Produto *', 'Filtro E2E $run', 'Filtro E2E $run');
    await enter(tester, 'Quantidade *', '5');
    await enter(tester, 'Custo de mão de obra *', '40');
    await button(tester, 'Marcar como resolvido');
    expect(find.text('Estoque disponível: 3'), findsOneWidget);
    await enter(tester, 'Quantidade *', '2');
    await reveal(tester, find.byKey(const ValueKey('estimate')));
    expect(tester.widget<Text>(find.byKey(const ValueKey('estimate'))).data, 'R\$ 240,00');
    await button(tester, 'Marcar como resolvido');
    await expectToast(tester, 'Item resolvido.');
    await revealData(tester, find.text('2 pendente(s) de 3'));

    step('resolver itens 2 e 3: formulário novo a cada item e fechamento automático');
    for (var i = 0; i < 2; i++) {
      await tapOn(tester, buttonFinder('Resolver').first);
      await waitFor(tester, find.text('Resolver item'));
      expect(find.text('Nenhum serviço adicionado'), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const ValueKey('estimate'))).data, 'R\$ 0,00');
      await enter(tester, 'Custo de mão de obra *', '30');
      await button(tester, 'Marcar como resolvido');
      await expectToast(tester, 'Item resolvido.');
      await waitGone(tester, find.text('Resolver item'));
    }
    await reveal(tester, find.textContaining('OS fechada automaticamente'));
    expect(buttonFinder('Adicionar item'), findsNothing);
    await reveal(tester, find.text('R\$ 300,00'));

    step('anexo depois do fechamento e download');
    files.next.add((bytes: pdfBytes, name: 'comprovante-e2e.pdf'));
    await tapOn(tester, buttonFinder('Enviar anexo'));
    await expectToast(tester, 'Anexo enviado.');
    await waitFor(tester, find.text('comprovante-e2e.pdf'));
    await tapOn(tester, buttonFinder('Baixar'));
    await expectToast(tester, 'Arquivo comprovante-e2e.pdf salvo.');
    expect(files.saved.single, startsWith('comprovante-e2e.pdf:'));

    step('estoque baixado e km do veículo atualizada');
    await menu(tester, 'Produtos');
    await enter(tester, 'Buscar', 'Filtro E2E $run');
    await revealData(tester, find.text('1 un'));
    await menu(tester, 'Ordens de serviço');
    await choose(tester, 'Status', 'Fechada');
    await revealData(tester, find.textContaining(shownPlate));
  });
}
