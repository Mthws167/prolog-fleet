import { useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { CheckCircle2, Plus } from 'lucide-react';
import { serviceOrderApi } from '@/api/endpoints';
import type { ServiceOrderDetails, ServiceOrderItem } from '@/api/types';
import { Badge, Button, Card, DescriptionList, PageHeader } from '@/design-system';
import { QueryState } from '@/components/QueryState';
import { StatusBadge } from '@/components/StatusBadge';
import { formatCurrency, formatDateTime, formatDecimal, formatKm, formatPlate } from '@/lib/format';
import { collaboratorRole, executionType, itemStatus, priority, serviceOrderStatus } from '@/lib/labels';
import { queryKeys } from '@/lib/queryKeys';
import { AddItemModal } from './AddItemModal';
import { AttachmentsCard } from './AttachmentsCard';
import { ResolveItemModal } from './ResolveItemModal';
import grid from '@/components/Grid.module.css';
import styles from './ServiceOrders.module.css';

export default function ServiceOrderDetailsPage() {
  const id = Number(useParams().id);
  const query = useQuery({ queryKey: queryKeys.serviceOrder(id), queryFn: () => serviceOrderApi.get(id) });
  const [adding, setAdding] = useState(false);
  const [resolving, setResolving] = useState<ServiceOrderItem | null>(null);
  const order = query.data;

  return (
    <QueryState
      isLoading={query.isLoading}
      isError={query.isError}
      error={query.error}
      onRetry={() => query.refetch()}
      notFound={{ title: 'Ordem de serviço não encontrada', backTo: '/ordens-servico', backLabel: 'Ver ordens de serviço' }}
    >
      {order && (
        <div className={grid.stack}>
          <PageHeader
            back={{ to: '/ordens-servico', label: 'Ordens de serviço' }}
            title={`OS #${order.id}`}
            subtitle={
              <>
                <span>
                  {formatPlate(order.vehicle.plate)} · {executionType[order.executionType]}
                </span>
                <StatusBadge map={serviceOrderStatus} value={order.status} />
              </>
            }
            actions={
              order.status === 'OPEN' && (
                <Button variant="secondary" icon={<Plus size={18} />} onClick={() => setAdding(true)}>
                  Adicionar item
                </Button>
              )
            }
          />

          {order.status === 'CLOSED' && (
            <p className={styles.summaryBox} role="status">
              <span>
                <CheckCircle2 size={18} aria-hidden="true" style={{ verticalAlign: 'text-bottom' }} /> OS fechada automaticamente em {formatDateTime(order.closedAt)}: todos os itens foram resolvidos.
              </span>
            </p>
          )}

          <Card title="Resumo">
            <DescriptionList items={summaryItems(order)} />
          </Card>

          <Card title="Custos" subtitle="Somatório dos itens resolvidos">
            <div className={styles.costs}>
              <CostTile label="Produtos" value={order.costs.products} />
              <CostTile label="Serviços" value={order.costs.services} />
              <CostTile label="Mão de obra" value={order.costs.labor} />
              <CostTile label="Total" value={order.costs.total} total />
            </div>
          </Card>

          <Card title="Itens / problemas" subtitle={`${order.items.filter((i) => i.status === 'PENDING').length} pendente(s) de ${order.items.length}`}>
            <ol className={styles.items} style={{ listStyle: 'none', margin: 0, padding: 0 }}>
              {order.items.map((item, index) => (
                <li key={item.id}>
                  <ItemCard item={item} index={index} canResolve={order.status === 'OPEN'} onResolve={() => setResolving(item)} />
                </li>
              ))}
            </ol>
          </Card>

          <AttachmentsCard order={order} />

          <AddItemModal open={adding} orderId={order.id} onClose={() => setAdding(false)} />
          <ResolveItemModal orderId={order.id} item={resolving} onClose={() => setResolving(null)} />
        </div>
      )}
    </QueryState>
  );
}

function summaryItems(order: ServiceOrderDetails) {
  return [
    { label: 'Veículo', value: <Link to={`/veiculos/${order.vehicle.id}`}>{`${formatPlate(order.vehicle.plate)} · ${order.vehicle.brand} ${order.vehicle.model}`}</Link> },
    { label: 'Km na abertura', value: formatKm(order.openedOdometerKm) },
    { label: 'Execução', value: executionType[order.executionType] },
    order.collaborator
      ? { label: 'Responsável', value: `${order.collaborator.name} (${collaboratorRole[order.collaborator.role]})` }
      : { label: 'Fornecedor', value: `${order.supplier?.name} · ${order.supplier?.cnpj}` },
    { label: 'Aberta em', value: formatDateTime(order.openedAt) },
    { label: 'Fechada em', value: order.closedAt ? formatDateTime(order.closedAt) : 'Em aberto' },
    ...(order.description ? [{ label: 'Descrição', value: order.description }] : []),
  ];
}

function CostTile({ label, value, total }: { label: string; value: number; total?: boolean }) {
  return (
    <div className={total ? `${styles.cost} ${styles.costTotal}` : styles.cost}>
      <p className={styles.costLabel}>{label}</p>
      <p className={styles.costValue}>{formatCurrency(value)}</p>
    </div>
  );
}

function ItemCard({ item, index, canResolve, onResolve }: { item: ServiceOrderItem; index: number; canResolve: boolean; onResolve: () => void }) {
  return (
    <article className={styles.item} aria-label={`Item ${index + 1}`}>
      <div className={styles.itemHeader}>
        <div>
          <h3 className={styles.itemTitle}>
            {index + 1}. {item.description}
          </h3>
          <div className={styles.itemMeta}>
            <StatusBadge map={itemStatus} value={item.status} />
            <Badge tone={priority[item.priority].tone}>Prioridade {priority[item.priority].label.toLowerCase()}</Badge>
          </div>
        </div>
        {item.status === 'PENDING' && canResolve && (
          <Button size="sm" icon={<CheckCircle2 size={16} />} onClick={onResolve}>
            Resolver
          </Button>
        )}
      </div>

      {item.status === 'RESOLVED' && (
        <>
          <div className={styles.itemDetails}>
            <div>
              <p className={styles.miniTitle}>Serviços realizados</p>
              {item.services.length === 0 ? (
                <p className={styles.attachmentMeta}>Nenhum serviço registrado</p>
              ) : (
                <ul className={styles.miniList}>
                  {item.services.map((s) => (
                    <li key={s.id}>
                      <span>
                        {s.serviceTypeName}
                        {s.description ? ` — ${s.description}` : ''}
                      </span>
                      <strong>{formatCurrency(s.cost)}</strong>
                    </li>
                  ))}
                </ul>
              )}
            </div>
            <div>
              <p className={styles.miniTitle}>Produtos utilizados</p>
              {item.products.length === 0 ? (
                <p className={styles.attachmentMeta}>Nenhum produto utilizado</p>
              ) : (
                <ul className={styles.miniList}>
                  {item.products.map((p) => (
                    <li key={p.id}>
                      <span>
                        {formatDecimal(p.quantity)} × {p.productName}
                      </span>
                      <strong>{formatCurrency(p.totalCost)}</strong>
                    </li>
                  ))}
                </ul>
              )}
            </div>
          </div>
          {item.resolutionNotes && <p className={styles.notes}>{item.resolutionNotes}</p>}
          <p className={styles.itemCost}>
            Mão de obra {formatCurrency(item.costs.labor)} · Total do item <strong>{formatCurrency(item.costs.total)}</strong> · Resolvido em {formatDateTime(item.resolvedAt)}
          </p>
        </>
      )}
    </article>
  );
}
