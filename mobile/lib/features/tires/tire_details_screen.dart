import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/api/models.dart';
import '../../core/format.dart';
import '../../core/labels.dart';
import '../../core/providers.dart';
import '../../core/validation.dart';
import '../../design_system/data_list.dart';
import '../../design_system/tokens.dart';
import '../../design_system/widgets.dart';
import '../shared/form_errors.dart';
import 'tire_view_model.dart';

class TireDetailsScreen extends ConsumerWidget {
  const TireDetailsScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(tireProvider(id));
    return AsyncView(
      value: details,
      onRetry: () => ref.invalidate(tireProvider(id)),
      notFound: (title: 'Pneu não encontrado', backTo: '/pneus', backLabel: 'Ver pneus'),
      builder: (d) {
        final t = d.tire;
        return ListView(
          padding: const EdgeInsets.all(AppSpace.s5),
          children: [
            PageHeader(
              back: (to: '/pneus', label: 'Pneus'),
              title: t.fireNumber,
              subtitle: Wrap(
                spacing: AppSpace.s2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [Text('${t.brand} · ${t.dimension.label}'), StatusBadge(tireStatusLabels[t.status]!)],
              ),
              // Descartado é estado final: sem edição, pressão nem movimentação.
              actions: t.status == TireStatus.discarded
                  ? const []
                  : [
                      OutlinedButton.icon(onPressed: () => context.go('/pneus/${t.id}/editar'), icon: const Icon(Icons.edit_outlined), label: const Text('Editar')),
                      OutlinedButton.icon(
                        onPressed: () => showAppModal<void>(context, builder: (_) => _PressureSheet(tire: t)),
                        icon: const Icon(Icons.speed),
                        label: const Text('Registrar pressão'),
                      ),
                      if (t.status != TireStatus.inUse)
                        FilledButton.icon(
                          onPressed: () => showAppModal<void>(context, builder: (_) => _StatusSheet(tire: t)),
                          icon: const Icon(Icons.swap_horiz),
                          label: const Text('Movimentar'),
                        ),
                    ],
            ),
            AppCard(
              title: 'Dados do pneu',
              child: DescriptionList(
                items: [
                  ('Número de fogo', t.fireNumber),
                  ('Marca', t.brand),
                  ('Medida', t.dimension.label),
                  ('Custo de aquisição', formatCurrency(t.acquisitionCost)),
                  ('Pressão recomendada', formatPsi(t.recommendedPressurePsi)),
                  ('Pressão atual', formatPsi(t.currentPressurePsi)),
                  ('Última medição', formatDateTime(t.pressureMeasuredAt)),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s5),
            AppCard(
              title: 'Aplicação atual',
              child: d.currentMounting == null
                  ? const Text(
                      'Este pneu não está aplicado em nenhum veículo. Para aplicá-lo, abra o veículo e escolha uma posição livre no diagrama.',
                      style: TextStyle(color: AppColors.textMuted),
                    )
                  : DescriptionList(
                      items: [
                        (
                          'Veículo',
                          InkWell(
                            onTap: () => context.go('/veiculos/${d.currentMounting!.vehicleId}'),
                            child: Text(
                              formatPlate(d.currentMounting!.vehiclePlate),
                              style: const TextStyle(color: AppColors.primary, decoration: TextDecoration.underline, fontSize: 15),
                            ),
                          ),
                        ),
                        ('Posição', d.currentMounting!.positionCode),
                        ('Aplicado em', formatDateTime(d.currentMounting!.mountedAt)),
                      ],
                    ),
            ),
            const SizedBox(height: AppSpace.s5),
            AppCard(
              title: 'Histórico de aplicações',
              padded: false,
              child: d.history.isEmpty
                  ? const EmptyState(title: 'Sem aplicações', description: 'O pneu ainda não foi vinculado a nenhum veículo.')
                  : DataList<TireMounting>(
                      semanticLabel: 'Histórico de aplicações do pneu',
                      items: d.history,
                      onTap: (m) => context.go('/veiculos/${m.vehicleId}'),
                      columns: [
                        DataColumn2(header: 'Veículo', primary: true, cell: (m) => Text(formatPlate(m.vehiclePlate))),
                        DataColumn2(header: 'Posição', cell: (m) => Text(m.positionCode)),
                        DataColumn2(header: 'Aplicado em', cell: (m) => Text(formatDateTime(m.mountedAt))),
                        DataColumn2(header: 'Removido em', cell: (m) => Text(m.unmountedAt == null ? 'Em uso' : formatDateTime(m.unmountedAt))),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _PressureSheet extends ConsumerStatefulWidget {
  const _PressureSheet({required this.tire});

  final Tire tire;

  @override
  ConsumerState<_PressureSheet> createState() => _PressureSheetState();
}

class _PressureSheetState extends ConsumerState<_PressureSheet> {
  final _form = GlobalKey<FormState>();
  final _value = TextEditingController();
  Map<String, String> _serverErrors = const {};
  bool _busy = false;

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _serverErrors = const {});
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(tireViewModelProvider).registerPressure(widget.tire.id, parseNumber(_value.text)!.toDouble());
      if (!mounted) return;
      Navigator.of(context).pop();
      showToast(context, 'Pressão registrada.');
    } catch (e) {
      if (mounted) setState(() => _serverErrors = handleApiError(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ModalScaffold(
      title: 'Registrar pressão',
      description: 'Recomendada: ${formatPsi(widget.tire.recommendedPressurePsi)}',
      busy: _busy,
      actions: [
        OutlinedButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        BusyButton(label: 'Registrar', busy: _busy, onPressed: _submit),
      ],
      child: Form(
        key: _form,
        child: AppTextField(
          label: 'Pressão medida',
          required: true,
          number: true,
          decimal: true,
          suffix: 'PSI',
          autofocus: true,
          controller: _value,
          serverError: _serverErrors['pressurePsi'],
          onSubmitted: (_) => _submit(),
          validator: numberField(min: 0, minMessage: 'Mínimo 0', max: 200, maxMessage: 'Máximo 200 PSI'),
        ),
      ),
    );
  }
}

class _StatusSheet extends ConsumerStatefulWidget {
  const _StatusSheet({required this.tire});

  final Tire tire;

  @override
  ConsumerState<_StatusSheet> createState() => _StatusSheetState();
}

class _StatusSheetState extends ConsumerState<_StatusSheet> {
  static const _options = {
    TireStatus.available: 'Disponível (estoque)',
    TireStatus.underAnalysis: 'Em análise (recapadora)',
    TireStatus.discarded: 'Descartado (definitivo)',
  };

  late final _available = _options.entries.where((e) => e.key != widget.tire.status).toList();
  late TireStatus _target = _available.first.key;
  bool _busy = false;

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      await ref.read(tireViewModelProvider).changeStatus(widget.tire.id, _target);
      if (!mounted) return;
      Navigator.of(context).pop();
      showToast(context, 'Pneu movido para "${tireStatusLabels[_target]!.label}".');
    } catch (e) {
      if (mounted) showToast(context, ApiError.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ModalScaffold(
      title: 'Movimentar pneu',
      description: 'Pneus em uso só mudam de situação ao serem desvinculados do veículo.',
      busy: _busy,
      actions: [
        OutlinedButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        BusyButton(label: 'Confirmar', danger: _target == TireStatus.discarded, busy: _busy, onPressed: _submit),
      ],
      child: AppSelectField<TireStatus>(
        label: 'Nova situação',
        value: _target,
        options: [for (final e in _available) (e.key, e.value)],
        helper: _target == TireStatus.discarded ? 'O descarte é definitivo: o pneu não poderá mais ser alterado.' : null,
        onChanged: (v) => setState(() => _target = v ?? _target),
      ),
    );
  }
}
