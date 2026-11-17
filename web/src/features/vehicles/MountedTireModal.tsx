import { useState } from 'react';
import { Link } from 'react-router-dom';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { vehicleApi } from '@/api/endpoints';
import { ApiError } from '@/api/http';
import type { PositionSlot, Tire, TireStatus, VehicleDetails } from '@/api/types';
import { Button, DescriptionList, Modal, SelectField, useToast } from '@/design-system';
import { formatDateTime, formatPsi } from '@/lib/format';
import { axleType, vehicleSide } from '@/lib/labels';
import { queryKeys } from '@/lib/queryKeys';
import { axleDimension, unmountUnbalancesAxle } from './axleDimension';
import { TirePicker } from './TirePicker';
import styles from './VehicleModals.module.css';

type Destination = Exclude<TireStatus, 'IN_USE'>;
type Mode = 'details' | 'replace';

const DESTINATIONS = [
  { value: 'AVAILABLE', label: 'Voltar ao estoque (disponível)' },
  { value: 'UNDER_ANALYSIS', label: 'Enviar para análise (recapadora)' },
  { value: 'DISCARDED', label: 'Descartar' },
];

/**
 * Detalhes do pneu aplicado na posição, com duas ações: desvincular (com destino escolhido) ou substituir
 * por outro pneu na mesma posição. O desvínculo fica bloqueado quando deixaria um lado do eixo com menos
 * pneus que o outro; nesse caso a troca é feita pela substituição.
 */
export function MountedTireModal({ vehicle, slot, onClose }: { vehicle: VehicleDetails; slot: PositionSlot | null; onClose: () => void }) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const [mode, setMode] = useState<Mode>('details');
  const [destination, setDestination] = useState<Destination>('AVAILABLE');
  const [replacement, setReplacement] = useState<Tire | null>(null);
  const tire = slot?.tire;
  const blocked = unmountUnbalancesAxle(vehicle, slot);
  const required = axleDimension(vehicle, slot, true);

  function onSuccess(updated: VehicleDetails, message: string) {
    queryClient.setQueryData(queryKeys.vehicle(vehicle.id), updated);
    queryClient.invalidateQueries({ queryKey: queryKeys.tiresAll });
    toast.success(message);
    close();
  }

  const unmount = useMutation({
    mutationFn: () => vehicleApi.unmountTire(vehicle.id, tire!.id, destination),
    onSuccess: (updated) => onSuccess(updated, `Pneu ${tire?.fireNumber} desvinculado da posição ${slot?.position.code}.`),
    onError: (error) => toast.error(ApiError.from(error).message),
  });

  const replace = useMutation({
    mutationFn: () => vehicleApi.replaceTire(vehicle.id, tire!.id, replacement!.id, destination),
    onSuccess: (updated) =>
      onSuccess(updated, `Pneu ${tire?.fireNumber} substituído por ${replacement?.fireNumber} na posição ${slot?.position.code}.`),
    onError: (error) => toast.error(ApiError.from(error).message),
  });

  const busy = unmount.isPending || replace.isPending;

  function close() {
    setMode('details');
    setDestination('AVAILABLE');
    setReplacement(null);
    onClose();
  }

  const positionLabel = slot
    ? `Eixo ${slot.position.axle} (${axleType[slot.position.axleType]}) · lado ${vehicleSide[slot.position.side].toLowerCase()}`
    : undefined;

  if (mode === 'replace') {
    return (
      <Modal
        open={Boolean(slot && tire)}
        onClose={close}
        busy={busy}
        title={`Substituir pneu ${tire?.fireNumber ?? ''}`}
        description={
          required
            ? `Posição ${slot?.position.code}. O eixo ${slot?.position.axle} usa pneus ${required.label}: somente pneus disponíveis dessa medida são listados.`
            : `Posição ${slot?.position.code}. Somente pneus disponíveis em estoque podem ser vinculados.`
        }
        footer={
          <>
            <Button variant="secondary" onClick={() => setMode('details')} disabled={busy}>
              Voltar
            </Button>
            <Button onClick={() => replace.mutate()} disabled={!replacement} loading={replace.isPending}>
              Substituir
            </Button>
          </>
        }
      >
        <SelectField
          label={`Destino do pneu ${tire?.fireNumber ?? ''}`}
          options={DESTINATIONS}
          value={destination}
          onChange={(e) => setDestination(e.target.value as Destination)}
        />
        <div className={styles.listArea}>
          <TirePicker required={required} selected={replacement} onSelect={setReplacement} />
        </div>
      </Modal>
    );
  }

  return (
    <Modal
      open={Boolean(slot && tire)}
      onClose={close}
      busy={busy}
      title={`Posição ${slot?.position.code ?? ''}`}
      description={positionLabel}
      footer={
        <>
          <Button variant="secondary" onClick={close} disabled={busy}>
            Fechar
          </Button>
          <Button variant="secondary" onClick={() => setMode('replace')} disabled={busy}>
            Substituir pneu
          </Button>
          <Button
            variant={destination === 'DISCARDED' ? 'danger' : 'primary'}
            onClick={() => unmount.mutate()}
            loading={unmount.isPending}
            disabled={blocked}
          >
            Desvincular pneu
          </Button>
        </>
      }
    >
      {tire && (
        <div style={{ display: 'flex', flexDirection: 'column', gap: 'var(--space-5)' }}>
          <DescriptionList
            items={[
              { label: 'Número de fogo', value: <Link to={`/pneus/${tire.id}`}>{tire.fireNumber}</Link> },
              { label: 'Marca', value: tire.brand },
              { label: 'Medida', value: tire.dimension.label },
              { label: 'Pressão atual', value: formatPsi(tire.currentPressurePsi) },
              { label: 'Pressão recomendada', value: formatPsi(tire.recommendedPressurePsi) },
              { label: 'Aplicado em', value: formatDateTime(slot?.mountedAt) },
            ]}
          />
          <SelectField label="Destino do pneu ao sair da posição" options={DESTINATIONS} value={destination} onChange={(e) => setDestination(e.target.value as Destination)} />
          {blocked && (
            <p className={styles.notice} role="note">
              Os dois lados do eixo {slot?.position.axle} precisam ter a mesma quantidade de pneus, então este pneu não pode
              só ser desvinculado. Para trocá-lo, use <strong>Substituir pneu</strong>.
            </p>
          )}
        </div>
      )}
    </Modal>
  );
}
