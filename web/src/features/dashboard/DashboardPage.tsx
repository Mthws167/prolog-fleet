import { useQuery } from '@tanstack/react-query';
import { Link } from 'react-router-dom';
import { CircleDot, ClipboardList, Plus, Truck, Wrench } from 'lucide-react';
import { serviceOrderApi, tireApi, vehicleApi } from '@/api/endpoints';
import type { ServiceOrderSummary } from '@/api/types';
import { ButtonLink, Card, DataTable, PageHeader, StatTile, type Column } from '@/design-system';
import { QueryState } from '@/components/QueryState';
import { StatusBadge } from '@/components/StatusBadge';
import { formatCurrency, formatDate, formatPlate } from '@/lib/format';
import { executionType, serviceOrderStatus } from '@/lib/labels';
import { queryKeys } from '@/lib/queryKeys';
import { useAuthStore } from '@/store/authStore';
import grid from '@/components/Grid.module.css';

function useTotal(key: readonly unknown[], fetcher: () => Promise<{ totalElements: number }>) {
  const query = useQuery({ queryKey: key, queryFn: fetcher });
  return query.data?.totalElements ?? (query.isLoading ? '…' : '—');
}

const recentColumns: Column<ServiceOrderSummary>[] = [
  { key: 'id', header: 'OS', primary: true, render: (o) => `#${o.id}` },
  { key: 'vehicle', header: 'Veículo', render: (o) => formatPlate(o.vehicle.plate) },
  { key: 'type', header: 'Execução', render: (o) => executionType[o.executionType] },
  { key: 'pending', header: 'Pendentes', render: (o) => `${o.itemsPending} de ${o.itemsTotal}` },
  { key: 'opened', header: 'Abertura', render: (o) => formatDate(o.openedAt) },
  { key: 'total', header: 'Custo', align: 'right', render: (o) => formatCurrency(o.costs.total) },
  { key: 'status', header: 'Status', render: (o) => <StatusBadge map={serviceOrderStatus} value={o.status} /> },
];

export default function DashboardPage() {
  const user = useAuthStore((s) => s.user);
  const activeParams = { status: 'ACTIVE' as const, size: 1 };
  const availableParams = { status: 'AVAILABLE' as const, size: 1 };
  const analysisParams = { status: 'UNDER_ANALYSIS' as const, size: 1 };
  const openParams = { status: 'OPEN' as const, size: 5, sort: 'openedAt', direction: 'desc' as const };

  const activeVehicles = useTotal(queryKeys.vehicles(activeParams), () => vehicleApi.list(activeParams));
  const availableTires = useTotal(queryKeys.tires(availableParams), () => tireApi.list(availableParams));
  const tiresInAnalysis = useTotal(queryKeys.tires(analysisParams), () => tireApi.list(analysisParams));
  const openOrders = useQuery({ queryKey: queryKeys.serviceOrders(openParams), queryFn: () => serviceOrderApi.list(openParams) });

  return (
    <div className={grid.stack}>
      <PageHeader
        title={`Olá, ${user?.name?.split(' ')[0] ?? 'bem-vindo'}`}
        subtitle="Visão geral da frota"
        actions={
          <>
            <ButtonLink to="/veiculos/novo" variant="secondary" icon={<Plus size={18} />}>Novo veículo</ButtonLink>
            <ButtonLink to="/ordens-servico/nova" icon={<Wrench size={18} />}>Abrir OS</ButtonLink>
          </>
        }
      />

      <div className={grid.four}>
        <StatTile label="Veículos ativos" value={activeVehicles} icon={<Truck size={24} />} to="/veiculos?status=ACTIVE" />
        <StatTile label="Pneus disponíveis" value={availableTires} icon={<CircleDot size={24} />} to="/pneus?status=AVAILABLE" hint="Em estoque" />
        <StatTile label="Pneus em análise" value={tiresInAnalysis} icon={<CircleDot size={24} />} to="/pneus?status=UNDER_ANALYSIS" />
        <StatTile
          label="OS abertas"
          value={openOrders.data?.totalElements ?? (openOrders.isLoading ? '…' : '—')}
          icon={<ClipboardList size={24} />}
          to="/ordens-servico?status=OPEN"
        />
      </div>

      <Card title="Ordens de serviço abertas" subtitle="As mais recentes" padded={false} actions={<Link to="/ordens-servico?status=OPEN">Ver todas</Link>}>
        <QueryState
          isLoading={openOrders.isLoading}
          isError={openOrders.isError}
          error={openOrders.error}
          onRetry={() => openOrders.refetch()}
          isEmpty={openOrders.data?.content.length === 0}
          empty={{ title: 'Nenhuma OS aberta', description: 'Todas as ordens de serviço estão fechadas.' }}
        >
          <DataTable
            caption="Ordens de serviço abertas"
            columns={recentColumns}
            rows={openOrders.data?.content ?? []}
            rowKey={(o) => o.id}
            rowHref={(o) => `/ordens-servico/${o.id}`}
          />
        </QueryState>
      </Card>
    </div>
  );
}
