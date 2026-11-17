import { useEffect, useState } from 'react';
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { Plus } from 'lucide-react';
import { tireApi, type TireFilters } from '@/api/endpoints';
import type { Tire, TireStatus } from '@/api/types';
import { ButtonLink, Card, DataTable, PageHeader, Pagination, SelectField, TextField, type Column } from '@/design-system';
import { FilterBar } from '@/components/FilterBar';
import { QueryState } from '@/components/QueryState';
import { StatusBadge } from '@/components/StatusBadge';
import { useDebouncedValue } from '@/hooks/useDebouncedValue';
import { useListParams } from '@/hooks/useListParams';
import { formatCurrency, formatPsi } from '@/lib/format';
import { tireStatus, toOptions } from '@/lib/labels';
import { queryKeys } from '@/lib/queryKeys';

const FILTERS = ['search', 'status', 'order'] as const;
const ORDER_OPTIONS = [
  { value: 'fireNumber,asc', label: 'Número de fogo' },
  { value: 'createdAt,desc', label: 'Cadastro mais recente' },
  { value: 'acquisitionCost,desc', label: 'Maior custo' },
  { value: 'brand,asc', label: 'Marca (A–Z)' },
];

const columns: Column<Tire>[] = [
  { key: 'fire', header: 'Nº de fogo', primary: true, render: (t) => t.fireNumber },
  { key: 'brand', header: 'Marca', render: (t) => t.brand },
  { key: 'dimension', header: 'Medida', render: (t) => t.dimension.label },
  { key: 'pressure', header: 'Pressão atual / recomendada', render: (t) => `${formatPsi(t.currentPressurePsi)} / ${formatPsi(t.recommendedPressurePsi)}` },
  { key: 'cost', header: 'Custo', align: 'right', render: (t) => formatCurrency(t.acquisitionCost) },
  { key: 'status', header: 'Status', render: (t) => <StatusBadge map={tireStatus} value={t.status} /> },
];

export default function TiresListPage() {
  const { values, page, setFilter, setPage } = useListParams(FILTERS);
  const [search, setSearch] = useState(values.search);
  const debouncedSearch = useDebouncedValue(search);

  useEffect(() => setSearch(values.search), [values.search]);
  useEffect(() => {
    if (debouncedSearch !== values.search) setFilter('search', debouncedSearch);
  }, [debouncedSearch, values.search, setFilter]);

  const [sort, direction] = (values.order || 'fireNumber,asc').split(',');
  const params: TireFilters = {
    search: values.search,
    status: values.status as TireStatus | '',
    page,
    size: 10,
    sort,
    direction: direction as 'asc' | 'desc',
  };
  const query = useQuery({ queryKey: queryKeys.tires(params), queryFn: () => tireApi.list(params), placeholderData: keepPreviousData });

  return (
    <>
      <PageHeader
        title="Pneus"
        subtitle="Rastreados individualmente pelo número de fogo"
        actions={<ButtonLink to="/pneus/novo" icon={<Plus size={18} />}>Novo pneu</ButtonLink>}
      />
      <Card padded={false}>
        <FilterBar>
          <TextField label="Buscar" placeholder="Número de fogo ou marca" type="search" value={search} onChange={(e) => setSearch(e.target.value)} />
          <SelectField label="Status" value={values.status} onChange={(e) => setFilter('status', e.target.value)} options={toOptions(tireStatus)} placeholder="Todos" />
          <SelectField label="Ordenar por" value={values.order || 'fireNumber,asc'} onChange={(e) => setFilter('order', e.target.value)} options={ORDER_OPTIONS} />
        </FilterBar>
        <QueryState
          isLoading={query.isLoading}
          isError={query.isError}
          error={query.error}
          onRetry={() => query.refetch()}
          isEmpty={query.data?.content.length === 0}
          empty={{ title: 'Nenhum pneu encontrado', description: 'Ajuste os filtros ou cadastre um novo pneu.' }}
        >
          <DataTable caption="Lista de pneus" columns={columns} rows={query.data?.content ?? []} rowKey={(t) => t.id} rowHref={(t) => `/pneus/${t.id}`} />
          {query.data && <Pagination page={query.data.page} totalPages={query.data.totalPages} totalElements={query.data.totalElements} onChange={setPage} />}
        </QueryState>
      </Card>
    </>
  );
}
