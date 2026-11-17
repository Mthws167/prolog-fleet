import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { tireApi } from '@/api/endpoints';
import { ApiError } from '@/api/http';
import type { Tire, TireDimension } from '@/api/types';
import { EmptyState, LoadingState, TextField } from '@/design-system';
import { useDebouncedValue } from '@/hooks/useDebouncedValue';
import { formatPsi } from '@/lib/format';
import { queryKeys } from '@/lib/queryKeys';
import styles from './VehicleModals.module.css';

interface TirePickerProps {
  /** Medida exigida pelo eixo; sem ela, lista pneus disponíveis de qualquer medida. */
  required: TireDimension | null;
  selected: Tire | null;
  onSelect: (tire: Tire) => void;
}

/** Busca e escolha de um pneu disponível em estoque (vínculo e substituição). */
export function TirePicker({ required, selected, onSelect }: TirePickerProps) {
  const [search, setSearch] = useState('');
  const debounced = useDebouncedValue(search);
  const params = {
    status: 'AVAILABLE' as const,
    search: debounced,
    size: 20,
    width: required?.width,
    aspectRatio: required?.aspectRatio,
    rim: required?.rim,
  };
  const tires = useQuery({ queryKey: queryKeys.tires(params), queryFn: () => tireApi.list(params) });

  return (
    <>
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
                <input type="radio" name="tire" value={tire.id} checked={selected?.id === tire.id} onChange={() => onSelect(tire)} />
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
    </>
  );
}
