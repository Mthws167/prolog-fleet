import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/router.dart';
import 'core/providers.dart';
import 'design_system/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Na Web, URLs sem '#' (/veiculos/2), como no client React; o nginx devolve o index.html em qualquer rota.
  usePathUrlStrategy();
  await initializeDateFormatting('pt_BR');
  runApp(const ProviderScope(retry: retryPolicy, child: PrologFleetApp()));
}

class PrologFleetApp extends ConsumerWidget {
  const PrologFleetApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Prolog Frota',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: ref.watch(routerProvider),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
