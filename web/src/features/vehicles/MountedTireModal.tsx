import { useState } from 'react';
import { Link } from 'react-router-dom';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { vehicleApi } from '@/api/endpoints';
import { ApiError } from '@/api/http';
import type { PositionSlot, TireStatus, VehicleDetails } from '@/api/types';
import { Button, DescriptionList, Modal, SelectField, useToast } from '@/design-system';
import { formatDateTime, formatPsi } from '@/lib/format';
import { axleType, vehicleSide } from '@/lib/labels';
import { queryKeys } from '@/lib/queryKeys';

type Destination = Exclude<TireStatus, 'IN_USE'>;

const DESTINATIONS = [
  { value: 'AVAILABLE', label: 'Voltar ao estoque (disponível)' },
  { value: 'UNDER_ANALYSIS', label: 'Enviar para análise (recapadora)' },
  { value: 'DISCARDED', label: 'Descartar' },
];

/** Detalhes do pneu aplicado na posição e ação de desvincular com destino escolhido. */
export function MountedTireModal({ vehicle, slot, onClose }: { vehicle: VehicleDetails; slot: PositionSlot | null; onClose: () => void }) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const [destination, setDestination] = useState<Destination>('AVAILABLE');
  const tire = slot?.tire;

  const mutation = useMutation({
    mutationFn: () => vehicleApi.unmountTire(vehicle.id, tire!.id, destination),
    onSuccess: (updated) => {
      queryClient.setQueryData(queryKeys.vehicle(vehicle.id), updated);
      queryClient.invalidateQueries({ queryKey: queryKeys.tiresAll });
      toast.success(`Pneu ${tire?.fireNumber} desvinculado da posição ${slot?.position.code}.`);
      close();
    },
    onError: (error) => toast.error(ApiError.from(error).message),
  });

  function close() {
    setDestination('AVAILABLE');
    onClose();
  }

  return (
    <Modal
      open={Boolean(slot && tire)}
      onClose={close}
      busy={mutation.isPending}
      title={`Posição ${slot?.position.code ?? ''}`}
      description={slot ? `Eixo ${slot.position.axle} (${axleType[slot.position.axleType]}) · lado ${vehicleSide[slot.position.side].toLowerCase()}` : undefined}
      footer={
        <>
          <Button variant="secondary" onClick={close} disabled={mutation.isPending}>
            Fechar
          </Button>
          <Button variant={destination === 'DISCARDED' ? 'danger' : 'primary'} onClick={() => mutation.mutate()} loading={mutation.isPending}>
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
          <SelectField label="Destino do pneu ao desvincular" options={DESTINATIONS} value={destination} onChange={(e) => setDestination(e.target.value as Destination)} />
        </div>
      )}
    </Modal>
  );
}
