import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/models.dart';
import '../../core/format.dart';
import '../../core/labels.dart';
import '../../core/providers.dart';
import '../../core/session.dart';
import '../../design_system/data_list.dart';
import '../../design_system/tokens.dart';
import '../../design_system/widgets.dart';

const _openOrders = (status: ServiceOrderStatus.open, executionType: null, vehicleId: null, page: 0, order: 'openedAt,desc', size: 5);

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).session?.user;
    String total<T>(AsyncValue<PageResult<T>> v) => v.whenOrNull(data: (p) => formatNumber(p.totalElements)) ?? '—';

    final active = ref.watch(vehiclesProvider((search: null, status: VehicleStatus.active, typeId: null, page: 0, order: null)));
    TireQuery tires(TireStatus s) => (search: null, status: s, width: null, aspectRatio: null, rim: null, page: 0, order: null, size: 1);
    final available = ref.watch(tiresProvider(tires(TireStatus.available)));
    final analysis = ref.watch(tiresProvider(tires(TireStatus.underAnalysis)));
    final orders = ref.watch(serviceOrdersProvider(_openOrders));

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(vehiclesProvider);
        ref.invalidate(tiresProvider);
        ref.invalidate(serviceOrdersProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.s5),
        children: [
          PageHeader(
            title: 'Olá, ${user?.name.split(' ').first ?? 'bem-vindo'}',
            subtitle: const Text('Visão geral da frota'),
            actions: [
              OutlinedButton.icon(onPressed: () => context.go('/veiculos/novo'), icon: const Icon(Icons.add), label: const Text('Novo veículo')),
              FilledButton.icon(onPressed: () => context.go('/ordens-servico/nova'), icon: const Icon(Icons.build_outlined), label: const Text('Abrir OS')),
            ],
          ),
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 520 ? 2 : 1);
              final w = (c.maxWidth - (cols - 1) * AppSpace.s3) / cols;
              return Wrap(
                spacing: AppSpace.s3,
                runSpacing: AppSpace.s3,
                children: [
                  SizedBox(
                    width: w,
                    child: StatTile(label: 'Veículos ativos', value: total(active), icon: Icons.local_shipping_outlined, onTap: () => context.go('/veiculos?status=ACTIVE')),
                  ),
                  SizedBox(
                    width: w,
                    child: StatTile(label: 'Pneus disponíveis', value: total(available), hint: 'Em estoque', icon: Icons.trip_origin, onTap: () => context.go('/pneus?status=AVAILABLE')),
                  ),
                  SizedBox(
                    width: w,
                    child: StatTile(label: 'Pneus em análise', value: total(analysis), icon: Icons.trip_origin, onTap: () => context.go('/pneus?status=UNDER_ANALYSIS')),
                  ),
                  SizedBox(
                    width: w,
                    child: StatTile(label: 'OS abertas', value: total(orders), icon: Icons.assignment_outlined, onTap: () => context.go('/ordens-servico?status=OPEN')),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpace.s5),
          AppCard(
            title: 'Ordens de serviço abertas',
            subtitle: 'As mais recentes',
            padded: false,
            actions: TextButton(onPressed: () => context.go('/ordens-servico?status=OPEN'), child: const Text('Ver todas')),
            child: AsyncView(
              value: orders,
              onRetry: () => ref.invalidate(serviceOrdersProvider(_openOrders)),
              isEmpty: (p) => p.content.isEmpty,
              empty: const EmptyState(title: 'Nenhuma OS aberta', description: 'Todas as ordens de serviço estão fechadas.'),
              builder: (page) => DataList<ServiceOrderSummary>(
                semanticLabel: 'Ordens de serviço abertas',
                items: page.content,
                onTap: (o) => context.go('/ordens-servico/${o.id}'),
                columns: [
                  DataColumn2(header: 'OS', primary: true, cell: (o) => Text('#${o.id}')),
                  DataColumn2(header: 'Veículo', flex: 2, cell: (o) => Text(formatPlate(o.vehicle.plate))),
                  DataColumn2(header: 'Execução', cell: (o) => Text(executionTypeLabels[o.executionType]!)),
                  DataColumn2(header: 'Pendentes', cell: (o) => Text('${o.itemsPending} de ${o.itemsTotal}')),
                  DataColumn2(header: 'Abertura', cell: (o) => Text(formatDate(o.openedAt))),
                  DataColumn2(header: 'Custo', alignEnd: true, cell: (o) => Text(formatCurrency(o.costs.total))),
                  DataColumn2(header: 'Status', cell: (o) => StatusBadge(serviceOrderStatusLabels[o.status]!)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
