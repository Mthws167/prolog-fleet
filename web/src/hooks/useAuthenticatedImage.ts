import { useQuery } from '@tanstack/react-query';
import { useEffect, useMemo } from 'react';

/** Busca uma imagem protegida (com token) e expõe uma object URL, liberada ao desmontar. */
export function useAuthenticatedImage(key: readonly unknown[], fetcher: () => Promise<Blob>) {
  const query = useQuery({ queryKey: key, queryFn: fetcher, staleTime: 5 * 60_000 });
  const url = useMemo(() => (query.data ? URL.createObjectURL(query.data) : null), [query.data]);
  useEffect(() => () => {
    if (url) URL.revokeObjectURL(url);
  }, [url]);
  return { url, isLoading: query.isLoading, isError: query.isError };
}
