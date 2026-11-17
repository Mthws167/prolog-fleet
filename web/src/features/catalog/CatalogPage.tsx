import { useEffect, useState, type ReactNode } from 'react';
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { Plus } from 'lucide-react';
import type { Page } from '@/api/types';
import { Button, Card, DataTable, PageHeader, Pagination, TextField, type Column } from '@/design-system';
import { FilterBar } from '@/components/FilterBar';
import { QueryState } from '@/components/QueryState';
import { useDebouncedValue } from '@/hooks/useDebouncedValue';
import { useListParams } from '@/hooks/useListParams';

interface CatalogPageProps<T> {
  title: string;
  subtitle: string;
  searchPlaceholder: string;
  createLabel: string;
  queryKey: (params: object) => readonly unknown[];
  fetcher: (params: { search: string; page: number; size: number; extra: Record<string, string> }) => Promise<Page<T>>;
  columns: Column<T>[];
  rowKey: (row: T) => number;
  extraFilters?: (values: Record<string, string>, setFilter: (key: string, value: string) => void) => ReactNode;
  extraKeys?: string[];
  renderCreate: (open: boolean, onClose: () => void) => ReactNode;
}

const BASE_KEYS = ['search'];

/** Estrutura comum das telas de cadastro: busca, filtros, tabela paginada e modal de criação. */
export function CatalogPage<T>({ title, subtitle, searchPlaceholder, createLabel, queryKey, fetcher, columns, rowKey, extraFilters, extraKeys = [], renderCreate }: CatalogPageProps<T>) {
  const [keys] = useState(() => [...BASE_KEYS, ...extraKeys]);
  const { values, page, setFilter, setPage } = useListParams(keys);
  const [search, setSearch] = useState(values.search);
  const debounced = useDebouncedValue(search);
  const [creating, setCreating] = useState(false);

  useEffect(() => setSearch(values.search), [values.search]);
  useEffect(() => {
    if (debounced !== values.search) setFilter('search', debounced);
  }, [debounced, values.search, setFilter]);

  const extra = Object.fromEntries(extraKeys.map((k) => [k, values[k]]));
  const params = { search: values.search, page, size: 10, extra };
  const query = useQuery({ queryKey: queryKey(params), queryFn: () => fetcher(params), placeholderData: keepPreviousData });

  return (
    <>
      <PageHeader title={title} subtitle={subtitle} actions={<Button icon={<Plus size={18} />} onClick={() => setCreating(true)}>{createLabel}</Button>} />
      <Card padded={false}>
        <FilterBar>
          <TextField label="Buscar" placeholder={searchPlaceholder} type="search" value={search} onChange={(e) => setSearch(e.target.value)} />
          {extraFilters?.(values, setFilter)}
        </FilterBar>
        <QueryState
          isLoading={query.isLoading}
          isError={query.isError}
          error={query.error}
          onRetry={() => query.refetch()}
          isEmpty={query.data?.content.length === 0}
          empty={{ title: 'Nenhum registro encontrado', description: 'Ajuste a busca ou cadastre um novo registro.' }}
        >
          <DataTable caption={title} columns={columns} rows={query.data?.content ?? []} rowKey={rowKey} />
          {query.data && <Pagination page={query.data.page} totalPages={query.data.totalPages} totalElements={query.data.totalElements} onChange={setPage} />}
        </QueryState>
      </Card>
      {renderCreate(creating, () => setCreating(false))}
    </>
  );
}
