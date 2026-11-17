import type { ReactNode } from 'react';
import { ApiError } from '@/api/http';
import { ButtonLink, EmptyState, ErrorState, LoadingState } from '@/design-system';

interface QueryStateProps {
  isLoading: boolean;
  isError: boolean;
  error: unknown;
  onRetry: () => void;
  isEmpty?: boolean;
  empty?: { title: string; description?: string; action?: ReactNode };
  /** Página de um registro: um 404 vira "não encontrado" com link de volta, sem "Tentar novamente". */
  notFound?: { title: string; backTo: string; backLabel: string };
  children: ReactNode;
}

/** Centraliza os estados de carregamento, erro, vazio e registro inexistente de qualquer consulta. */
export function QueryState({ isLoading, isError, error, onRetry, isEmpty, empty, notFound, children }: QueryStateProps) {
  if (isLoading) return <LoadingState />;
  if (isError) {
    const apiError = ApiError.from(error);
    if (apiError.status === 404) {
      return notFound ? (
        <EmptyState
          title={notFound.title}
          description={apiError.message}
          action={
            <ButtonLink to={notFound.backTo} variant="secondary">
              {notFound.backLabel}
            </ButtonLink>
          }
        />
      ) : (
        <ErrorState message={apiError.message} />
      );
    }
    return <ErrorState message={apiError.message} onRetry={onRetry} />;
  }
  if (isEmpty && empty) return <EmptyState {...empty} />;
  return <>{children}</>;
}
