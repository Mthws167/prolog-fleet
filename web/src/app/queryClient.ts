import { QueryClient } from '@tanstack/react-query';
import { ApiError } from '@/api/http';

export function createQueryClient() {
  return new QueryClient({
    defaultOptions: {
      queries: {
        staleTime: 30_000,
        refetchOnWindowFocus: false,
        // Repete apenas falhas de rede/servidor; erros 4xx são definitivos.
        retry: (failureCount, error) => {
          const status = ApiError.from(error).status;
          return failureCount < 2 && (status === 0 || status >= 500);
        },
      },
      mutations: { retry: false },
    },
  });
}
