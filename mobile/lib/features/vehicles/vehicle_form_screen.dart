import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/models.dart';
import '../../core/format.dart';
import '../../core/labels.dart';
import '../../core/providers.dart';
import '../../core/validation.dart';
import '../../design_system/tokens.dart';
import '../../design_system/widgets.dart';
import '../shared/filter_bar.dart';
import '../shared/form_errors.dart';
import 'vehicle_view_model.dart';

class VehicleFormScreen extends ConsumerWidget {
  const VehicleFormScreen({super.key, this.id});

  final int? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editing = id != null;
    final vehicle = editing ? ref.watch(vehicleProvider(id!)) : null;
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s5),
      children: [
        PageHeader(
          title: editing ? 'Editar veículo' : 'Novo veículo',
          subtitle: Text(vehicle?.value != null ? formatPlate(vehicle!.value!.plate) : 'Preencha os dados do veículo'),
          back: editing ? (to: '/veiculos/$id', label: 'Voltar ao veículo') : (to: '/veiculos', label: 'Veículos'),
        ),
        if (vehicle == null)
          const _VehicleForm()
        else
          AsyncView(
            value: vehicle,
            onRetry: () => ref.invalidate(vehicleProvider(id!)),
            notFound: (title: 'Veículo não encontrado', backTo: '/veiculos', backLabel: 'Ver veículos'),
            builder: (v) => _VehicleForm(key: ValueKey(v.id), vehicle: v),
          ),
      ],
    );
  }
}

class _VehicleForm extends ConsumerStatefulWidget {
  const _VehicleForm({super.key, this.vehicle});

  final VehicleDetails? vehicle;

  @override
  ConsumerState<_VehicleForm> createState() => _VehicleFormState();
}

class _VehicleFormState extends ConsumerState<_VehicleForm> {
  final _form = GlobalKey<FormState>();
  late final _plate = TextEditingController(text: widget.vehicle?.plate);
  late final _brand = TextEditingController(text: widget.vehicle?.brand);
  late final _model = TextEditingController(text: widget.vehicle?.model);
  late final _manufactureYear = TextEditingController(text: widget.vehicle?.manufactureYear.toString());
  late final _modelYear = TextEditingController(text: widget.vehicle?.modelYear.toString());
  late final _odometer = TextEditingController(text: widget.vehicle?.odometerKm.toString());
  late int? _typeId = widget.vehicle?.type.id;
  late VehicleStatus _status = widget.vehicle?.status ?? VehicleStatus.active;
  Map<String, String> _serverErrors = const {};
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_plate, _brand, _model, _manufactureYear, _modelYear, _odometer]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _serverErrors = const {});
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final editing = widget.vehicle != null;
    try {
      final saved = await ref.read(vehicleViewModelProvider).save(
            id: widget.vehicle?.id,
            payload: VehiclePayload(
              plate: editing ? null : _plate.text.trim().replaceAll('-', '').toUpperCase(),
              brand: _brand.text.trim(),
              model: _model.text.trim(),
              typeId: _typeId!,
              manufactureYear: int.parse(_manufactureYear.text),
              modelYear: int.parse(_modelYear.text),
              odometerKm: int.parse(_odometer.text),
              status: _status,
            ),
          );
      if (!mounted) return;
      showToast(context, editing ? 'Veículo atualizado.' : 'Veículo cadastrado.');
      context.go('/veiculos/${saved.id}');
    } catch (e) {
      if (mounted) setState(() => _serverErrors = handleApiError(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = widget.vehicle;
    final types = ref.watch(vehicleTypesProvider).value ?? const <VehicleType>[];
    final selectedType = types.where((t) => t.id == _typeId).firstOrNull;
    final typeLocked = vehicle != null && vehicle.mountedTires > 0;
    final currentYear = DateTime.now().year;
    final digits = [FilteringTextInputFormatter.digitsOnly];

    return AppCard(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FormGrid(
              children: [
                AppTextField(
                  label: 'Placa',
                  required: true,
                  controller: _plate,
                  enabled: vehicle == null,
                  hint: 'ABC1D23',
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [LengthLimitingTextInputFormatter(8)],
                  helper: vehicle != null ? 'A placa identifica o veículo e não pode ser alterada' : 'Padrão antigo ou Mercosul',
                  serverError: _serverErrors['plate'],
                  validator: (v) => plateRegex.hasMatch((v ?? '').trim()) ? null : 'Placa inválida. Use ABC1234 ou ABC1D23',
                ),
                AppTextField(label: 'Marca', required: true, controller: _brand, hint: 'Volkswagen', serverError: _serverErrors['brand'], validator: requiredText('Informe a marca', max: 60)),
                AppTextField(label: 'Modelo', required: true, controller: _model, hint: 'VW 24.280', serverError: _serverErrors['model'], validator: requiredText('Informe o modelo', max: 60)),
                AppSelectField<int>(
                  label: 'Tipo',
                  required: true,
                  placeholder: 'Selecione',
                  value: _typeId,
                  enabled: !typeLocked,
                  options: [for (final t in types) (t.id, '${t.name} (${t.positions.length} pneus)')],
                  helper: typeLocked
                      ? 'Desvincule os pneus para alterar o tipo'
                      : (selectedType != null ? 'Diagrama com ${selectedType.positions.length} posições' : null),
                  validator: (v) => v == null ? 'Selecione o tipo' : null,
                  onChanged: (v) => setState(() => _typeId = v),
                ),
                AppTextField(
                  label: 'Ano de fabricação',
                  required: true,
                  number: true,
                  controller: _manufactureYear,
                  inputFormatters: digits,
                  serverError: _serverErrors['manufactureYear'],
                  validator: numberField(integer: true, min: 1950, minMessage: 'Ano mínimo: 1950', max: currentYear, maxMessage: 'Ano máximo: $currentYear'),
                ),
                AppTextField(
                  label: 'Ano modelo',
                  required: true,
                  number: true,
                  controller: _modelYear,
                  inputFormatters: digits,
                  serverError: _serverErrors['modelYear'],
                  validator: numberField(
                    integer: true,
                    extra: (n) {
                      final made = int.tryParse(_manufactureYear.text);
                      if (made != null && (n < made || n > made + 1)) return 'Deve ser o ano de fabricação ou o seguinte';
                      return null;
                    },
                  ),
                ),
                AppTextField(
                  label: 'Quilometragem',
                  required: true,
                  number: true,
                  suffix: 'km',
                  controller: _odometer,
                  inputFormatters: digits,
                  serverError: _serverErrors['odometerKm'],
                  validator: numberField(
                    integer: true,
                    min: 0,
                    minMessage: 'Não pode ser negativa',
                    max: 9999999,
                    maxMessage: 'Valor muito alto',
                    extra: (n) => vehicle != null && n < vehicle.odometerKm ? 'Não pode ser menor que a atual (${formatKm(vehicle.odometerKm)})' : null,
                  ),
                ),
                AppSelectField<VehicleStatus>(
                  label: 'Status',
                  required: true,
                  value: _status,
                  options: [for (final s in VehicleStatus.values) (s, vehicleStatusLabels[s]!.label)],
                  onChanged: (v) => setState(() => _status = v ?? _status),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s5),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpace.s2,
              children: [
                OutlinedButton(onPressed: _busy ? null : () => context.go(vehicle == null ? '/veiculos' : '/veiculos/${vehicle.id}'), child: const Text('Cancelar')),
                BusyButton(label: vehicle == null ? 'Cadastrar veículo' : 'Salvar alterações', busy: _busy, onPressed: _submit),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
