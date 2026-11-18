import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:prolog_fleet/app/router.dart';
import 'package:prolog_fleet/core/providers.dart';
import 'package:prolog_fleet/design_system/file_upload.dart';
import 'package:prolog_fleet/main.dart';

/// Credenciais locais de avaliação (as mesmas do docker-compose); em outro ambiente, use --dart-define.
const e2eUser = String.fromEnvironment('E2E_USER', defaultValue: 'admin');
const e2ePassword = String.fromEnvironment('E2E_PASSWORD', defaultValue: 'Prolog@2026');

/// Identificador desta execução: placas, números de fogo e CNPJ únicos, para repetir o E2E sem conflito.
final run = DateTime.now().millisecondsSinceEpoch.remainder(9000) + 1000;

/// Substitui o seletor de arquivos nativo (que um teste não consegue operar) e guarda os downloads.
class FakeFiles implements FileGateway {
  final List<PickedFile> next = [];
  final List<String> saved = [];

  @override
  Future<PickedFile?> pick(List<String> extensions) async => next.isEmpty ? null : next.removeAt(0);

  @override
  Future<void> save(Uint8List bytes, String fileName) async => saved.add('$fileName:${bytes.length}');
}

final pngBytes = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');
final pdfBytes = Uint8List.fromList(utf8.encode('%PDF-1.4\n1 0 obj<<>>endobj\ntrailer<<>>\n%%EOF'));
final fakePngBytes = Uint8List.fromList(utf8.encode('isto não é uma imagem'));

Future<void> setUpE2E() => initializeDateFormatting('pt_BR');

Future<ProviderContainer> startApp(WidgetTester tester, FakeFiles files) async {
  final container = ProviderContainer(retry: retryPolicy, overrides: [fileGatewayProvider.overrideWithValue(files)]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const PrologFleetApp()));
  await tester.pump(const Duration(seconds: 1));
  return container;
}

void step(String name) => debugPrint('▶ $name');

Future<void> waitFor(WidgetTester tester, Finder finder, {Duration timeout = const Duration(seconds: 20)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty) return;
  }
  final visible = find.byType(Text).evaluate().map((e) => (e.widget as Text).data).whereType<String>().take(40).join(' | ');
  throw TestFailure('Não apareceu a tempo: $finder\nNa tela: $visible');
}

Future<void> waitGone(WidgetTester tester, Finder finder, {Duration timeout = const Duration(seconds: 15)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end) && finder.evaluate().isNotEmpty) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  await settle(tester);
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

/// Rola a tela (ou o modal aberto) até o elemento existir e ficar visível. Listas longas no celular só
/// constroem o que está perto da área visível.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  // Ponto de arraste dentro da área visível acima do teclado (se ele estiver aberto).
  await waitStableLayout(tester);
  final size = tester.view.physicalSize / tester.view.devicePixelRatio;
  final visibleHeight = size.height - tester.view.viewInsets.bottom / tester.view.devicePixelRatio;
  final center = Offset(size.width / 2, visibleHeight * .55);
  final distance = (visibleHeight * .35).clamp(80.0, 260.0);
  for (var i = 0; i < 12 && finder.evaluate().isEmpty; i++) {
    await tester.dragFrom(center, Offset(0, -distance));
    await settle(tester);
  }
  for (var i = 0; i < 24 && finder.evaluate().isEmpty; i++) {
    await tester.dragFrom(center, Offset(0, distance));
    await settle(tester);
  }
  if (finder.evaluate().isEmpty) {
    final visible = find.byType(Text).evaluate().map((e) => (e.widget as Text).data).whereType<String>().take(40).join(' | ');
    throw TestFailure('Não encontrado ao rolar: $finder\nNa tela: $visible');
  }
  await tester.ensureVisible(finder.first);
  await settle(tester);
}

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await waitStableLayout(tester);
  await reveal(tester, finder);
  await tester.tap(finder.first);
  await settle(tester);
}

/// Campo pelo rótulo exibido (o "*" de obrigatório faz parte do rótulo).
Finder field(String label) => find.byWidgetPredicate((w) => w is InputDecorator && w.decoration.labelText == label);

Future<void> enter(WidgetTester tester, String label, String text) async {
  final input = find.descendant(of: field(label), matching: find.byType(EditableText));
  await reveal(tester, input);
  // Foca o campo e espera o teclado assentar antes de digitar (no aparelho, a conexão com o teclado
  // é assíncrona; digitar sem foco estável não chega ao campo).
  await tester.showKeyboard(input.first);
  await waitStableLayout(tester);
  await tester.enterText(input.first, text);
  await settle(tester);
}

