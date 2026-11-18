import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/api/models.dart';
import '../../core/axle_rules.dart';
import '../../core/format.dart';
import '../../core/labels.dart';
import '../../core/providers.dart';
import '../../design_system/tokens.dart';
import '../../design_system/widgets.dart';
import '../shared/filter_bar.dart';
import 'vehicle_view_model.dart';

/// Busca e escolha de um pneu disponível em estoque (vínculo e substituição).
/// Se o eixo já tem medida, lista só pneus dessa medida.
class TirePicker extends ConsumerStatefulWidget {
  const TirePicker({super.key, required this.required, required this.selected, required this.onSelect});

  final TireDimension? required;
  final Tire? selected;
  final ValueChanged<Tire> onSelect;

  @override
  ConsumerState<TirePicker> createState() => _TirePickerState();
}

class _TirePickerState extends ConsumerState<TirePicker> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final d = widget.required;
    final query = (
      search: _search,
      status: TireStatus.available,
      width: d?.width,
      aspectRatio: d?.aspectRatio,
      rim: d?.rim,
      page: 0,
      order: null,
      size: 20,
    );
    final tires = ref.watch(tiresProvider(query));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SearchField(label: 'Buscar pneu', hint: 'Número de fogo ou marca', onChanged: (v) => setState(() => _search = v)),
        const SizedBox(height: AppSpace.s3),
        AsyncView(
          value: tires,
          onRetry: () => ref.invalidate(tiresProvider(query)),
          isEmpty: (p) => p.content.isEmpty,
          empty: EmptyState(
            title: d != null ? 'Nenhum pneu ${d.label} disponível' : 'Nenhum pneu disponível',
            description: 'Cadastre um pneu ou devolva um ao estoque.',
          ),
          builder: (page) => RadioGroup<int>(
            groupValue: widget.selected?.id,
            onChanged: (id) => widget.onSelect(page.content.firstWhere((t) => t.id == id)),
            child: Column(
              children: [
                for (final tire in page.content)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s2),
                    child: RadioListTile<int>(
                      value: tire.id,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        side: BorderSide(color: widget.selected?.id == tire.id ? AppColors.primary : AppColors.border),
                      ),
                      tileColor: widget.selected?.id == tire.id ? AppColors.blue50 : null,
                      title: Text(tire.fireNumber, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${tire.brand} · ${tire.dimension.label}'),
                      secondary: Text('Rec. ${formatPsi(tire.recommendedPressurePsi)}', style: const TextStyle(fontSize: 12, color: AppColors.textSubtle)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Vincula um pneu disponível na posição livre escolhida no diagrama.
class MountTireSheet extends ConsumerStatefulWidget {
  const MountTireSheet({super.key, required this.vehicle, required this.slot});

  final VehicleDetails vehicle;
  final PositionSlot slot;

  @override
  ConsumerState<MountTireSheet> createState() => _MountTireSheetState();
}

class _MountTireSheetState extends ConsumerState<MountTireSheet> {
  Tire? _selected;
  bool _busy = false;

  Future<void> _mount() async {
    setState(() => _busy = true);
    try {
      await ref.read(vehicleViewModelProvider).mount(widget.vehicle.id, _selected!.id, widget.slot.position.code);
      if (!mounted) return;
      Navigator.of(context).pop();
      showToast(context, 'Pneu ${_selected!.fireNumber} vinculado na posição ${widget.slot.position.code}.');
    } catch (e) {
      if (mounted) showToast(context, ApiError.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final required = axleDimension(widget.vehicle, widget.slot);
    return ModalScaffold(
      title: 'Vincular pneu na posição ${widget.slot.position.code}',
      description: required != null
          ? 'O eixo ${widget.slot.position.axle} usa pneus ${required.label}: somente pneus disponíveis dessa medida são listados.'
          : 'Somente pneus disponíveis em estoque podem ser vinculados.',
      busy: _busy,
      actions: [
        OutlinedButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        BusyButton(label: 'Vincular', busy: _busy, onPressed: _selected == null ? null : _mount),
      ],
      child: TirePicker(required: required, selected: _selected, onSelect: (t) => setState(() => _selected = t)),
    );
  }
}

/// Detalhes do pneu aplicado com duas ações: desvincular (com destino) ou substituir na mesma posição.
/// O desvínculo fica bloqueado quando deixaria um lado do eixo com menos pneus (regra P13).
class MountedTireSheet extends ConsumerStatefulWidget {
  const MountedTireSheet({super.key, required this.vehicle, required this.slot});

  final VehicleDetails vehicle;
  final PositionSlot slot;

  @override
  ConsumerState<MountedTireSheet> createState() => _MountedTireSheetState();
}

class _MountedTireSheetState extends ConsumerState<MountedTireSheet> {
  bool _replacing = false;
  TireStatus _destination = TireStatus.available;
  Tire? _replacement;
  bool _busy = false;

  Tire get _tire => widget.slot.tire!;

  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      Navigator.of(context).pop();
      showToast(context, success);
    } catch (e) {
      if (mounted) showToast(context, ApiError.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _destinationField(String label) => AppSelectField<TireStatus>(
        label: label,
        value: _destination,
        options: [for (final e in unmountDestinations.entries) (e.key, e.value)],
        onChanged: (v) => setState(() => _destination = v ?? _destination),
      );

  @override
  Widget build(BuildContext context) {
    final vm = ref.read(vehicleViewModelProvider);
    final slot = widget.slot;
    final code = slot.position.code;

    if (_replacing) {
      final required = axleDimension(widget.vehicle, slot, ignoreSlotTire: true);
      return ModalScaffold(
        title: 'Substituir pneu ${_tire.fireNumber}',
        description: required != null
            ? 'Posição $code. O eixo ${slot.position.axle} usa pneus ${required.label}: somente pneus disponíveis dessa medida são listados.'
            : 'Posição $code. Somente pneus disponíveis em estoque podem ser vinculados.',
        busy: _busy,
        actions: [
          OutlinedButton(onPressed: _busy ? null : () => setState(() => _replacing = false), child: const Text('Voltar')),
          BusyButton(
            label: 'Substituir',
            busy: _busy,
            onPressed: _replacement == null
                ? null
                : () => _run(
                      () => vm.replace(widget.vehicle.id, _tire.id, _replacement!.id, _destination),
                      'Pneu ${_tire.fireNumber} substituído por ${_replacement!.fireNumber} na posição $code.',
                    ),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _destinationField('Destino do pneu ${_tire.fireNumber}'),
            const SizedBox(height: AppSpace.s4),
            TirePicker(required: required, selected: _replacement, onSelect: (t) => setState(() => _replacement = t)),
          ],
        ),
      );
    }

    final blocked = unmountUnbalancesAxle(widget.vehicle, slot);
    return ModalScaffold(
      title: 'Posição $code',
      description: 'Eixo ${slot.position.axle} (${axleTypeLabels[slot.position.axleType]}) · lado ${vehicleSideLabels[slot.position.side]!.toLowerCase()}',
      busy: _busy,
      actions: [
        OutlinedButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Fechar')),
        OutlinedButton(onPressed: _busy ? null : () => setState(() => _replacing = true), child: const Text('Substituir pneu')),
        BusyButton(
          label: 'Desvincular pneu',
          danger: _destination == TireStatus.discarded,
          busy: _busy,
          onPressed: blocked
              ? null
              : () => _run(() => vm.unmount(widget.vehicle.id, _tire.id, _destination), 'Pneu ${_tire.fireNumber} desvinculado da posição $code.'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DescriptionList(
            columns: 2,
            items: [
              (
                'Número de fogo',
                InkWell(
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go('/pneus/${_tire.id}');
                  },
                  child: Text(_tire.fireNumber, style: const TextStyle(color: AppColors.primary, decoration: TextDecoration.underline, fontSize: 15)),
                ),
              ),
              ('Marca', _tire.brand),
              ('Medida', _tire.dimension.label),
              ('Pressão atual', formatPsi(_tire.currentPressurePsi)),
              ('Pressão recomendada', formatPsi(_tire.recommendedPressurePsi)),
              ('Aplicado em', formatDateTime(slot.mountedAt)),
            ],
          ),
          const SizedBox(height: AppSpace.s5),
          _destinationField('Destino do pneu ao sair da posição'),
          if (blocked) ...[
            const SizedBox(height: AppSpace.s4),
            Notice(
              child: Text.rich(
                TextSpan(
                  text: 'Os dois lados do eixo ${slot.position.axle} precisam ter a mesma quantidade de pneus, então este pneu não pode só ser desvinculado. Para trocá-lo, use ',
                  children: const [TextSpan(text: 'Substituir pneu', style: TextStyle(fontWeight: FontWeight.w700)), TextSpan(text: '.')],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
