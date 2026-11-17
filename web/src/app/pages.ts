import { lazy } from 'react';

// Divisão de código por rota: cada tela é carregada sob demanda.
// Fica separado do router para que o arquivo exporte só componentes (Fast Refresh).
export const LoginPage = lazy(() => import('@/features/auth/LoginPage'));
export const DashboardPage = lazy(() => import('@/features/dashboard/DashboardPage'));
export const VehiclesListPage = lazy(() => import('@/features/vehicles/VehiclesListPage'));
export const VehicleFormPage = lazy(() => import('@/features/vehicles/VehicleFormPage'));
export const VehicleDetailsPage = lazy(() => import('@/features/vehicles/VehicleDetailsPage'));
export const TiresListPage = lazy(() => import('@/features/tires/TiresListPage'));
export const TireFormPage = lazy(() => import('@/features/tires/TireFormPage'));
export const TireDetailsPage = lazy(() => import('@/features/tires/TireDetailsPage'));
export const ServiceOrdersListPage = lazy(() => import('@/features/service-orders/ServiceOrdersListPage'));
export const ServiceOrderCreatePage = lazy(() => import('@/features/service-orders/ServiceOrderCreatePage'));
export const ServiceOrderDetailsPage = lazy(() => import('@/features/service-orders/ServiceOrderDetailsPage'));
export const ProductsPage = lazy(() => import('@/features/catalog/ProductsPage'));
export const SuppliersPage = lazy(() => import('@/features/catalog/SuppliersPage'));
export const CollaboratorsPage = lazy(() => import('@/features/catalog/CollaboratorsPage'));
export const NotFoundPage = lazy(() => import('@/layout/NotFoundPage'));
