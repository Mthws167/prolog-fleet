package com.prolog.fleet.domain.serviceorder;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.shared.Guard;
import com.prolog.fleet.domain.shared.NotFoundException;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;

/**
 * Ordem de Serviço Avulsa: criada manualmente, vinculada a um único veículo.
 * Fecha automaticamente quando todos os itens estão resolvidos.
 */
public class ServiceOrder {

    private final Long id;
    private final Long vehicleId;
    private final long openedOdometerKm;
    private final ExecutionType executionType;
    private final Long collaboratorId;
    private final Long supplierId;
    private final String description;
    private ServiceOrderStatus status;
    private final Instant openedAt;
    private Instant closedAt;
    private final List<ServiceOrderItem> items;
    private final Long version;

    private ServiceOrder(Long id, Long vehicleId, long openedOdometerKm, ExecutionType executionType,
                         Long collaboratorId, Long supplierId, String description, ServiceOrderStatus status,
                         Instant openedAt, Instant closedAt, List<ServiceOrderItem> items, Long version) {
        this.id = id;
        this.vehicleId = vehicleId;
        this.openedOdometerKm = openedOdometerKm;
        this.executionType = executionType;
        this.collaboratorId = collaboratorId;
        this.supplierId = supplierId;
        this.description = description;
        this.status = status;
        this.openedAt = openedAt;
        this.closedAt = closedAt;
        this.items = new ArrayList<>(items);
        this.version = version;
    }

    /**
     * Abre uma OS. Interna exige responsável (e nenhum fornecedor); externa exige fornecedor (e nenhum responsável).
     * Deve haver ao menos um item.
     */
    public static ServiceOrder open(Long vehicleId, long openedOdometerKm, ExecutionType executionType,
                                    Long collaboratorId, Long supplierId, String description, List<NewItem> items,
                                    Instant now) {
        Guard.requireNonNull(vehicleId, "Veículo");
        Guard.requireNonNull(executionType, "Tipo de execução");
        if (openedOdometerKm < 0) {
            throw new BusinessRuleException("NEGATIVE_VALUE", "Quilometragem não pode ser negativa");
        }
        validateExecutor(executionType, collaboratorId, supplierId);
        if (items == null || items.isEmpty()) {
            throw new BusinessRuleException("SERVICE_ORDER_WITHOUT_ITEMS", "A OS deve ter pelo menos um item");
        }
        List<ServiceOrderItem> created = items.stream().map(item -> ServiceOrderItem.create(item, now)).toList();
        return new ServiceOrder(null, vehicleId, openedOdometerKm, executionType, collaboratorId, supplierId,
                Guard.optionalText(description, "Descrição", 1000), ServiceOrderStatus.OPEN, now, null, created,
                null);
    }

    public static ServiceOrder restore(Long id, Long vehicleId, long openedOdometerKm, ExecutionType executionType,
                                       Long collaboratorId, Long supplierId, String description,
                                       ServiceOrderStatus status, Instant openedAt, Instant closedAt,
                                       List<ServiceOrderItem> items, Long version) {
        return new ServiceOrder(id, vehicleId, openedOdometerKm, executionType, collaboratorId, supplierId,
                description, status, openedAt, closedAt, items, version);
    }

    private static void validateExecutor(ExecutionType type, Long collaboratorId, Long supplierId) {
        if (type == ExecutionType.INTERNAL && (collaboratorId == null || supplierId != null)) {
            throw new BusinessRuleException("INVALID_EXECUTOR",
                    "OS interna exige um responsável e não pode ter fornecedor");
        }
        if (type == ExecutionType.EXTERNAL && (supplierId == null || collaboratorId != null)) {
            throw new BusinessRuleException("INVALID_EXECUTOR",
                    "OS externa exige um fornecedor e não pode ter responsável interno");
        }
    }

    public ServiceOrderItem addItem(NewItem item, Instant now) {
        ensureOpen();
        ServiceOrderItem created = ServiceOrderItem.create(item, now);
        items.add(created);
        return created;
    }

    /** Resolve um item pendente; quando todos estiverem resolvidos, a OS é fechada automaticamente. */
    public void resolveItem(Long itemId, ItemResolution resolution, Instant now) {
        ensureOpen();
        findItem(itemId).resolve(resolution, now);
        if (items.stream().allMatch(ServiceOrderItem::isResolved)) {
            status = ServiceOrderStatus.CLOSED;
            closedAt = now;
        }
    }

    public ServiceOrderItem findItem(Long itemId) {
        return items.stream()
                .filter(item -> item.getId() != null && item.getId().equals(itemId))
                .findFirst()
                .orElseThrow(() -> new NotFoundException(NotFoundException.Resource.SERVICE_ORDER_ITEM, itemId));
    }

    public CostSummary costs() {
        return items.stream().map(ServiceOrderItem::costs).reduce(CostSummary.ZERO, CostSummary::plus);
    }

    public boolean isOpen() {
        return status == ServiceOrderStatus.OPEN;
    }

    private void ensureOpen() {
        if (!isOpen()) {
            throw new BusinessRuleException("SERVICE_ORDER_CLOSED", "A OS está fechada e não pode ser alterada");
        }
    }

    public Long getId() {
        return id;
    }

    public Long getVehicleId() {
        return vehicleId;
    }

    public long getOpenedOdometerKm() {
        return openedOdometerKm;
    }

    public ExecutionType getExecutionType() {
        return executionType;
    }

    public Long getCollaboratorId() {
        return collaboratorId;
    }

    public Long getSupplierId() {
        return supplierId;
    }

    public String getDescription() {
        return description;
    }

    public ServiceOrderStatus getStatus() {
        return status;
    }

    public Instant getOpenedAt() {
        return openedAt;
    }

    public Instant getClosedAt() {
        return closedAt;
    }

    public List<ServiceOrderItem> getItems() {
        return List.copyOf(items);
    }

    public Long getVersion() {
        return version;
    }
}
