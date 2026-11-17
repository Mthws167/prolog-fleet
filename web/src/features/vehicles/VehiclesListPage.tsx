import { useEffect, useState } from 'react';
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { Plus } from 'lucide-react';
import { vehicleApi, type VehicleFilters } from '@/api/endpoints';
import type { VehicleStatus, VehicleSummary } from '@/api/types';
import { ButtonLink, Card, DataTable, PageHeader, Pagination, SelectField, TextField, type Column } from '@/design-system';
import { FilterBar } from '@/components/FilterBar';
import { QueryState } from '@/components/QueryState';
import { StatusBadge } from '@/components/StatusBadge';
import { useDebouncedValue } from '@/hooks/useDebouncedValue';
import { useListParams } from '@/hooks/useListParams';
import { formatKm, formatPlate } from '@/lib/format';
import { toOptions, vehicleStatus } from '@/lib/labels';
import { queryKeys } from '@/lib/queryKeys';

const FILTERS = ['search', 'status', 'typeId', 'order'] as const;
const ORDER_OPTIONS = [
  { value: 'plate,asc', label: 'Placa (A–Z)' },
  { value: 'odometerKm,desc', label: 'Maior quilometragem' },
  { value: 'createdAt,desc', label: 'Cadastro mais recente' },
  { value: 'brand,asc', label: 'Marca (A–Z)' },
];

const columns: Column<VehicleSummary>[] = [
  { key: 'plate', header: 'Placa', primary: true, render: (v) => formatPlate(v.plate) },
  { key: 'model', header: 'Veículo', render: (v) => `${v.brand} ${v.model}` },
  { key: 'type', header: 'Tipo', render: (v) => v.type.name },
  { key: 'year', header: 'Ano', render: (v) => `${v.manufactureYear}/${v.modelYear}` },
  { key: 'km', header: 'Quilometragem', align: 'right', render: (v) => formatKm(v.odometerKm) },
  { key: 'status', header: 'Status', render: (v) => <StatusBadge map={vehicleStatus} value={v.status} /> },
];

export default function VehiclesListPage() {
  const { values, page, setFilter, setPage } = useListParams(FILTERS);
  const [search, setSearch] = useState(values.search);
  const debouncedSearch = useDebouncedValue(search);

  useEffect(() => setSearch(values.search), [values.search]);
  useEffect(() => {
    if (debouncedSearch !== values.search) setFilter('search', debouncedSearch);
  }, [debouncedSearch, values.search, setFilter]);

  const types = useQuery({ queryKey: queryKeys.vehicleTypes, queryFn: vehicleApi.types, staleTime: Infinity });
  const [sort, direction] = (values.order || 'plate,asc').split(',');
  const params: VehicleFilters = {
    search: values.search,
    status: values.status as VehicleStatus | '',
    typeId: values.typeId ? Number(values.typeId) : '',
    page,
    size: 10,
    sort,
    direction: direction as 'asc' | 'desc',
  };
  const query = useQuery({
    queryKey: queryKeys.vehicles(params),
    queryFn: () => vehicleApi.list(params),
    placeholderData: keepPreviousData,
  });

  return (
    <>
      <PageHeader
        title="Veículos"
        subtitle="Unidades da frota identificadas pela placa"
        actions={
          <ButtonLink to="/veiculos/novo" icon={<Plus size={18} />}>Novo veículo</ButtonLink>
        }
      />
      <Card padded={false}>
        <FilterBar>
          <TextField label="Buscar" placeholder="Placa, marca ou modelo" value={search} onChange={(e) => setSearch(e.target.value)} type="search" />
          <SelectField label="Status" value={values.status} onChange={(e) => setFilter('status', e.target.value)} options={toOptions(vehicleStatus)} placeholder="Todos" />
          <SelectField
            label="Tipo"
            value={values.typeId}
            onChange={(e) => setFilter('typeId', e.target.value)}
            options={(types.data ?? []).map((t) => ({ value: t.id, label: t.name }))}
            placeholder="Todos"
          />
          <SelectField label="Ordenar por" value={values.order || 'plate,asc'} onChange={(e) => setFilter('order', e.target.value)} options={ORDER_OPTIONS} />
        </FilterBar>
        <QueryState
          isLoading={query.isLoading}
          isError={query.isError}
          error={query.error}
          onRetry={() => query.refetch()}
          isEmpty={query.data?.content.length === 0}
          empty={{ title: 'Nenhum veículo encontrado', description: 'Ajuste os filtros ou cadastre um novo veículo.' }}
        >
          <DataTable caption="Lista de veículos" columns={columns} rows={query.data?.content ?? []} rowKey={(v) => v.id} rowHref={(v) => `/veiculos/${v.id}`} />
          {query.data && <Pagination page={query.data.page} totalPages={query.data.totalPages} totalElements={query.data.totalElements} onChange={setPage} />}
        </QueryState>
      </Card>
    </>
  );
}
