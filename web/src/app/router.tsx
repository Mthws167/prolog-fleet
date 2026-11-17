import { lazy, Suspense, type ReactNode } from 'react';
import { createBrowserRouter } from 'react-router-dom';
import { LoadingState } from '@/design-system';
import { AppLayout } from '@/layout/AppLayout';
import { RouteError } from '@/layout/RouteError';
import { RequireAuth } from '@/features/auth/RequireAuth';

// Divisão de código por rota: cada tela é carregada sob demanda.
const LoginPage = lazy(() => import('@/features/auth/LoginPage'));
const DashboardPage = lazy(() => import('@/features/dashboard/DashboardPage'));
const VehiclesListPage = lazy(() => import('@/features/vehicles/VehiclesListPage'));
const VehicleFormPage = lazy(() => import('@/features/vehicles/VehicleFormPage'));
const VehicleDetailsPage = lazy(() => import('@/features/vehicles/VehicleDetailsPage'));
const TiresListPage = lazy(() => import('@/features/tires/TiresListPage'));
const TireFormPage = lazy(() => import('@/features/tires/TireFormPage'));
const TireDetailsPage = lazy(() => import('@/features/tires/TireDetailsPage'));
const ServiceOrdersListPage = lazy(() => import('@/features/service-orders/ServiceOrdersListPage'));
const ServiceOrderCreatePage = lazy(() => import('@/features/service-orders/ServiceOrderCreatePage'));
const ServiceOrderDetailsPage = lazy(() => import('@/features/service-orders/ServiceOrderDetailsPage'));
const ProductsPage = lazy(() => import('@/features/catalog/ProductsPage'));
const SuppliersPage = lazy(() => import('@/features/catalog/SuppliersPage'));
const CollaboratorsPage = lazy(() => import('@/features/catalog/CollaboratorsPage'));
const NotFoundPage = lazy(() => import('@/layout/NotFoundPage'));

const page = (element: ReactNode) => <Suspense fallback={<LoadingState />}>{element}</Suspense>;

export const routes = [
  { path: '/login', element: page(<LoginPage />), errorElement: <RouteError /> },
  {
    element: <RequireAuth />,
    errorElement: <RouteError />,
    children: [
      {
        element: <AppLayout />,
        errorElement: <RouteError />,
        children: [
          { index: true, element: page(<DashboardPage />) },
          { path: 'veiculos', element: page(<VehiclesListPage />) },
          { path: 'veiculos/novo', element: page(<VehicleFormPage />) },
          { path: 'veiculos/:id', element: page(<VehicleDetailsPage />) },
          { path: 'veiculos/:id/editar', element: page(<VehicleFormPage />) },
          { path: 'pneus', element: page(<TiresListPage />) },
          { path: 'pneus/novo', element: page(<TireFormPage />) },
          { path: 'pneus/:id', element: page(<TireDetailsPage />) },
          { path: 'pneus/:id/editar', element: page(<TireFormPage />) },
          { path: 'ordens-servico', element: page(<ServiceOrdersListPage />) },
          { path: 'ordens-servico/nova', element: page(<ServiceOrderCreatePage />) },
          { path: 'ordens-servico/:id', element: page(<ServiceOrderDetailsPage />) },
          { path: 'cadastros/produtos', element: page(<ProductsPage />) },
          { path: 'cadastros/fornecedores', element: page(<SuppliersPage />) },
          { path: 'cadastros/colaboradores', element: page(<CollaboratorsPage />) },
          { path: '*', element: page(<NotFoundPage />) },
        ],
      },
    ],
  },
];

export const createAppRouter = () => createBrowserRouter(routes);
