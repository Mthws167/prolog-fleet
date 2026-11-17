import type { PositionSlot, TireDimension, VehicleDetails } from '@/api/types';

/**
 * Medida dos pneus já aplicados no eixo da posição (pneus de um mesmo eixo devem ter a mesma medida).
 * Com `ignoreSlotTire`, desconsidera o pneu da própria posição: é o caso da substituição, em que ele vai sair.
 */
export function axleDimension(vehicle: VehicleDetails, slot: PositionSlot | null, ignoreSlotTire = false): TireDimension | null {
  if (!slot) return null;
  return (
    vehicle.positions.find(
      (s) => s.tire && s.position.axle === slot.position.axle && !(ignoreSlotTire && s.position.code === slot.position.code),
    )?.tire?.dimension ?? null
  );
}

/**
 * Espelha a regra da API (AXLE_UNBALANCED): os dois lados de um eixo precisam ter a mesma quantidade de pneus,
 * então um desvínculo não pode deixar o eixo mais desbalanceado do que está.
 */
export function unmountUnbalancesAxle(vehicle: VehicleDetails, slot: PositionSlot | null): boolean {
  if (!slot?.tire) return false;
  const onAxle = vehicle.positions.filter((s) => s.tire && s.position.axle === slot.position.axle);
  const left = onAxle.filter((s) => s.position.side === 'LEFT').length;
  const right = onAxle.length - left;
  const leftAfter = slot.position.side === 'LEFT' ? left - 1 : left;
  const rightAfter = slot.position.side === 'RIGHT' ? right - 1 : right;
  return Math.abs(leftAfter - rightAfter) > Math.abs(left - right);
}
