import type { ReactNode } from 'react';
import { ApiError } from '@/api/http';
import { EmptyState, ErrorState, LoadingState } from '@/design-system';

interface QueryStateProps {
  isLoading: boolean;
  isError: boolean;
  error: unknown;
  onRetry: () => void;
  isEmpty?: boolean;
  empty?: { title: string; description?: string; action?: ReactNode };
  children: ReactNode;
}

/** Centraliza os estados de carregamento, erro e vazio de qualquer consulta. */
export function QueryState({ isLoading, isError, error, onRetry, isEmpty, empty, children }: QueryStateProps) {
  if (isLoading) return <LoadingState />;
  if (isError) return <ErrorState message={ApiError.from(error).message} onRetry={onRetry} />;
  if (isEmpty && empty) return <EmptyState {...empty} />;
  return <>{children}</>;
}
