import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/api/models.dart';
import '../../core/format.dart';
import '../../core/labels.dart';
import '../../core/providers.dart';
import '../../design_system/data_list.dart';
import '../../design_system/tokens.dart';
import '../../design_system/widgets.dart';
import '../shared/filter_bar.dart';

const orderOptions = [('openedAt,desc', 'Mais recentes'), ('openedAt,asc', 'Mais antigas')];

class ServiceOrdersListScreen extends ConsumerWidget {
  const ServiceOrdersListScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ServiceOrderStatus.values.where((s) => s.apiName == params['status']).firstOrNull;
    final execution = ExecutionType.values.where((s) => s.apiName == params['executionType']).firstOrNull;
    final vehicleId = int.tryParse(params['vehicleId'] ?? '');
    final query = (
      status: status,
      executionType: execution,
      vehicleId: vehicleId,
      page: int.tryParse(params['page'] ?? '') ?? 0,
      order: params['order'] ?? 'openedAt,desc',
      size: 20,
    );
    final result = ref.watch(serviceOrdersProvider(query));
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s5),
      children: [
        PageHeader(
          title: 'Ordens de serviço',
          subtitle: const Text('Ordens de serviço avulsas abertas para manutenção dos veículos'),
          actions: [FilledButton.icon(onPressed: () => context.go('/ordens-servico/nova'), icon: const Icon(Icons.add), label: const Text('Abrir OS'))],
        ),
        if (vehicleId != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s3),
            child: InputChip(
              label: Text('Somente o veículo #$vehicleId'),
              onDeleted: () => updateQuery(context, params, {'vehicleId': null}),
            ),
          ),
        FilterBar(
          children: [
            AppSelectField<ServiceOrderStatus>(
              label: 'Status',
              placeholder: 'Todos',
              value: status,
              options: [for (final s in ServiceOrderStatus.values) (s, serviceOrderStatusLabels[s]!.label)],
              onChanged: (v) => updateQuery(context, params, {'status': v?.apiName}),
            ),
            AppSelectField<ExecutionType>(
              label: 'Execução',
              placeholder: 'Todas',
              value: execution,
              options: [for (final e in ExecutionType.values) (e, executionTypeLabels[e]!)],
              onChanged: (v) => updateQuery(context, params, {'executionType': v?.apiName}),
            ),
            AppSelectField<String>(label: 'Ordenar por', value: query.order, options: orderOptions, onChanged: (v) => updateQuery(context, params, {'order': v})),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        Card(
          clipBehavior: Clip.antiAlias,
          child: AsyncView(
            value: result,
            onRetry: () => ref.invalidate(serviceOrdersProvider(query)),
            isEmpty: (p) => p.content.isEmpty,
            empty: const EmptyState(title: 'Nenhuma ordem de serviço encontrada', description: 'Ajuste os filtros ou abra uma nova OS.'),
            builder: (page) => Column(
              children: [
                DataList<ServiceOrderSummary>(
                  semanticLabel: 'Ordens de serviço',
                  items: page.content,
                  onTap: (o) => context.go('/ordens-servico/${o.id}'),
                  columns: [
                    DataColumn2(header: 'OS', primary: true, cell: (o) => Text('#${o.id}')),
                    DataColumn2(header: 'Veículo', flex: 2, cell: (o) => Text('${formatPlate(o.vehicle.plate)} · ${o.vehicle.model}')),
                    DataColumn2(
                      header: 'Execução',
                      flex: 2,
                      cell: (o) => Text('${executionTypeLabels[o.executionType]} · ${o.collaborator?.name ?? o.supplier?.name ?? ''}'),
                    ),
                    DataColumn2(header: 'Abertura', cell: (o) => Text(formatDate(o.openedAt))),
                    DataColumn2(header: 'Itens pendentes', cell: (o) => Text('${o.itemsPending} de ${o.itemsTotal}')),
                    DataColumn2(header: 'Custo total', alignEnd: true, cell: (o) => Text(formatCurrency(o.costs.total))),
                    DataColumn2(header: 'Status', cell: (o) => StatusBadge(serviceOrderStatusLabels[o.status]!)),
                  ],
                ),
                PaginationBar(
                  page: page.page,
                  totalPages: page.totalPages,
                  totalElements: page.totalElements,
                  onChange: (p) => updateQuery(context, params, {'page': '$p'}),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
