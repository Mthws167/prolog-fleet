import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../../core/api/models.dart';
import '../../core/format.dart';
import '../../core/labels.dart';
import '../../core/providers.dart';
import '../../core/session.dart';
import '../../core/validation.dart';
import '../../design_system/data_list.dart';
import '../../design_system/tokens.dart';
import '../../design_system/widgets.dart';
import '../shared/filter_bar.dart';
import '../shared/form_errors.dart';

/// Estrutura comum das telas de cadastro de apoio (busca, filtro opcional, lista paginada e criação).
class _CatalogPage<T> extends ConsumerWidget {
  const _CatalogPage({
    required this.params,
    required this.title,
    required this.subtitle,
    required this.searchHint,
    required this.createLabel,
    required this.provider,
    required this.columns,
    required this.createSheet,
    this.extraFilter,
    this.role,
  });

  final Map<String, String> params;
  final String title;
  final String subtitle;
  final String searchHint;
  final String createLabel;
  final FutureProvider<PageResult<T>> Function(CatalogQuery) provider;
  final List<DataColumn2<T>> columns;
  final WidgetBuilder createSheet;
  final Widget? extraFilter;
  final CollaboratorRole? role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = (search: params['search'], role: role, page: int.tryParse(params['page'] ?? '') ?? 0);
    final result = ref.watch(provider(query));
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s5),
      children: [
        PageHeader(
          title: title,
          subtitle: Text(subtitle),
          actions: [FilledButton.icon(onPressed: () => showAppModal<void>(context, builder: createSheet), icon: const Icon(Icons.add), label: Text(createLabel))],
        ),
        FilterBar(
          children: [
            SearchField(label: 'Buscar', hint: searchHint, initial: params['search'], onChanged: (v) => updateQuery(context, params, {'search': v})),
            ?extraFilter,
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        Card(
          clipBehavior: Clip.antiAlias,
          child: AsyncView(
            value: result,
            onRetry: () => ref.invalidate(provider(query)),
            isEmpty: (p) => p.content.isEmpty,
            empty: const EmptyState(title: 'Nenhum registro encontrado', description: 'Ajuste a busca ou cadastre um novo registro.'),
            builder: (page) => Column(
              children: [
                DataList<T>(semanticLabel: title, items: page.content, columns: columns),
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

class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) => _CatalogPage<Product>(
        params: params,
        title: 'Produtos',
        subtitle: 'Estoque utilizado na resolução das ordens de serviço',
        searchHint: 'Nome do produto',
        createLabel: 'Novo produto',
        provider: productsProvider.call,
        createSheet: (_) => const _ProductSheet(),
        columns: [
          DataColumn2(header: 'Produto', primary: true, flex: 2, cell: (p) => Text(p.name)),
          DataColumn2(header: 'Unidade', cell: (p) => Text(measurementUnitLabels[p.unit]!.label)),
          DataColumn2(header: 'Custo unitário', alignEnd: true, cell: (p) => Text(formatCurrency(p.unitCost))),
          DataColumn2(header: 'Estoque', alignEnd: true, cell: (p) => Text('${formatDecimal(p.stockQuantity)} ${measurementUnitLabels[p.unit]!.short}')),
        ],
      );
}

class SuppliersScreen extends StatelessWidget {
  const SuppliersScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) => _CatalogPage<Supplier>(
        params: params,
        title: 'Fornecedores',
        subtitle: 'Empresas que executam ordens de serviço externas',
        searchHint: 'Nome ou CNPJ',
        createLabel: 'Novo fornecedor',
        provider: suppliersProvider.call,
        createSheet: (_) => const _SupplierSheet(),
        columns: [
          DataColumn2(header: 'Fornecedor', primary: true, flex: 2, cell: (s) => Text(s.name)),
          DataColumn2(header: 'CNPJ', cell: (s) => Text(s.cnpj)),
        ],
      );
}

class CollaboratorsScreen extends StatelessWidget {
  const CollaboratorsScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) {
    final role = CollaboratorRole.values.where((r) => r.apiName == params['role']).firstOrNull;
    return _CatalogPage<Collaborator>(
      params: params,
      title: 'Colaboradores',
      subtitle: 'Responsáveis pelas ordens de serviço internas',
      searchHint: 'Nome do colaborador',
      createLabel: 'Novo colaborador',
      provider: collaboratorsProvider.call,
      role: role,
      createSheet: (_) => const _CollaboratorSheet(),
      extraFilter: AppSelectField<CollaboratorRole>(
        label: 'Função',
        placeholder: 'Todas',
        value: role,
        options: [for (final r in CollaboratorRole.values) (r, collaboratorRoleLabels[r]!)],
        onChanged: (v) => updateQuery(context, params, {'role': v?.apiName}),
      ),
      columns: [
        DataColumn2(header: 'Colaborador', primary: true, flex: 2, cell: (c) => Text(c.name)),
        DataColumn2(header: 'Função', cell: (c) => Text(collaboratorRoleLabels[c.role]!)),
      ],
    );
  }
}

/// Base dos modais de cadastro: valida, envia, mostra erros de campo da API e invalida a lista.
abstract class _CreateState<W extends ConsumerStatefulWidget> extends ConsumerState<W> {
  final form = GlobalKey<FormState>();
  Map<String, String> serverErrors = const {};
  bool busy = false;

  String get title;
  String get success;
  Future<void> send();

  Future<void> submit() async {
    setState(() => serverErrors = const {});
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await send();
      if (!mounted) return;
      Navigator.of(context).pop();
      showToast(context, success);
    } catch (e) {
      if (mounted) setState(() => serverErrors = handleApiError(context, e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget fields();

  @override
  Widget build(BuildContext context) => ModalScaffold(
        title: title,
        busy: busy,
        actions: [
          OutlinedButton(onPressed: busy ? null : () => Navigator.of(context).pop(), child: const Text('Cancelar')),
          BusyButton(label: 'Salvar', busy: busy, onPressed: submit),
        ],
        child: Form(key: form, child: fields()),
      );
}

class _ProductSheet extends ConsumerStatefulWidget {
  const _ProductSheet();

  @override
  ConsumerState<_ProductSheet> createState() => _ProductSheetState();
}

class _ProductSheetState extends _CreateState<_ProductSheet> {
  final _name = TextEditingController();
  final _cost = TextEditingController();
  final _stock = TextEditingController();
  MeasurementUnit? _unit;

  @override
  String get title => 'Novo produto';

  @override
  String get success => 'Produto cadastrado.';

  @override
  void dispose() {
    _name.dispose();
    _cost.dispose();
    _stock.dispose();
    super.dispose();
  }

  @override
  Future<void> send() async {
    await ref.read(apiProvider).createProduct(
          name: _name.text.trim(),
          unit: _unit!,
          unitCost: parseNumber(_cost.text)!.toDouble(),
          stockQuantity: parseNumber(_stock.text)!.toDouble(),
        );
    ref.invalidate(productsProvider);
  }

  @override
  Widget fields() => FormGrid(
        full: const {0, 3},
        children: [
          AppTextField(label: 'Nome', required: true, autofocus: true, controller: _name, serverError: serverErrors['name'], validator: requiredText('Informe o nome', max: 100)),
          AppSelectField<MeasurementUnit>(
            label: 'Unidade',
            required: true,
            placeholder: 'Selecione',
            value: _unit,
            options: [for (final u in MeasurementUnit.values) (u, measurementUnitLabels[u]!.label)],
            validator: (v) => v == null ? 'Selecione a unidade' : null,
            onChanged: (v) => setState(() => _unit = v),
          ),
          AppTextField(
            label: 'Custo unitário',
            required: true,
            number: true,
            decimal: true,
            suffix: r'R$',
            controller: _cost,
            serverError: serverErrors['unitCost'],
            validator: numberField(min: 0, minMessage: 'Não pode ser negativo', decimals: 2, decimalsMessage: 'Use no máximo duas casas decimais'),
          ),
          AppTextField(
            label: 'Quantidade em estoque',
            required: true,
            number: true,
            decimal: true,
            controller: _stock,
            serverError: serverErrors['stockQuantity'],
            validator: numberField(min: 0, minMessage: 'Não pode ser negativa', decimals: 3, decimalsMessage: 'Use no máximo três casas decimais'),
          ),
        ],
      );
}

class _SupplierSheet extends ConsumerStatefulWidget {
  const _SupplierSheet();

  @override
  ConsumerState<_SupplierSheet> createState() => _SupplierSheetState();
}

class _SupplierSheetState extends _CreateState<_SupplierSheet> {
  final _name = TextEditingController();
  final _cnpj = TextEditingController();

  @override
  String get title => 'Novo fornecedor';

  @override
  String get success => 'Fornecedor cadastrado.';

  @override
  void dispose() {
    _name.dispose();
    _cnpj.dispose();
    super.dispose();
  }

  @override
  Future<void> send() async {
    await ref.read(apiProvider).createSupplier(name: _name.text.trim(), cnpj: _cnpj.text);
    ref.invalidate(suppliersProvider);
  }

  @override
  Widget fields() => Column(
        children: [
          AppTextField(label: 'Razão social', required: true, autofocus: true, controller: _name, serverError: serverErrors['name'], validator: requiredText('Informe o nome', max: 120)),
          const SizedBox(height: AppSpace.s4),
          AppTextField(
            label: 'CNPJ',
            required: true,
            number: true,
            hint: '00.000.000/0000-00',
            controller: _cnpj,
            inputFormatters: [_CnpjFormatter()],
            serverError: serverErrors['cnpj'],
            validator: (v) => isValidCnpj(v ?? '') ? null : 'CNPJ inválido',
          ),
        ],
      );
}

class _CnpjFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final masked = maskCnpj(newValue.text);
    return TextEditingValue(text: masked, selection: TextSelection.collapsed(offset: masked.length));
  }
}

class _CollaboratorSheet extends ConsumerStatefulWidget {
  const _CollaboratorSheet();

  @override
  ConsumerState<_CollaboratorSheet> createState() => _CollaboratorSheetState();
}

class _CollaboratorSheetState extends _CreateState<_CollaboratorSheet> {
  final _name = TextEditingController();
  CollaboratorRole? _role;

  @override
  String get title => 'Novo colaborador';

  @override
  String get success => 'Colaborador cadastrado.';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Future<void> send() async {
    await ref.read(apiProvider).createCollaborator(name: _name.text.trim(), role: _role!);
    ref.invalidate(collaboratorsProvider);
  }

  @override
  Widget fields() => Column(
        children: [
          AppTextField(label: 'Nome', required: true, autofocus: true, controller: _name, serverError: serverErrors['name'], validator: requiredText('Informe o nome', max: 120)),
          const SizedBox(height: AppSpace.s4),
          AppSelectField<CollaboratorRole>(
            label: 'Função',
            required: true,
            placeholder: 'Selecione',
            value: _role,
            options: [for (final r in CollaboratorRole.values) (r, collaboratorRoleLabels[r]!)],
            validator: (v) => v == null ? 'Selecione a função' : null,
            onChanged: (v) => setState(() => _role = v),
          ),
        ],
      );
}
