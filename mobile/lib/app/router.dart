import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/session.dart';
import '../features/auth/login_screen.dart';
import '../features/catalog/catalog_screens.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/service_orders/service_order_create_screen.dart';
import '../features/service_orders/service_order_details_screen.dart';
import '../features/service_orders/service_orders_list_screen.dart';
import '../features/tires/tire_details_screen.dart';
import '../features/tires/tire_form_screen.dart';
import '../features/tires/tires_list_screen.dart';
import '../features/vehicles/vehicle_details_screen.dart';
import '../features/vehicles/vehicle_form_screen.dart';
import '../features/vehicles/vehicles_list_screen.dart';
import 'app_shell.dart';
import 'not_found_screen.dart';

/// Rotas iguais às do client React (os filtros das listas ficam na URL, também na Web).
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  int idOf(GoRouterState s) => int.tryParse(s.pathParameters['id'] ?? '') ?? -1;

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final location = state.matchedLocation;
      // Enquanto a sessão salva é lida, a rota pedida fica guardada (link direto para /veiculos/2 etc.).
      if (!session.restored) {
        return location == '/carregando' ? null : '/carregando?from=${Uri.encodeComponent(state.uri.toString())}';
      }
      final from = state.uri.queryParameters['from'];
      if (location == '/carregando') {
        final target = from ?? '/';
        if (session.isAuthenticated) return target;
        return target == '/' ? '/login' : '/login?from=${Uri.encodeComponent(target)}';
      }
      final atLogin = location == '/login';
      if (!session.isAuthenticated) {
        if (atLogin) return null;
        final current = state.uri.toString();
        return current == '/' ? '/login' : '/login?from=${Uri.encodeComponent(current)}';
      }
      if (atLogin) return from ?? '/';
      return null;
    },
    errorBuilder: (context, state) => const AppShell(child: NotFoundScreen()),
    routes: [
      GoRoute(path: '/carregando', builder: (context, state) => const Scaffold(body: Center(child: CircularProgressIndicator()))),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/', builder: (context, state) => const DashboardScreen()),
          GoRoute(path: '/veiculos', builder: (context, state) => VehiclesListScreen(params: state.uri.queryParameters)),
          GoRoute(path: '/veiculos/novo', builder: (context, state) => const VehicleFormScreen()),
          GoRoute(path: '/veiculos/:id', builder: (context, state) => VehicleDetailsScreen(id: idOf(state))),
          GoRoute(path: '/veiculos/:id/editar', builder: (context, state) => VehicleFormScreen(id: idOf(state))),
          GoRoute(path: '/pneus', builder: (context, state) => TiresListScreen(params: state.uri.queryParameters)),
          GoRoute(path: '/pneus/novo', builder: (context, state) => const TireFormScreen()),
          GoRoute(path: '/pneus/:id', builder: (context, state) => TireDetailsScreen(id: idOf(state))),
          GoRoute(path: '/pneus/:id/editar', builder: (context, state) => TireFormScreen(id: idOf(state))),
          GoRoute(path: '/ordens-servico', builder: (context, state) => ServiceOrdersListScreen(params: state.uri.queryParameters)),
          GoRoute(
            path: '/ordens-servico/nova',
            builder: (context, state) => ServiceOrderCreateScreen(vehicleId: int.tryParse(state.uri.queryParameters['vehicleId'] ?? '')),
          ),
          GoRoute(path: '/ordens-servico/:id', builder: (context, state) => ServiceOrderDetailsScreen(id: idOf(state))),
          GoRoute(path: '/cadastros/produtos', builder: (context, state) => ProductsScreen(params: state.uri.queryParameters)),
          GoRoute(path: '/cadastros/fornecedores', builder: (context, state) => SuppliersScreen(params: state.uri.queryParameters)),
          GoRoute(path: '/cadastros/colaboradores', builder: (context, state) => CollaboratorsScreen(params: state.uri.queryParameters)),
        ],
      ),
    ],
  );
});

/// Atualiza a query string da tela atual (filtros e página), sem empilhar navegação.
void updateQuery(BuildContext context, Map<String, String> current, Map<String, String?> changes, {bool resetPage = true}) {
  final next = {...current};
  for (final e in changes.entries) {
    if (e.value == null || e.value!.isEmpty) {
      next.remove(e.key);
    } else {
      next[e.key] = e.value!;
    }
  }
  if (resetPage && !changes.containsKey('page')) next.remove('page');
  final path = GoRouterState.of(context).uri.path;
  context.go(Uri(path: path, queryParameters: next.isEmpty ? null : next).toString());
}
