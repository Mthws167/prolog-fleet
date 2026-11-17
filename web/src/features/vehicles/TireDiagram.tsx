import clsx from 'clsx';
import { Plus } from 'lucide-react';
import type { PositionSlot } from '@/api/types';
import { formatPsi } from '@/lib/format';
import { axleType } from '@/lib/labels';
import styles from './TireDiagram.module.css';

interface TireDiagramProps {
  slots: PositionSlot[];
  onSelect: (slot: PositionSlot) => void;
}

function positionLabel(slot: PositionSlot, dual: boolean) {
  const side = slot.position.side === 'LEFT' ? 'esquerdo' : 'direito';
  const place = dual ? (slot.position.index === 1 ? ' externo' : ' interno') : '';
  return `Eixo ${slot.position.axle} ${side}${place}`;
}

/**
 * Diagrama do veículo visto de cima, frente para cima. Cada eixo mostra os pneus do lado esquerdo
 * (externo → interno), a barra do eixo e o lado direito (interno → externo).
 */
export function TireDiagram({ slots, onSelect }: TireDiagramProps) {
  const axles = [...new Set(slots.map((s) => s.position.axle))].sort((a, b) => a - b);

  return (
    <div className={styles.diagram}>
      <p className={styles.front}>Frente</p>
      <ol className={styles.axles}>
        {axles.map((axle) => {
          const onAxle = slots.filter((s) => s.position.axle === axle);
          const dual = onAxle.some((s) => s.position.index > 1);
          const left = onAxle.filter((s) => s.position.side === 'LEFT').sort((a, b) => a.position.index - b.position.index);
          const right = onAxle.filter((s) => s.position.side === 'RIGHT').sort((a, b) => b.position.index - a.position.index);
          return (
            <li key={axle} className={styles.axle}>
              <span className={styles.axleLabel}>
                Eixo {axle} · {axleType[onAxle[0].position.axleType]}
              </span>
              <div className={styles.row}>
                <div className={styles.side}>
                  {left.map((slot) => (
                    <Slot key={slot.position.code} slot={slot} label={positionLabel(slot, dual)} onSelect={onSelect} />
                  ))}
                </div>
                <span className={styles.bar} aria-hidden="true" />
                <div className={styles.side}>
                  {right.map((slot) => (
                    <Slot key={slot.position.code} slot={slot} label={positionLabel(slot, dual)} onSelect={onSelect} />
                  ))}
                </div>
              </div>
            </li>
          );
        })}
      </ol>
      <div className={styles.legend}>
        <span><i className={clsx(styles.swatch, styles.swatchFilled)} /> Pneu aplicado</span>
        <span><i className={styles.swatch} /> Posição livre</span>
      </div>
    </div>
  );
}

function Slot({ slot, label, onSelect }: { slot: PositionSlot; label: string; onSelect: (slot: PositionSlot) => void }) {
  const tire = slot.tire;
  return (
    <button
      type="button"
      className={clsx(styles.slot, tire && styles.filled)}
      onClick={() => onSelect(slot)}
      aria-label={tire ? `${label}, posição ${slot.position.code}: pneu ${tire.fireNumber}. Ver detalhes` : `${label}, posição ${slot.position.code}: livre. Vincular pneu`}
    >
      <span className={styles.code}>{slot.position.code}</span>
      {tire ? (
        <>
          <span className={styles.fire}>{tire.fireNumber}</span>
          <span className={styles.psi}>{formatPsi(tire.currentPressurePsi)}</span>
        </>
      ) : (
        <Plus size={18} aria-hidden="true" />
      )}
    </button>
  );
}