/// No aparelho, o teclado abre e fecha de forma assíncrona (o sistema anima as margens da tela): espera
/// a margem inferior parar de mudar antes de tocar em algo, senão o toque cai no lugar errado.
Future<void> waitStableLayout(WidgetTester tester) async {
  var last = -1.0;
  var stable = 0;
  for (var i = 0; i < 40 && stable < 3; i++) {
    await tester.pump(const Duration(milliseconds: 150));
    final inset = tester.view.viewInsets.bottom;
    stable = inset == last ? stable + 1 : 0;
    last = inset;
  }
  await settle(tester);
}

String valueOf(WidgetTester tester, String label) =>
    tester.widget<EditableText>(find.descendant(of: field(label), matching: find.byType(EditableText)).first).controller.text;

/// Escolhe uma opção num campo de seleção (lista suspensa): só toca na opção depois que o menu abriu
/// (o texto da opção passa a aparecer mais uma vez, dentro do menu).
Future<void> choose(WidgetTester tester, String label, String option) async {
  await reveal(tester, field(label));
  final before = find.text(option).evaluate().length;
  for (var attempt = 0; attempt < 3 && find.text(option).evaluate().length <= before; attempt++) {
    await tester.tap(field(label).first);
    await settle(tester);
  }
  if (find.text(option).evaluate().length <= before) throw TestFailure('Menu de "$label" não abriu com a opção "$option"');
  await tester.tap(find.text(option).last);
  await settle(tester);
}

/// Item de uma lista (cartão), e não o campo de busca que também contém o texto digitado.
Finder listItem(String text) => find.descendant(of: find.byType(Card), matching: find.text(text));

/// Linha da lista de pneus do modal (o campo de busca também contém o número de fogo digitado).
Finder tireRow(String fire) => find.descendant(of: find.byType(RadioListTile<int>), matching: find.text(fire));

/// Espera dados de uma lista chegarem e rola até o item (no celular a lista fica abaixo dos filtros).
Future<void> revealData(WidgetTester tester, Finder finder, {Duration timeout = const Duration(seconds: 20)}) async {
  final end = DateTime.now().add(timeout);
  while (true) {
    try {
      await reveal(tester, finder);
      return;
    } on TestFailure {
      if (DateTime.now().isAfter(end)) rethrow;
      await tester.pump(const Duration(seconds: 1));
    }
  }
}

/// Escolhe um registro num seletor com busca no servidor (equivalente ao Combobox do React).
Future<void> pick(WidgetTester tester, String label, String search, String itemText) async {
  await tapOn(tester, field(label));
  await waitFor(tester, find.byType(ListTile));
  await tester.enterText(find.byType(TextField).last, search);
  await tester.pump(const Duration(milliseconds: 600));
  final item = find.descendant(of: find.byType(ListTile), matching: find.textContaining(itemText));
  await waitFor(tester, item);
  await tester.tap(item.first);
  await settle(tester);
}

/// Botão pelo texto (FilledButton, OutlinedButton, TextButton e variantes com ícone).
Finder buttonFinder(String label) => find.ancestor(of: find.text(label), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));

Future<void> button(WidgetTester tester, String label) => tapOn(tester, buttonFinder(label));

Future<void> expectToast(WidgetTester tester, Pattern text) => waitFor(tester, find.descendant(of: find.byType(SnackBar), matching: find.textContaining(text)));

/// No aparelho, um toque durante a transição de rota pode não chegar ao botão: tenta até a gaveta abrir.
Future<void> menu(WidgetTester tester, String item) async {
  for (var attempt = 0; attempt < 6 && find.byType(Drawer).evaluate().isEmpty; attempt++) {
    await settle(tester);
    await tester.tap(find.byTooltip('Abrir menu'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 700));
  }
  await settle(tester);
  await tester.tap(find.descendant(of: find.byType(Drawer), matching: find.text(item)));
  await settle(tester);
}

void go(ProviderContainer container, String location) => container.read(routerProvider).go(location);

Future<void> ensureLoggedIn(WidgetTester tester) async {
  await waitFor(tester, find.textContaining(RegExp(r'^(Entrar|Olá,)')));
  if (find.text('Entrar').evaluate().isNotEmpty) {
    await enter(tester, 'Usuário *', e2eUser);
    await enter(tester, 'Senha *', e2ePassword);
    await button(tester, 'Entrar');
  }
  await waitFor(tester, find.textContaining('Olá,'));
}

/// CNPJ válido gerado para esta execução.
String cnpjFor(int seed) {
  final base = '${seed.toString().padLeft(8, '0').substring(0, 8)}0001';
  int digit(String s, List<int> w) {
    var sum = 0;
    for (var i = 0; i < w.length; i++) {
      sum += int.parse(s[i]) * w[i];
    }
    final r = sum % 11;
    return r < 2 ? 0 : 11 - r;
  }

  final d1 = digit(base, [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]);
  final d2 = digit('$base$d1', [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]);
  return '$base$d1$d2';
}
