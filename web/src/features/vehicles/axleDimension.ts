import type { PositionSlot, TireDimension, VehicleDetails } from '@/api/types';

/** Medida dos pneus já aplicados no eixo da posição (pneus de um mesmo eixo devem ter a mesma medida). */
export function axleDimension(vehicle: VehicleDetails, slot: PositionSlot | null): TireDimension | null {
  if (!slot) return null;
  return vehicle.positions.find((s) => s.tire && s.position.axle === slot.position.axle)?.tire?.dimension ?? null;
}
