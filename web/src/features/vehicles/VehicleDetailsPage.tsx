import { useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { Pencil, Wrench } from 'lucide-react';
import { serviceOrderApi, vehicleApi } from '@/api/endpoints';
import type { PositionSlot, ServiceOrderSummary } from '@/api/types';
import { ButtonLink, Card, DataTable, DescriptionList, PageHeader, type Column } from '@/design-system';
import { QueryState } from '@/components/QueryState';
import { StatusBadge } from '@/components/StatusBadge';
import { formatCurrency, formatDate, formatKm, formatPlate } from '@/lib/format';
import { executionType, serviceOrderStatus, vehicleStatus } from '@/lib/labels';
import { queryKeys } from '@/lib/queryKeys';
import { MountTireModal } from './MountTireModal';
import { MountedTireModal } from './MountedTireModal';
import { PhotoGallery } from './PhotoGallery';
import { TireDiagram } from './TireDiagram';
import grid from '@/components/Grid.module.css';

const orderColumns: Column<ServiceOrderSummary>[] = [
  { key: 'id', header: 'OS', primary: true, render: (o) => `#${o.id}` },
  { key: 'opened', header: 'Abertura', render: (o) => formatDate(o.openedAt) },
  { key: 'type', header: 'Execução', render: (o) => executionType[o.executionType] },
  { key: 'km', header: 'Km na abertura', align: 'right', render: (o) => formatKm(o.openedOdometerKm) },
  { key: 'total', header: 'Custo', align: 'right', render: (o) => formatCurrency(o.costs.total) },
  { key: 'status', header: 'Status', render: (o) => <StatusBadge map={serviceOrderStatus} value={o.status} /> },
];

export default function VehicleDetailsPage() {
  const id = Number(useParams().id);
  const vehicle = useQuery({ queryKey: queryKeys.vehicle(id), queryFn: () => vehicleApi.get(id) });
  const ordersParams = { vehicleId: id, size: 5, sort: 'openedAt', direction: 'desc' as const };
  const orders = useQuery({ queryKey: queryKeys.serviceOrders(ordersParams), queryFn: () => serviceOrderApi.list(ordersParams) });
  const [freeSlot, setFreeSlot] = useState<PositionSlot | null>(null);
  const [mountedSlot, setMountedSlot] = useState<PositionSlot | null>(null);

  const data = vehicle.data;

  return (
    <QueryState
      isLoading={vehicle.isLoading}
      isError={vehicle.isError}
      error={vehicle.error}
      onRetry={() => vehicle.refetch()}
      notFound={{ title: 'Veículo não encontrado', backTo: '/veiculos', backLabel: 'Ver veículos' }}
    >
      {data && (
        <div className={grid.stack}>
          <PageHeader
            back={{ to: '/veiculos', label: 'Veículos' }}
            title={formatPlate(data.plate)}
            subtitle={
              <>
                <span>
                  {data.brand} {data.model}
                </span>
                <StatusBadge map={vehicleStatus} value={data.status} />
              </>
            }
            actions={
              <>
                <ButtonLink to={`/veiculos/${id}/editar`} variant="secondary" icon={<Pencil size={18} />}>
                  Editar
                </ButtonLink>
                <ButtonLink to={`/ordens-servico/nova?vehicleId=${id}`} icon={<Wrench size={18} />}>
                  Abrir OS
                </ButtonLink>
              </>
            }
          />

          <Card title="Dados do veículo">
            <DescriptionList
              items={[
                { label: 'Tipo', value: data.type.name },
                { label: 'Marca', value: data.brand },
                { label: 'Modelo', value: data.model },
                { label: 'Ano fabricação/modelo', value: `${data.manufactureYear}/${data.modelYear}` },
                { label: 'Quilometragem', value: formatKm(data.odometerKm) },
                { label: 'Pneus aplicados', value: `${data.mountedTires} de ${data.positions.length}` },
                { label: 'Cadastrado em', value: formatDate(data.createdAt) },
              ]}
            />
          </Card>

          <Card title="Diagrama de pneus" subtitle="Toque em uma posição livre para vincular ou em um pneu para ver detalhes, substituir ou desvincular">
            <TireDiagram slots={data.positions} onSelect={(slot) => (slot.tire ? setMountedSlot(slot) : setFreeSlot(slot))} />
          </Card>

          <PhotoGallery vehicle={data} />

          <Card
            title="Ordens de serviço"
            subtitle="Mais recentes deste veículo"
            padded={false}
            actions={<Link to={`/ordens-servico?vehicleId=${id}`}>Ver todas</Link>}
          >
            <QueryState
              isLoading={orders.isLoading}
              isError={orders.isError}
              error={orders.error}
              onRetry={() => orders.refetch()}
              isEmpty={orders.data?.content.length === 0}
              empty={{ title: 'Nenhuma OS para este veículo' }}
            >
              <DataTable caption="Ordens de serviço do veículo" columns={orderColumns} rows={orders.data?.content ?? []} rowKey={(o) => o.id} rowHref={(o) => `/ordens-servico/${o.id}`} />
            </QueryState>
          </Card>

          <MountTireModal vehicle={data} slot={freeSlot} onClose={() => setFreeSlot(null)} />
          <MountedTireModal vehicle={data} slot={mountedSlot} onClose={() => setMountedSlot(null)} />
        </div>
      )}
    </QueryState>
  );
}
