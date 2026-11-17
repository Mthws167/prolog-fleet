import type { ReactElement } from 'react';
import { render } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { createMemoryRouter, RouterProvider } from 'react-router-dom';
import { ToastProvider } from '@/design-system';
import { routes } from '@/app/router';
import { useAuthStore } from '@/store/authStore';

export function authenticate() {
  useAuthStore.getState().login('token-123', new Date(Date.now() + 3_600_000).toISOString(), {
    id: 1,
    username: 'admin',
    name: 'Administrador',
    role: 'ADMIN',
  });
}

function createClient() {
  return new QueryClient({ defaultOptions: { queries: { retry: false, gcTime: 0 }, mutations: { retry: false } } });
}

/** Renderiza a aplicação real (rotas, layout, providers) iniciando na URL informada. */
export function renderApp(url: string) {
  const router = createMemoryRouter(routes, { initialEntries: [url] });
  const result = render(
    <QueryClientProvider client={createClient()}>
      <ToastProvider>
        <RouterProvider router={router} />
      </ToastProvider>
    </QueryClientProvider>,
  );
  return { ...result, router };
}

/** Renderiza um componente isolado com os providers necessários. */
export function renderWithProviders(ui: ReactElement) {
  const router = createMemoryRouter([{ path: '*', element: ui }], { initialEntries: ['/'] });
  return render(
    <QueryClientProvider client={createClient()}>
      <ToastProvider>
        <RouterProvider router={router} />
      </ToastProvider>
    </QueryClientProvider>,
  );
}
