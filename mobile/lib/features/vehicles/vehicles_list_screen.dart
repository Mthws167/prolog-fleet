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

const vehicleOrderOptions = [
  ('plate,asc', 'Placa (A–Z)'),
  ('odometerKm,desc', 'Maior quilometragem'),
  ('createdAt,desc', 'Cadastro mais recente'),
  ('brand,asc', 'Marca (A–Z)'),
];

class VehiclesListScreen extends ConsumerWidget {
  const VehiclesListScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = VehicleStatus.values.where((s) => s.apiName == params['status']).firstOrNull;
    final query = (
      search: params['search'],
      status: status,
      typeId: int.tryParse(params['typeId'] ?? ''),
      page: int.tryParse(params['page'] ?? '') ?? 0,
      order: params['order'] ?? 'plate,asc',
    );
    final types = ref.watch(vehicleTypesProvider).value ?? const [];
    final result = ref.watch(vehiclesProvider(query));

    return ListView(
      padding: const EdgeInsets.all(AppSpace.s5),
      children: [
        PageHeader(
          title: 'Veículos',
          subtitle: const Text('Unidades da frota identificadas pela placa'),
          actions: [FilledButton.icon(onPressed: () => context.go('/veiculos/novo'), icon: const Icon(Icons.add), label: const Text('Novo veículo'))],
        ),
        FilterBar(
          children: [
            SearchField(label: 'Buscar', hint: 'Placa, marca ou modelo', initial: params['search'], onChanged: (v) => updateQuery(context, params, {'search': v})),
            AppSelectField<VehicleStatus>(
              label: 'Status',
              placeholder: 'Todos',
              value: status,
              options: [for (final s in VehicleStatus.values) (s, vehicleStatusLabels[s]!.label)],
              onChanged: (v) => updateQuery(context, params, {'status': v?.apiName}),
            ),
            AppSelectField<int>(
              label: 'Tipo',
              placeholder: 'Todos',
              value: query.typeId,
              options: [for (final t in types) (t.id, t.name)],
              onChanged: (v) => updateQuery(context, params, {'typeId': v?.toString()}),
            ),
            AppSelectField<String>(
              label: 'Ordenar por',
              value: query.order,
              options: vehicleOrderOptions,
              onChanged: (v) => updateQuery(context, params, {'order': v}),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        Card(
          clipBehavior: Clip.antiAlias,
          child: AsyncView(
            value: result,
            onRetry: () => ref.invalidate(vehiclesProvider(query)),
            isEmpty: (p) => p.content.isEmpty,
            empty: const EmptyState(title: 'Nenhum veículo encontrado', description: 'Ajuste os filtros ou cadastre um novo veículo.'),
            builder: (page) => Column(
              children: [
                DataList<VehicleSummary>(
                  semanticLabel: 'Lista de veículos',
                  items: page.content,
                  onTap: (v) => context.go('/veiculos/${v.id}'),
                  columns: [
                    DataColumn2(header: 'Placa', primary: true, cell: (v) => Text(formatPlate(v.plate))),
                    DataColumn2(header: 'Veículo', flex: 2, cell: (v) => Text('${v.brand} ${v.model}')),
                    DataColumn2(header: 'Tipo', cell: (v) => Text(v.type.name)),
                    DataColumn2(header: 'Ano', cell: (v) => Text('${v.manufactureYear}/${v.modelYear}')),
                    DataColumn2(header: 'Quilometragem', alignEnd: true, cell: (v) => Text(formatKm(v.odometerKm))),
                    DataColumn2(header: 'Status', cell: (v) => StatusBadge(vehicleStatusLabels[v.status]!)),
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
