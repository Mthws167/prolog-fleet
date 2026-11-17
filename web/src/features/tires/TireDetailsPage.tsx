import { useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { ArrowRightLeft, Gauge, Pencil } from 'lucide-react';
import { tireApi } from '@/api/endpoints';
import { ApiError } from '@/api/http';
import type { TireDetails, TireMounting, TireStatus } from '@/api/types';
import { Button, ButtonLink, Card, DataTable, DescriptionList, EmptyState, Modal, PageHeader, SelectField, TextField, useToast, type Column } from '@/design-system';
import { QueryState } from '@/components/QueryState';
import { StatusBadge } from '@/components/StatusBadge';
import { applyApiErrors } from '@/lib/forms';
import { formatCurrency, formatDateTime, formatPlate, formatPsi } from '@/lib/format';
import { tireStatus } from '@/lib/labels';
import { queryKeys } from '@/lib/queryKeys';
import { numberField } from '@/lib/validation';
import grid from '@/components/Grid.module.css';

const historyColumns: Column<TireMounting>[] = [
  { key: 'vehicle', header: 'Veículo', primary: true, render: (m) => formatPlate(m.vehiclePlate) },
  { key: 'position', header: 'Posição', render: (m) => m.positionCode },
  { key: 'mounted', header: 'Aplicado em', render: (m) => formatDateTime(m.mountedAt) },
  { key: 'unmounted', header: 'Removido em', render: (m) => (m.unmountedAt ? formatDateTime(m.unmountedAt) : 'Em uso') },
];

export default function TireDetailsPage() {
  const id = Number(useParams().id);
  const query = useQuery({ queryKey: queryKeys.tire(id), queryFn: () => tireApi.get(id) });
  const [modal, setModal] = useState<'pressure' | 'status' | null>(null);
  const data = query.data;

  return (
    <QueryState
      isLoading={query.isLoading}
      isError={query.isError}
      error={query.error}
      onRetry={() => query.refetch()}
      notFound={{ title: 'Pneu não encontrado', backTo: '/pneus', backLabel: 'Ver pneus' }}
    >
      {data && (
        <div className={grid.stack}>
          <PageHeader
            back={{ to: '/pneus', label: 'Pneus' }}
            title={data.tire.fireNumber}
            subtitle={
              <>
                <span>
                  {data.tire.brand} · {data.tire.dimension.label}
                </span>
                <StatusBadge map={tireStatus} value={data.tire.status} />
              </>
            }
            actions={
              data.tire.status !== 'DISCARDED' && (
                <>
                  <ButtonLink to={`/pneus/${id}/editar`} variant="secondary" icon={<Pencil size={18} />}>
                    Editar
                  </ButtonLink>
                  <Button variant="secondary" icon={<Gauge size={18} />} onClick={() => setModal('pressure')}>
                    Registrar pressão
                  </Button>
                  {data.tire.status !== 'IN_USE' && (
                    <Button icon={<ArrowRightLeft size={18} />} onClick={() => setModal('status')}>
                      Movimentar
                    </Button>
                  )}
                </>
              )
            }
          />

          <Card title="Dados do pneu">
            <DescriptionList
              items={[
                { label: 'Número de fogo', value: data.tire.fireNumber },
                { label: 'Marca', value: data.tire.brand },
                { label: 'Medida', value: data.tire.dimension.label },
                { label: 'Custo de aquisição', value: formatCurrency(data.tire.acquisitionCost) },
                { label: 'Pressão recomendada', value: formatPsi(data.tire.recommendedPressurePsi) },
                { label: 'Pressão atual', value: formatPsi(data.tire.currentPressurePsi) },
                { label: 'Última medição', value: formatDateTime(data.tire.pressureMeasuredAt) },
              ]}
            />
          </Card>

          <Card title="Aplicação atual">
            {data.currentMounting ? (
              <DescriptionList
                items={[
                  { label: 'Veículo', value: <Link to={`/veiculos/${data.currentMounting.vehicleId}`}>{formatPlate(data.currentMounting.vehiclePlate)}</Link> },
                  { label: 'Posição', value: data.currentMounting.positionCode },
                  { label: 'Aplicado em', value: formatDateTime(data.currentMounting.mountedAt) },
                ]}
              />
            ) : (
              <p>Este pneu não está aplicado em nenhum veículo. Para aplicá-lo, abra o veículo e escolha uma posição livre no diagrama.</p>
            )}
          </Card>

          <Card title="Histórico de aplicações" padded={false}>
            {data.history.length === 0 ? (
              <EmptyState title="Sem histórico" description="O pneu ainda não foi aplicado em nenhum veículo." />
            ) : (
              <DataTable caption="Histórico de aplicações do pneu" columns={historyColumns} rows={data.history} rowKey={(m) => `${m.vehicleId}-${m.mountedAt}`} rowHref={(m) => `/veiculos/${m.vehicleId}`} />
            )}
          </Card>

          <PressureModal open={modal === 'pressure'} details={data} onClose={() => setModal(null)} />
          <StatusModal open={modal === 'status'} details={data} onClose={() => setModal(null)} />
        </div>
      )}
    </QueryState>
  );
}

const pressureSchema = z.object({ pressurePsi: numberField(z.number().min(0, 'Mínimo 0').max(200, 'Máximo 200 PSI')) });
type PressureValues = z.output<typeof pressureSchema>;
type PressureValuesInput = z.input<typeof pressureSchema>;

function PressureModal({ open, details, onClose }: { open: boolean; details: TireDetails; onClose: () => void }) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const { register, handleSubmit, formState, setError, reset } = useForm<PressureValuesInput, unknown, PressureValues>({ resolver: zodResolver(pressureSchema) });
  const mutation = useMutation({
    mutationFn: (v: PressureValues) => tireApi.registerPressure(details.tire.id, v.pressurePsi),
    onSuccess: (updated) => {
      queryClient.setQueryData(queryKeys.tire(details.tire.id), updated);
      queryClient.invalidateQueries({ queryKey: queryKeys.tiresAll });
      queryClient.invalidateQueries({ queryKey: queryKeys.vehiclesAll });
      toast.success('Pressão registrada.');
      close();
    },
    onError: (error) => toast.error(applyApiErrors(error, setError)),
  });
  function close() {
    reset();
    onClose();
  }
  return (
    <Modal
      open={open}
      onClose={close}
      busy={mutation.isPending}
      size="sm"
      title="Registrar pressão"
      description={`Recomendada: ${formatPsi(details.tire.recommendedPressurePsi)}`}
      footer={
        <>
          <Button variant="secondary" onClick={close} disabled={mutation.isPending}>
            Cancelar
          </Button>
          <Button type="submit" form="pressure-form" loading={mutation.isPending}>
            Registrar
          </Button>
        </>
      }
    >
      <form id="pressure-form" onSubmit={handleSubmit((v) => mutation.mutate(v))} noValidate>
        <TextField label="Pressão medida" required type="number" step="0.1" inputMode="decimal" suffix="PSI" error={formState.errors.pressurePsi?.message} data-autofocus {...register('pressurePsi')} />
      </form>
    </Modal>
  );
}

