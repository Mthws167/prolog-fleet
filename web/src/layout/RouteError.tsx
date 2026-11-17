import { isRouteErrorResponse, Link, useRouteError } from 'react-router-dom';
import { ErrorState } from '@/design-system';

/** Captura erros inesperados de renderização/carregamento de rota sem derrubar o app inteiro. */
export function RouteError() {
  const error = useRouteError();
  const message = isRouteErrorResponse(error) ? `${error.status} ${error.statusText}` : 'Ocorreu um erro inesperado nesta tela.';
  return (
    <div style={{ padding: 'var(--space-8) var(--space-4)' }}>
      <ErrorState message={message} onRetry={() => window.location.reload()} />
      <p style={{ textAlign: 'center' }}>
        <Link to="/">Ir para o painel</Link>
      </p>
    </div>
  );
}
