import { useCallback, useMemo } from 'react';
import { useSearchParams } from 'react-router-dom';

/**
 * Estado de listagem (página e filtros) sincronizado com a URL: sobrevive a voltar/atualizar e pode
 * ser compartilhado por link. Alterar um filtro sempre volta para a página 0.
 */
export function useListParams<K extends string>(keys: readonly K[]) {
  const [searchParams, setSearchParams] = useSearchParams();

  const values = useMemo(() => {
    const result = {} as Record<K, string>;
    keys.forEach((key) => {
      result[key] = searchParams.get(key) ?? '';
    });
    return result;
  }, [keys, searchParams]);

  const page = Math.max(Number(searchParams.get('page') ?? 0) || 0, 0);

  const setFilter = useCallback(
    (key: K, value: string) => {
      setSearchParams(
        (prev) => {
          const next = new URLSearchParams(prev);
          if (value) next.set(key, value);
          else next.delete(key);
          next.delete('page');
          return next;
        },
        { replace: true },
      );
    },
    [setSearchParams],
  );

  const setPage = useCallback(
    (nextPage: number) => {
      setSearchParams((prev) => {
        const next = new URLSearchParams(prev);
        if (nextPage > 0) next.set('page', String(nextPage));
        else next.delete('page');
        return next;
      });
    },
    [setSearchParams],
  );

  return { values, page, setFilter, setPage };
}
