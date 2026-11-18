import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:prolog_fleet/app/router.dart';
import 'package:prolog_fleet/core/api/api_client.dart';
import 'package:prolog_fleet/core/api/endpoints.dart';
import 'package:prolog_fleet/core/providers.dart';
import 'package:prolog_fleet/core/session.dart';
import 'package:prolog_fleet/main.dart';

import 'fake_api.dart';

class MemorySessionStorage implements SessionStorage {
  MemorySessionStorage([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async => this.value = value;

  @override
  Future<void> clear() async => value = null;
}

String authenticatedSession() => jsonEncode({
      'token': 'token-123',
      'expiresAt': DateTime.now().add(const Duration(hours: 8)).toUtc().toIso8601String(),
      'user': {'id': 1, 'username': 'admin', 'name': 'Administrador', 'role': 'ADMIN'},
    });

Future<void> setUpLocale() => initializeDateFormatting('pt_BR');

/// Sobe o app inteiro com a API em memória, já autenticado (ou não) e na rota pedida.
Future<ProviderContainer> pumpApp(WidgetTester tester, FakeApi api, {String location = '/', bool authenticated = true, Size size = const Size(1280, 900)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    retry: retryPolicy,
    overrides: [
      sessionStorageProvider.overrideWithValue(MemorySessionStorage(authenticated ? authenticatedSession() : null)),
      apiProvider.overrideWith(
        (ref) => FleetApi(
          createDio(
            baseUrl: 'http://test/api/v1',
            token: () => ref.read(sessionProvider).session?.token,
            onUnauthorized: () => ref.read(sessionProvider.notifier).expire(),
            adapter: api,
          ),
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const PrologFleetApp()));
  await tester.pumpAndSettle();
  if (location != '/') {
    container.read(routerProvider).go(location);
    await tester.pumpAndSettle();
  }
  return container;
}

GoRouter router(ProviderContainer c) => c.read(routerProvider);
