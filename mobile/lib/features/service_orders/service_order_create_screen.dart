import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/models.dart';
import '../../core/format.dart';
import '../../core/labels.dart';
import '../../core/providers.dart';
import '../../core/session.dart';
import '../../core/validation.dart';
import '../../design_system/search_picker.dart';
import '../../design_system/tokens.dart';
import '../../design_system/widgets.dart';
import '../shared/filter_bar.dart';
import '../shared/form_errors.dart';
import 'service_order_view_model.dart';

class ServiceOrderCreateScreen extends ConsumerWidget {
  const ServiceOrderCreateScreen({super.key, this.vehicleId});

  /// Veículo vindo da tela de detalhe (`?vehicleId=`): já chega selecionado.
  final int? vehicleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preselected = vehicleId == null ? null : ref.watch(vehicleProvider(vehicleId!));
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s5),
      children: [
        const PageHeader(
          title: 'Abrir ordem de serviço',
          subtitle: Text('OS avulsa para um problema identificado fora da rotina'),
          back: (to: '/ordens-servico', label: 'Ordens de serviço'),
        ),
        if (preselected == null)
          const _CreateForm()
        else
          AsyncView(
            value: preselected,
            onRetry: () => ref.invalidate(vehicleProvider(vehicleId!)),
            notFound: (title: 'Veículo não encontrado', backTo: '/veiculos', backLabel: 'Ver veículos'),
            builder: (v) => _CreateForm(key: ValueKey(v.id), vehicle: v),
          ),
      ],
    );
  }
}

class _ItemDraft {
  final description = TextEditingController();
  Priority priority = Priority.medium;
}

class _CreateForm extends ConsumerStatefulWidget {
  const _CreateForm({super.key, this.vehicle});

  final VehicleSummary? vehicle;

  @override
  ConsumerState<_CreateForm> createState() => _CreateFormState();
}

class _CreateFormState extends ConsumerState<_CreateForm> {
  final _form = GlobalKey<FormState>();
  late VehicleSummary? _vehicle = widget.vehicle;
  late final _odometer = TextEditingController(text: widget.vehicle?.odometerKm.toString());
  final _description = TextEditingController();
  ExecutionType _execution = ExecutionType.internal;
  Collaborator? _collaborator;
  Supplier? _supplier;
  final List<_ItemDraft> _items = [_ItemDraft()];
  Map<String, String> _serverErrors = const {};
  bool _busy = false;

