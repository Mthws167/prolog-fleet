import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/session.dart';
import '../design_system/brand.dart';
import '../design_system/tokens.dart';

typedef _NavItem = ({String to, String label, IconData icon});

const _main = <_NavItem>[
  (to: '/', label: 'Painel', icon: Icons.dashboard_outlined),
  (to: '/veiculos', label: 'Veículos', icon: Icons.local_shipping_outlined),
  (to: '/pneus', label: 'Pneus', icon: Icons.trip_origin),
  (to: '/ordens-servico', label: 'Ordens de serviço', icon: Icons.assignment_outlined),
];

const _catalog = <_NavItem>[
  (to: '/cadastros/produtos', label: 'Produtos', icon: Icons.inventory_2_outlined),
  (to: '/cadastros/fornecedores', label: 'Fornecedores', icon: Icons.apartment_outlined),
  (to: '/cadastros/colaboradores', label: 'Colaboradores', icon: Icons.groups_outlined),
];

/// Layout autenticado: barra lateral a partir de 1024 px e menu em gaveta abaixo disso (como no React).
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.sidebar;
    final content = SafeArea(
      top: !wide,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1200), child: child),
      ),
    );
    if (wide) {
      return Scaffold(
        body: Row(children: [const SizedBox(width: 248, child: _Sidebar()), Expanded(child: content)]),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const PrologLogo(size: 28),
        leading: Builder(
          builder: (context) => IconButton(
            tooltip: 'Abrir menu',
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      drawer: const Drawer(backgroundColor: AppColors.nav, child: _Sidebar(inDrawer: true)),
      body: content,
    );
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({this.inDrawer = false});

  final bool inDrawer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.path;
    final user = ref.watch(sessionProvider).session?.user;

    bool active(String to) => to == '/' ? location == '/' : location == to || location.startsWith('$to/');

    Widget link(_NavItem item) {
      final selected = active(item.to);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3, vertical: 2),
        child: Material(
          color: selected ? AppColors.white.withValues(alpha: .12) : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: ListTile(
            dense: true,
            selected: selected,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
            leading: Icon(item.icon, color: selected ? AppColors.cyan500 : AppColors.blue200),
            title: Text(item.label, style: const TextStyle(color: AppColors.white, fontSize: 15)),
            onTap: () {
              if (inDrawer) Navigator.of(context).pop();
              context.go(item.to);
            },
          ),
        ),
      );
    }

    return ColoredBox(
      color: AppColors.nav,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpace.s5),
              child: Row(
                children: [
                  const PrologLogo(size: 30),
                  const Spacer(),
                  if (inDrawer)
                    IconButton(
                      tooltip: 'Fechar menu',
                      color: AppColors.white,
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final item in _main) link(item),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(AppSpace.s6, AppSpace.s5, AppSpace.s6, AppSpace.s2),
                    child: Text('CADASTROS', style: TextStyle(color: AppColors.blue200, fontSize: 11, letterSpacing: 1)),
                  ),
                  for (final item in _catalog) link(item),
                ],
              ),
            ),
            const Divider(color: AppColors.navStrong),
            Padding(
              padding: const EdgeInsets.all(AppSpace.s4),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.cyan500,
                    child: Text((user?.name ?? 'A').characters.first, style: const TextStyle(color: AppColors.blue900, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: AppSpace.s2),
                  Expanded(child: Text(user?.name ?? '', style: const TextStyle(color: AppColors.white), overflow: TextOverflow.ellipsis)),
                  IconButton(
                    tooltip: 'Sair',
                    color: AppColors.white,
                    icon: const Icon(Icons.logout),
                    onPressed: () => ref.read(sessionProvider.notifier).logout(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
