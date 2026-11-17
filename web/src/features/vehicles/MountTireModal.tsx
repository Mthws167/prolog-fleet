import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { tireApi, vehicleApi } from '@/api/endpoints';
import { ApiError } from '@/api/http';
import type { PositionSlot, Tire, VehicleDetails } from '@/api/types';
import { Button, EmptyState, LoadingState, Modal, TextField, useToast } from '@/design-system';
import { useDebouncedValue } from '@/hooks/useDebouncedValue';
import { formatPsi } from '@/lib/format';
import { queryKeys } from '@/lib/queryKeys';
import { axleDimension } from './axleDimension';
import styles from './VehicleModals.module.css';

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
  const [search, setSearch] = useState('');
  const [selected, setSelected] = useState<Tire | null>(null);
  const debounced = useDebouncedValue(search);
  const required = axleDimension(vehicle, slot);
  const params = {
    status: 'AVAILABLE' as const,
    search: debounced,
    size: 20,
    width: required?.width,
    aspectRatio: required?.aspectRatio,
    rim: required?.rim,
  };
  const tires = useQuery({ queryKey: queryKeys.tires(params), queryFn: () => tireApi.list(params), enabled: Boolean(slot) });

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
    setSearch('');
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
      <TextField label="Buscar pneu" placeholder="Número de fogo ou marca" type="search" value={search} onChange={(e) => setSearch(e.target.value)} data-autofocus />
      <div className={styles.listArea}>
        {tires.isLoading ? (
          <LoadingState label="Buscando pneus..." />
        ) : tires.isError ? (
          <p className={styles.error}>{ApiError.from(tires.error).message}</p>
        ) : tires.data?.content.length === 0 ? (
          <EmptyState
            title={required ? `Nenhum pneu ${required.label} disponível` : 'Nenhum pneu disponível'}
            description="Cadastre um pneu ou devolva um ao estoque."
          />
        ) : (
          <fieldset className={styles.options}>
            <legend className="visually-hidden">Pneus disponíveis</legend>
            {tires.data?.content.map((tire) => (
              <label key={tire.id} className={styles.option} data-checked={selected?.id === tire.id}>
                <input type="radio" name="tire" value={tire.id} checked={selected?.id === tire.id} onChange={() => setSelected(tire)} />
                <span className={styles.optionMain}>
                  <strong>{tire.fireNumber}</strong>
                  <span>
                    {tire.brand} · {tire.dimension.label}
                  </span>
                </span>
                <span className={styles.optionMeta}>Rec. {formatPsi(tire.recommendedPressurePsi)}</span>
              </label>
            ))}
          </fieldset>
        )}
      </div>
    </Modal>
  );
}