  @override
  void dispose() {
    _odometer.dispose();
    _description.dispose();
    for (final i in _items) {
      i.description.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _serverErrors = const {});
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final order = await ref.read(serviceOrderViewModelProvider).open(
            vehicleId: _vehicle!.id,
            odometerKm: int.parse(_odometer.text),
            executionType: _execution,
            collaboratorId: _execution == ExecutionType.internal ? _collaborator?.id : null,
            supplierId: _execution == ExecutionType.external ? _supplier?.id : null,
            description: _description.text.trim(),
            items: [for (final i in _items) (description: i.description.text.trim(), priority: i.priority)],
          );
      if (!mounted) return;
      showToast(context, 'OS #${order.id} aberta.');
      context.go('/ordens-servico/${order.id}');
    } catch (e) {
      if (mounted) setState(() => _serverErrors = handleApiError(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = ref.read(apiProvider);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            title: 'Veículo e execução',
            child: FormGrid(
              full: const {4},
              children: [
                SearchPickerField<VehicleSummary>(
                  label: 'Veículo',
                  required: true,
                  requiredMessage: 'Selecione o veículo',
                  initialValue: _vehicle,
                  fetch: (s) => api.vehicles(search: s),
                  itemLabel: (v) => '${formatPlate(v.plate)} · ${v.brand} ${v.model}',
                  itemSubtitle: (v) => '${v.type.name} · ${formatKm(v.odometerKm)}',
                  onChanged: (v) => setState(() {
                    _vehicle = v;
                    if (v != null) _odometer.text = v.odometerKm.toString();
                  }),
                ),
                AppTextField(
                  label: 'Quilometragem na abertura',
                  required: true,
                  number: true,
                  suffix: 'km',
                  controller: _odometer,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  helper: _vehicle != null ? 'Atual do veículo: ${formatKm(_vehicle!.odometerKm)}' : null,
                  serverError: _serverErrors['odometerKm'],
                  validator: numberField(
                    integer: true,
                    integerMessage: 'Use números inteiros',
                    min: 0,
                    minMessage: 'Não pode ser negativa',
                    max: 9999999,
                    maxMessage: 'Valor muito alto',
                    extra: (n) => _vehicle != null && n < _vehicle!.odometerKm ? 'Não pode ser menor que a atual (${formatKm(_vehicle!.odometerKm)})' : null,
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tipo de execução *', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                    const SizedBox(height: AppSpace.s1),
                    SegmentedButton<ExecutionType>(
                      segments: const [
                        ButtonSegment(value: ExecutionType.internal, label: Text('Interna (pátio)')),
                        ButtonSegment(value: ExecutionType.external, label: Text('Externa (fornecedor)')),
                      ],
                      selected: {_execution},
                      onSelectionChanged: (s) => setState(() => _execution = s.first),
                    ),
                  ],
                ),
                if (_execution == ExecutionType.internal)
                  SearchPickerField<Collaborator>(
                    key: const ValueKey('collaborator'),
                    label: 'Responsável',
                    required: true,
                    requiredMessage: 'Selecione o responsável',
                    initialValue: _collaborator,
                    fetch: (s) => api.collaborators(search: s),
                    itemLabel: (c) => c.name,
                    itemSubtitle: (c) => collaboratorRoleLabels[c.role]!,
                    onChanged: (c) => setState(() => _collaborator = c),
                  )
                else
                  SearchPickerField<Supplier>(
                    key: const ValueKey('supplier'),
                    label: 'Fornecedor',
                    required: true,
                    requiredMessage: 'Selecione o fornecedor',
                    initialValue: _supplier,
                    fetch: (s) => api.suppliers(search: s),
                    itemLabel: (s) => '${s.name} · ${s.cnpj}',
                    onChanged: (s) => setState(() => _supplier = s),
                  ),
                AppTextField(
                  label: 'Descrição geral (opcional)',
                  controller: _description,
                  maxLines: 3,
                  serverError: _serverErrors['description'],
                  validator: optionalText(max: 1000),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s5),
          AppCard(
            title: 'Itens / problemas',
            subtitle: 'Cada item será resolvido individualmente; a OS fecha quando todos estiverem resolvidos.',
            actions: OutlinedButton.icon(
              onPressed: _items.length >= 50 ? null : () => setState(() => _items.add(_ItemDraft())),
              icon: const Icon(Icons.add),
              label: const Text('Adicionar item'),
            ),
            child: Column(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: AppTextField(
                            key: ObjectKey(_items[i]),
                            label: 'Item ${i + 1}',
                            required: true,
                            hint: 'Ex.: Ruído no freio dianteiro',
                            controller: _items[i].description,
                            serverError: _serverErrors['items[$i].description'],
                            validator: requiredText('Descreva o problema', max: 500),
                          ),
                        ),
                        const SizedBox(width: AppSpace.s2),
                        Expanded(
                          flex: 2,
                          child: AppSelectField<Priority>(
                            label: 'Prioridade',
                            value: _items[i].priority,
                            options: [for (final p in Priority.values) (p, priorityLabels[p]!.label)],
                            onChanged: (v) => setState(() => _items[i].priority = v ?? Priority.medium),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remover item ${i + 1}',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: _items.length == 1 ? null : () => setState(() => _items.removeAt(i).description.dispose()),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s5),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpace.s2,
            children: [
              OutlinedButton(onPressed: _busy ? null : () => context.go('/ordens-servico'), child: const Text('Cancelar')),
              BusyButton(label: 'Abrir OS', busy: _busy, onPressed: _submit),
            ],
          ),
        ],
      ),
    );
  }
}
