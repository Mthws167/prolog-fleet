import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/format.dart';
import '../../core/labels.dart';
import '../../design_system/tokens.dart';

/// Diagrama de pneus no padrão do enunciado: por eixo, lado esquerdo (externo → interno), barra do eixo
/// e lado direito (interno → externo). Posições livres aparecem tracejadas.
class TireDiagram extends StatelessWidget {
  const TireDiagram({super.key, required this.slots, required this.onSelect});

  final List<PositionSlot> slots;
  final ValueChanged<PositionSlot> onSelect;

  static String positionLabel(PositionSlot slot, bool dual) {
    final side = slot.position.side == VehicleSide.left ? 'esquerdo' : 'direito';
    final place = dual ? (slot.position.index == 1 ? ' externo' : ' interno') : '';
    return 'Eixo ${slot.position.axle} $side$place';
  }

  @override
  Widget build(BuildContext context) {
    final axles = {for (final s in slots) s.position.axle}.toList()..sort();
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(999)),
          child: const Text('FRENTE', style: TextStyle(fontSize: 11, letterSpacing: 1.2, color: AppColors.blue700, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: AppSpace.s3),
        Container(
          padding: const EdgeInsets.all(AppSpace.s3),
          decoration: BoxDecoration(color: AppColors.blue50, borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: AppColors.blue100)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final axle in axles) _axle(axle),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s3),
        const Wrap(
          spacing: AppSpace.s4,
          children: [
            _Legend(filled: true, label: 'Pneu aplicado'),
            _Legend(filled: false, label: 'Posição livre'),
          ],
        ),
      ],
    );
  }

  Widget _axle(int axle) {
    final onAxle = slots.where((s) => s.position.axle == axle).toList();
    final dual = onAxle.any((s) => s.position.index > 1);
    final left = onAxle.where((s) => s.position.side == VehicleSide.left).toList()..sort((a, b) => a.position.index - b.position.index);
    final right = onAxle.where((s) => s.position.side == VehicleSide.right).toList()..sort((a, b) => b.position.index - a.position.index);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
      child: Column(
        children: [
          Text('Eixo $axle · ${axleTypeLabels[onAxle.first.position.axleType]}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          const SizedBox(height: AppSpace.s1),
          LayoutBuilder(
            builder: (context, c) {
              // Tamanho do pneu se ajusta à largura disponível (equivale ao clamp() do CSS): a linha do eixo
              // sempre cabe, inclusive com rodado duplo num celular pequeno.
              final perSide = dual ? 2 : 1;
              final bar = dual ? 20.0 : 48.0;
              final size = ((c.maxWidth - bar - 12) / (perSide * 2) - 6).clamp(34.0, 92.0);
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final s in left) _Slot(slot: s, label: positionLabel(s, dual), size: size, onTap: () => onSelect(s)),
                  Container(
                    width: bar,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(color: AppColors.blue300, borderRadius: BorderRadius.circular(3)),
                  ),
                  for (final s in right) _Slot(slot: s, label: positionLabel(s, dual), size: size, onTap: () => onSelect(s)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({required this.slot, required this.label, required this.size, required this.onTap});

  final PositionSlot slot;
  final String label;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tire = slot.tire;
    final semantics = tire != null
        ? '$label, posição ${slot.position.code}: pneu ${tire.fireNumber}. Ver detalhes'
        : '$label, posição ${slot.position.code}: livre. Vincular pneu';
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Semantics(
        button: true,
        label: semantics,
        excludeSemantics: true,
        child: Material(
          color: tire != null ? AppColors.blue700 : AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: tire != null ? BorderSide.none : const BorderSide(color: AppColors.blue300, width: 1.5),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size * 1.05,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(child: Text(slot.position.code, style: TextStyle(fontWeight: FontWeight.w700, color: tire != null ? AppColors.white : AppColors.blue700))),
                  if (tire != null) ...[
                    FittedBox(child: Text(tire.fireNumber, style: const TextStyle(color: AppColors.cyan500, fontSize: 12, fontWeight: FontWeight.w600))),
                    FittedBox(child: Text(formatPsi(tire.currentPressurePsi), style: const TextStyle(color: AppColors.blue200, fontSize: 10))),
                  ] else
                    const Icon(Icons.add, size: 18, color: AppColors.blue500),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.filled, required this.label});

  final bool filled;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: filled ? AppColors.blue700 : AppColors.white,
              borderRadius: BorderRadius.circular(3),
              border: filled ? null : Border.all(color: AppColors.blue300),
            ),
          ),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ],
      );
}
