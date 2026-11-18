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

const tireOrderOptions = [
  ('fireNumber,asc', 'Número de fogo'),
  ('createdAt,desc', 'Cadastro mais recente'),
  ('acquisitionCost,desc', 'Maior custo'),
  ('brand,asc', 'Marca (A–Z)'),
];

class TiresListScreen extends ConsumerWidget {
  const TiresListScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = TireStatus.values.where((s) => s.apiName == params['status']).firstOrNull;
    final query = (
      search: params['search'],
      status: status,
      width: null,
      aspectRatio: null,
      rim: null,
      page: int.tryParse(params['page'] ?? '') ?? 0,
      order: params['order'] ?? 'fireNumber,asc',
      size: 20,
    );
    final result = ref.watch(tiresProvider(query));
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s5),
      children: [
        PageHeader(
          title: 'Pneus',
          subtitle: const Text('Rastreados individualmente pelo número de fogo'),
          actions: [FilledButton.icon(onPressed: () => context.go('/pneus/novo'), icon: const Icon(Icons.add), label: const Text('Novo pneu'))],
        ),
        FilterBar(
          children: [
            SearchField(label: 'Buscar', hint: 'Número de fogo ou marca', initial: params['search'], onChanged: (v) => updateQuery(context, params, {'search': v})),
            AppSelectField<TireStatus>(
              label: 'Status',
              placeholder: 'Todos',
              value: status,
              options: [for (final s in TireStatus.values) (s, tireStatusLabels[s]!.label)],
              onChanged: (v) => updateQuery(context, params, {'status': v?.apiName}),
            ),
            AppSelectField<String>(
              label: 'Ordenar por',
              value: query.order,
              options: tireOrderOptions,
              onChanged: (v) => updateQuery(context, params, {'order': v}),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        Card(
          clipBehavior: Clip.antiAlias,
          child: AsyncView(
            value: result,
            onRetry: () => ref.invalidate(tiresProvider(query)),
            isEmpty: (p) => p.content.isEmpty,
            empty: const EmptyState(title: 'Nenhum pneu encontrado', description: 'Ajuste os filtros ou cadastre um novo pneu.'),
            builder: (page) => Column(
              children: [
                DataList<Tire>(
                  semanticLabel: 'Lista de pneus',
                  items: page.content,
                  onTap: (t) => context.go('/pneus/${t.id}'),
                  columns: [
                    DataColumn2(header: 'Nº de fogo', primary: true, cell: (t) => Text(t.fireNumber)),
                    DataColumn2(header: 'Marca', cell: (t) => Text(t.brand)),
                    DataColumn2(header: 'Medida', cell: (t) => Text(t.dimension.label)),
                    DataColumn2(
                      header: 'Pressão atual / recomendada',
                      flex: 2,
                      cell: (t) => Text('${t.currentPressurePsi == null ? '—' : formatDecimal(t.currentPressurePsi)} / ${formatPsi(t.recommendedPressurePsi)}'),
                    ),
                    DataColumn2(header: 'Custo', alignEnd: true, cell: (t) => Text(formatCurrency(t.acquisitionCost))),
                    DataColumn2(header: 'Status', cell: (t) => StatusBadge(tireStatusLabels[t.status]!)),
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