type MovableStatus = Exclude<TireStatus, 'IN_USE'>;
const MOVE_OPTIONS: { value: MovableStatus; label: string }[] = [
  { value: 'AVAILABLE', label: 'Disponível (estoque)' },
  { value: 'UNDER_ANALYSIS', label: 'Em análise (recapadora)' },
  { value: 'DISCARDED', label: 'Descartado (definitivo)' },
];

function StatusModal({ open, details, onClose }: { open: boolean; details: TireDetails; onClose: () => void }) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const options = MOVE_OPTIONS.filter((o) => o.value !== details.tire.status);
  const [target, setTarget] = useState<MovableStatus>(options[0]?.value ?? 'AVAILABLE');
  const mutation = useMutation({
    mutationFn: () => tireApi.changeStatus(details.tire.id, target),
    onSuccess: (updated) => {
      queryClient.setQueryData(queryKeys.tire(details.tire.id), updated);
      queryClient.invalidateQueries({ queryKey: queryKeys.tiresAll });
      toast.success(`Pneu movido para "${tireStatus[target].label}".`);
      onClose();
    },
    onError: (error) => toast.error(ApiError.from(error).message),
  });
  return (
    <Modal
      open={open}
      onClose={onClose}
      busy={mutation.isPending}
      size="sm"
      title="Movimentar pneu"
      description="Pneus em uso só mudam de situação ao serem desvinculados do veículo."
      footer={
        <>
          <Button variant="secondary" onClick={onClose} disabled={mutation.isPending}>
            Cancelar
          </Button>
          <Button variant={target === 'DISCARDED' ? 'danger' : 'primary'} onClick={() => mutation.mutate()} loading={mutation.isPending}>
            Confirmar
          </Button>
        </>
      }
    >
      <SelectField label="Nova situação" options={options} value={target} onChange={(e) => setTarget(e.target.value as MovableStatus)} hint={target === 'DISCARDED' ? 'O descarte é definitivo: o pneu não poderá mais ser alterado.' : undefined} />
    </Modal>
  );
}
