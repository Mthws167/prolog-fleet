import { useState } from 'react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { vehicleApi } from '@/api/endpoints';
import { ApiError } from '@/api/http';
import type { PositionSlot, Tire, VehicleDetails } from '@/api/types';
import { Button, Modal, useToast } from '@/design-system';
import { queryKeys } from '@/lib/queryKeys';
import { axleDimension } from './axleDimension';
import { TirePicker } from './TirePicker';

interface MountTireModalProps {
  vehicle: VehicleDetails;
  slot: PositionSlot | null;
  onClose: () => void;
}

/**
 * Escolhe um pneu disponível em estoque para a posição livre selecionada no diagrama.
 * Se o eixo já tem pneus, lista apenas pneus da mesma medida.
 */
export function MountTireModal({ vehicle, slot, onClose }: MountTireModalProps) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const [selected, setSelected] = useState<Tire | null>(null);
  const required = axleDimension(vehicle, slot);

  const mutation = useMutation({
    mutationFn: () => vehicleApi.mountTire(vehicle.id, selected!.id, slot!.position.code),
    onSuccess: (updated) => {
      queryClient.setQueryData(queryKeys.vehicle(vehicle.id), updated);
      queryClient.invalidateQueries({ queryKey: queryKeys.tiresAll });
      toast.success(`Pneu ${selected?.fireNumber} vinculado na posição ${slot?.position.code}.`);
      close();
    },
    onError: (error) => toast.error(ApiError.from(error).message),
  });

  function close() {
    setSelected(null);
    onClose();
  }

  return (
    <Modal
      open={Boolean(slot)}
      onClose={close}
      busy={mutation.isPending}
      title={`Vincular pneu na posição ${slot?.position.code ?? ''}`}
      description={
        required
          ? `O eixo ${slot?.position.axle} usa pneus ${required.label}: somente pneus disponíveis dessa medida são listados.`
          : 'Somente pneus disponíveis em estoque podem ser vinculados.'
      }
      footer={
        <>
          <Button variant="secondary" onClick={close} disabled={mutation.isPending}>
            Cancelar
          </Button>
          <Button onClick={() => mutation.mutate()} disabled={!selected} loading={mutation.isPending}>
            Vincular
          </Button>
        </>
      }
    >
      <TirePicker required={required} selected={selected} onSelect={setSelected} />
    </Modal>
  );
}
