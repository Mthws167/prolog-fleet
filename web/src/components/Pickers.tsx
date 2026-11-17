import { useState } from 'react';
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { catalogApi, vehicleApi } from '@/api/endpoints';
import { ApiError } from '@/api/http';
import type { Collaborator, Page, Product, Supplier, VehicleSummary } from '@/api/types';
import { Combobox } from '@/design-system';
import { useDebouncedValue } from '@/hooks/useDebouncedValue';
import { formatCurrency, formatDecimal, formatKm, formatPlate } from '@/lib/format';
import { collaboratorRole, measurementUnit } from '@/lib/labels';
import styles from '@/design-system/Combobox/Combobox.module.css';

/** Tamanho de página das buscas: o usuário refina digitando, nunca rola centenas de itens. */
const PICKER_PAGE_SIZE = 20;

interface PickerProps<T> {
  label: string;
  selected: T | null;
  onSelect: (item: T | null) => void;
  required?: boolean;
  error?: string;
  hint?: string;
  disabled?: boolean;
}

/** Busca paginada no servidor com debounce, compartilhada por todos os seletores. */
function useServerSearch<T>(key: string, fetcher: (search: string) => Promise<Page<T>>) {
  const [term, setTerm] = useState('');
  const search = useDebouncedValue(term, 300);
  const query = useQuery({
    queryKey: ['picker', key, search],
    queryFn: () => fetcher(search),
    placeholderData: keepPreviousData,
    staleTime: 30_000,
  });
  return {
    options: query.data?.content ?? [],
    loading: query.isFetching || term !== search,
    loadError: query.isError ? ApiError.from(query.error).message : undefined,
    onSearch: setTerm,
  };
}

export function VehiclePicker(props: PickerProps<VehicleSummary>) {
  const search = useServerSearch('vehicles', (term) =>
    vehicleApi.list({ search: term, size: PICKER_PAGE_SIZE, sort: 'plate', direction: 'asc' }),
  );
  return (
    <Combobox<VehicleSummary>
      {...props}
      {...search}
      placeholder="Busque por placa, marca ou modelo"
      getKey={(v) => v.id}
      getLabel={(v) => `${formatPlate(v.plate)} · ${v.brand} ${v.model}`}
      renderOption={(v) => (
        <>
          <span>
            {formatPlate(v.plate)} · {v.brand} {v.model}
          </span>
          <span className={styles.optionMeta}>
            {v.type.name} · {formatKm(v.odometerKm)} · {v.status === 'ACTIVE' ? 'Ativo' : 'Inativo'}
          </span>
        </>
      )}
    />
  );
}

export function CollaboratorPicker(props: PickerProps<Collaborator>) {
  const search = useServerSearch('collaborators', (term) => catalogApi.collaborators({ search: term, size: PICKER_PAGE_SIZE }));
  return (
    <Combobox<Collaborator>
      {...props}
      {...search}
      placeholder="Busque pelo nome"
      getKey={(c) => c.id}
      getLabel={(c) => `${c.name} · ${collaboratorRole[c.role]}`}
    />
  );
}

export function SupplierPicker(props: PickerProps<Supplier>) {
  const search = useServerSearch('suppliers', (term) => catalogApi.suppliers({ search: term, size: PICKER_PAGE_SIZE }));
  return (
    <Combobox<Supplier>
      {...props}
      {...search}
      placeholder="Busque por nome ou CNPJ"
      getKey={(s) => s.id}
      getLabel={(s) => `${s.name} · ${s.cnpj}`}
    />
  );
}

export function ProductPicker(props: PickerProps<Product>) {
  const search = useServerSearch('products', (term) => catalogApi.products({ search: term, size: PICKER_PAGE_SIZE }));
  return (
    <Combobox<Product>
      {...props}
      {...search}
      placeholder="Busque pelo nome do produto"
      getKey={(p) => p.id}
      getLabel={(p) => p.name}
      renderOption={(p) => (
        <>
          <span>{p.name}</span>
          <span className={styles.optionMeta}>
            {formatCurrency(p.unitCost)}/{measurementUnit[p.unit].short} · estoque {formatDecimal(p.stockQuantity)}
          </span>
        </>
      )}
    />
  );
}
