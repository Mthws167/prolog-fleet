import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { Plus, X } from 'lucide-react';
import { serviceOrderApi, vehicleApi, type ServiceOrderFilters } from '@/api/endpoints';
import type { ExecutionType, ServiceOrderStatus, ServiceOrderSummary } from '@/api/types';
import { Button, ButtonLink, Card, DataTable, PageHeader, Pagination, SelectField, type Column } from '@/design-system';
import { FilterBar } from '@/components/FilterBar';
import { QueryState } from '@/components/QueryState';
import { StatusBadge } from '@/components/StatusBadge';
import { useListParams } from '@/hooks/useListParams';
import { formatCurrency, formatDate, formatPlate } from '@/lib/format';
import { executionType, serviceOrderStatus, toOptions } from '@/lib/labels';
import { queryKeys } from '@/lib/queryKeys';
import styles from './ServiceOrders.module.css';

const FILTERS = ['status', 'executionType', 'vehicleId', 'order'] as const;
const ORDER_OPTIONS = [
  { value: 'openedAt,desc', label: 'Mais recentes' },
  { value: 'openedAt,asc', label: 'Mais antigas' },
];

const columns: Column<ServiceOrderSummary>[] = [
  { key: 'id', header: 'OS', primary: true, render: (o) => `#${o.id}` },
  { key: 'vehicle', header: 'Veículo', render: (o) => `${formatPlate(o.vehicle.plate)} · ${o.vehicle.model}` },
  {
    key: 'executor',
    header: 'Execução',
    render: (o) => `${executionType[o.executionType]} · ${o.collaborator?.name ?? o.supplier?.name ?? '—'}`,
  },
  { key: 'opened', header: 'Abertura', render: (o) => formatDate(o.openedAt) },
  { key: 'items', header: 'Itens pendentes', render: (o) => `${o.itemsPending} de ${o.itemsTotal}` },
  { key: 'total', header: 'Custo total', align: 'right', render: (o) => formatCurrency(o.costs.total) },
  { key: 'status', header: 'Status', render: (o) => <StatusBadge map={serviceOrderStatus} value={o.status} /> },
];

export default function ServiceOrdersListPage() {
  const { values, page, setFilter, setPage } = useListParams(FILTERS);
  const vehicleId = values.vehicleId ? Number(values.vehicleId) : undefined;
  const vehicle = useQuery({ queryKey: queryKeys.vehicle(vehicleId ?? 0), queryFn: () => vehicleApi.get(vehicleId!), enabled: Boolean(vehicleId) });

  const [sort, direction] = (values.order || 'openedAt,desc').split(',');
  const params: ServiceOrderFilters = {
    status: values.status as ServiceOrderStatus | '',
    executionType: values.executionType as ExecutionType | '',
    vehicleId: vehicleId ?? '',
    page,
    size: 10,
    sort,
    direction: direction as 'asc' | 'desc',
  };
  const query = useQuery({ queryKey: queryKeys.serviceOrders(params), queryFn: () => serviceOrderApi.list(params), placeholderData: keepPreviousData });

  return (
    <>
      <PageHeader
        title="Ordens de serviço"
        subtitle="Ordens de serviço avulsas abertas para manutenção dos veículos"
        actions={
          <ButtonLink to={vehicleId ? `/ordens-servico/nova?vehicleId=${vehicleId}` : '/ordens-servico/nova'} icon={<Plus size={18} />}>
            Abrir OS
          </ButtonLink>
        }
      />
      <Card padded={false}>
        {vehicleId && (
          <div className={styles.chipRow}>
            <span className={styles.chip}>
              Veículo: {vehicle.data ? formatPlate(vehicle.data.plate) : `#${vehicleId}`}
              <Button variant="ghost" size="sm" aria-label="Remover filtro de veículo" icon={<X size={14} />} onClick={() => setFilter('vehicleId', '')} />
            </span>
          </div>
        )}
        <FilterBar>
          <SelectField label="Status" value={values.status} onChange={(e) => setFilter('status', e.target.value)} options={toOptions(serviceOrderStatus)} placeholder="Todos" />
          <SelectField label="Execução" value={values.executionType} onChange={(e) => setFilter('executionType', e.target.value)} options={toOptions(executionType)} placeholder="Todas" />
          <SelectField label="Ordenar por" value={values.order || 'openedAt,desc'} onChange={(e) => setFilter('order', e.target.value)} options={ORDER_OPTIONS} />
        </FilterBar>
        <QueryState
          isLoading={query.isLoading}
          isError={query.isError}
          error={query.error}
          onRetry={() => query.refetch()}
          isEmpty={query.data?.content.length === 0}
          empty={{ title: 'Nenhuma ordem de serviço encontrada', description: 'Ajuste os filtros ou abra uma nova OS.' }}
        >
          <DataTable caption="Ordens de serviço" columns={columns} rows={query.data?.content ?? []} rowKey={(o) => o.id} rowHref={(o) => `/ordens-servico/${o.id}`} />
          {query.data && <Pagination page={query.data.page} totalPages={query.data.totalPages} totalElements={query.data.totalElements} onChange={setPage} />}
        </QueryState>
      </Card>
    </>
  );
}
