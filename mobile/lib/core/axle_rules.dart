import 'api/models.dart';

/// Medida dos pneus já aplicados no eixo da posição (pneus de um mesmo eixo têm a mesma medida, ADR-021).
/// Com [ignoreSlotTire], desconsidera o pneu da própria posição: é o caso da substituição, em que ele vai sair.
TireDimension? axleDimension(VehicleDetails vehicle, PositionSlot? slot, {bool ignoreSlotTire = false}) {
  if (slot == null) return null;
  for (final s in vehicle.positions) {
    final sameSlot = s.position.code == slot.position.code;
    if (s.tire != null && s.position.axle == slot.position.axle && !(ignoreSlotTire && sameSlot)) return s.tire!.dimension;
  }
  return null;
}

/// Espelha a regra da API (AXLE_UNBALANCED, ADR-025): os dois lados de um eixo precisam ter a mesma quantidade
/// de pneus, então um desvínculo não pode deixar o eixo mais desbalanceado do que está.
bool unmountUnbalancesAxle(VehicleDetails vehicle, PositionSlot? slot) {
  if (slot?.tire == null) return false;
  final onAxle = vehicle.positions.where((s) => s.tire != null && s.position.axle == slot!.position.axle);
  final left = onAxle.where((s) => s.position.side == VehicleSide.left).length;
  final right = onAxle.length - left;
  final leftAfter = slot!.position.side == VehicleSide.left ? left - 1 : left;
  final rightAfter = slot.position.side == VehicleSide.right ? right - 1 : right;
  return (leftAfter - rightAfter).abs() > (left - right).abs();
}
