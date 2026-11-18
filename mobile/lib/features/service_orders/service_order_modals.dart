import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models.dart';
import '../../core/format.dart';
import '../../core/labels.dart';
import '../../core/providers.dart';
import '../../core/session.dart';
import '../../core/validation.dart';
import '../../design_system/search_picker.dart';
import '../../design_system/tokens.dart';
import '../../design_system/widgets.dart';
import '../shared/form_errors.dart';
import 'service_order_view_model.dart';

class AddItemSheet extends ConsumerStatefulWidget {
  const AddItemSheet({super.key, required this.orderId});

  final int orderId;

  @override
  ConsumerState<AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends ConsumerState<AddItemSheet> {
  final _form = GlobalKey<FormState>();
  final _description = TextEditingController();
  Priority _priority = Priority.medium;
  Map<String, String> _serverErrors = const {};
  bool _busy = false;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _serverErrors = const {});
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(serviceOrderViewModelProvider).addItem(widget.orderId, _description.text.trim(), _priority);
      if (!mounted) return;
      Navigator.of(context).pop();
      showToast(context, 'Item adicionado.');
    } catch (e) {
      if (mounted) setState(() => _serverErrors = handleApiError(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ModalScaffold(
        title: 'Adicionar item',
        description: 'Problema encontrado durante a execução da OS.',
        busy: _busy,
        actions: [
          OutlinedButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Cancelar')),
          BusyButton(label: 'Adicionar', busy: _busy, onPressed: _submit),
        ],
        child: Form(
          key: _form,
          child: Column(
            children: [
              AppTextField(
                label: 'Descrição',
                required: true,
                autofocus: true,
                controller: _description,
                serverError: _serverErrors['description'],
                validator: requiredText('Descreva o problema', max: 500),
              ),
              const SizedBox(height: AppSpace.s4),
              AppSelectField<Priority>(
                label: 'Prioridade',
                value: _priority,
                options: [for (final p in Priority.values) (p, priorityLabels[p]!.label)],
                onChanged: (v) => setState(() => _priority = v ?? _priority),
              ),
            ],
          ),
        ),
      );
}

class _ServiceRow {
  int? serviceTypeId;
  final description = TextEditingController();
  final cost = TextEditingController();
}

class _ProductRow {
  Product? product;
  final quantity = TextEditingController();
}

/// Resolve um item: serviços do catálogo, produtos do estoque (com baixa) e mão de obra.
/// Cada item abre uma instância nova (key = id do item), sem herdar dados do anterior (bug 9.5 do React).
class ResolveItemSheet extends ConsumerStatefulWidget {
  const ResolveItemSheet({super.key, required this.orderId, required this.item});

  final int orderId;
  final ServiceOrderItem item;

  @override
  ConsumerState<ResolveItemSheet> createState() => _ResolveItemSheetState();
}

class _ResolveItemSheetState extends ConsumerState<ResolveItemSheet> {
  final _form = GlobalKey<FormState>();
  final List<_ServiceRow> _services = [];
  final List<_ProductRow> _products = [];
  final _labor = TextEditingController(text: '0');
  final _notes = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _labor.dispose();
    _notes.dispose();
    for (final s in _services) {
      s.description.dispose();
      s.cost.dispose();
    }
    for (final p in _products) {
      p.quantity.dispose();
    }
    super.dispose();
  }

  double get _estimate {
    double v(TextEditingController c) => (parseNumber(c.text) ?? 0).toDouble();
    final services = _services.fold<double>(0, (sum, s) => sum + v(s.cost));
    final products = _products.fold<double>(0, (sum, p) => sum + v(p.quantity) * (p.product?.unitCost ?? 0));
    return services + products + v(_labor);
  }

  /// Replica a regra da API: o estoque não pode ficar negativo (somando linhas do mesmo produto).
  String? _stockError(_ProductRow row) {
    if (row.product == null) return null;
    final total = _products.where((p) => p.product?.id == row.product!.id).fold<double>(0, (s, p) => s + (parseNumber(p.quantity.text) ?? 0).toDouble());
    return total > row.product!.stockQuantity ? 'Estoque disponível: ${formatDecimal(row.product!.stockQuantity)}' : null;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(serviceOrderViewModelProvider).resolveItem(
            widget.orderId,
            widget.item.id,
            services: [
              for (final s in _services) (serviceTypeId: s.serviceTypeId!, description: s.description.text.trim(), cost: parseNumber(s.cost.text)!.toDouble()),
            ],
            products: [for (final p in _products) (productId: p.product!.id, quantity: parseNumber(p.quantity.text)!.toDouble())],
            laborCost: parseNumber(_labor.text)!.toDouble(),
            notes: _notes.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      showToast(context, 'Item resolvido.');
    } catch (e) {
      if (mounted) handleApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final serviceTypes = ref.watch(serviceTypesProvider).value ?? const <ServiceType>[];
    final money = numberField(min: 0, minMessage: 'Não pode ser negativo', decimals: 2, decimalsMessage: 'Duas casas decimais no máximo');
    return ModalScaffold(
      title: 'Resolver item',
      description: widget.item.description,
      busy: _busy,
      actions: [
        OutlinedButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        BusyButton(label: 'Marcar como resolvido', busy: _busy, onPressed: _submit),
      ],
      child: Form(
        key: _form,
        onChanged: () => setState(() {}),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionHeader(
              title: 'Serviços realizados',
              action: 'Serviço',
              onAdd: () => setState(() => _services.add(_ServiceRow())),
            ),
            if (_services.isEmpty) const Text('Nenhum serviço adicionado', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
            for (final (i, s) in _services.indexed)
              Padding(
                key: ObjectKey(s),
                padding: const EdgeInsets.only(top: AppSpace.s3),
                child: Wrap(
                  spacing: AppSpace.s2,
                  runSpacing: AppSpace.s2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 200,
                      child: AppSelectField<int>(
                        label: 'Serviço',
                        required: true,
                        placeholder: 'Selecione',
                        value: s.serviceTypeId,
                        options: [for (final t in serviceTypes) (t.id, t.name)],
                        validator: (v) => v == null ? 'Selecione o serviço' : null,
                        onChanged: (v) => setState(() => s.serviceTypeId = v),
                      ),
                    ),
                    SizedBox(width: 160, child: AppTextField(label: 'Detalhe (opcional)', controller: s.description, validator: optionalText(max: 255))),
                    SizedBox(width: 110, child: AppTextField(label: 'Custo', required: true, number: true, decimal: true, suffix: r'R$', controller: s.cost, validator: money)),
                    IconButton(
                      tooltip: 'Remover serviço ${i + 1}',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => setState(() => _services.removeAt(i)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpace.s4),
            _SectionHeader(title: 'Produtos do estoque', action: 'Produto', onAdd: () => setState(() => _products.add(_ProductRow()))),
            if (_products.isEmpty) const Text('Nenhum produto adicionado', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
            for (final (i, p) in _products.indexed)
              Padding(
                key: ObjectKey(p),
                padding: const EdgeInsets.only(top: AppSpace.s3),
                child: Wrap(
                  spacing: AppSpace.s2,
                  runSpacing: AppSpace.s2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 280,
                      child: SearchPickerField<Product>(
                        label: 'Produto',
                        required: true,
                        requiredMessage: 'Selecione o produto',
                        initialValue: p.product,
                        fetch: (q) => ref.read(apiProvider).products(search: q),
                        itemLabel: (x) => x.name,
                        itemSubtitle: (x) =>
                            '${formatCurrency(x.unitCost)}/${measurementUnitLabels[x.unit]!.short} · estoque ${formatDecimal(x.stockQuantity)}',
                        onChanged: (x) => setState(() => p.product = x),
                      ),
                    ),
                    SizedBox(
                      width: 140,
                      child: AppTextField(
                        label: 'Quantidade',
                        required: true,
                        number: true,
                        decimal: true,
                        suffix: p.product == null ? null : measurementUnitLabels[p.product!.unit]!.short,
                        controller: p.quantity,
                        validator: numberField(
                          greaterThan: 0,
                          greaterThanMessage: 'Deve ser maior que zero',
                          decimals: 3,
                          decimalsMessage: 'Três casas decimais no máximo',
                          extra: (_) => _stockError(p),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remover produto ${i + 1}',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => setState(() => _products.removeAt(i)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpace.s4),
            Text('Mão de obra e observações', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpace.s3),
            AppTextField(label: 'Custo de mão de obra', required: true, number: true, decimal: true, suffix: r'R$', controller: _labor, validator: money),
            const SizedBox(height: AppSpace.s3),
            AppTextField(label: 'Observações (opcional)', maxLines: 3, controller: _notes, validator: optionalText(max: 1000)),
            const SizedBox(height: AppSpace.s4),
            Container(
              padding: const EdgeInsets.all(AppSpace.s3),
              decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.md)),
              child: Row(
                children: [
                  const Expanded(child: Text('Custo estimado do item')),
                  Text(formatCurrency(_estimate), key: const ValueKey('estimate'), style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.action, required this.onAdd});

  final String title;
  final String action;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          OutlinedButton.icon(onPressed: onAdd, icon: const Icon(Icons.add, size: 18), label: Text(action)),
        ],
      );
}
