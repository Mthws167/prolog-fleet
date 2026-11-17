package com.prolog.fleet.domain.serviceorder;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.shared.Guard;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;

/** Item/problema de uma OS. Nasce pendente e passa a resolvido uma única vez. */
public class ServiceOrderItem {

    private final Long id;
    private final String description;
    private final Priority priority;
    private ItemStatus status;
    private BigDecimal laborCost;
    private String resolutionNotes;
    private Instant resolvedAt;
    private final Instant createdAt;
    private final List<PerformedService> services;
    private final List<UsedProduct> products;

    private ServiceOrderItem(Long id, String description, Priority priority, ItemStatus status, BigDecimal laborCost,
                             String resolutionNotes, Instant resolvedAt, Instant createdAt,
                             List<PerformedService> services, List<UsedProduct> products) {
        this.id = id;
        this.description = description;
        this.priority = priority;
        this.status = status;
        this.laborCost = laborCost;
        this.resolutionNotes = resolutionNotes;
        this.resolvedAt = resolvedAt;
        this.createdAt = createdAt;
        this.services = new ArrayList<>(services);
        this.products = new ArrayList<>(products);
    }

    static ServiceOrderItem create(NewItem item, Instant now) {
        Guard.requireNonNull(item, "Item");
        return new ServiceOrderItem(null,
                Guard.requireText(item.description(), "Descrição do item", 500),
                Guard.requireNonNull(item.priority(), "Prioridade"),
                ItemStatus.PENDING, BigDecimal.ZERO, null, null, now, List.of(), List.of());
    }

    public static ServiceOrderItem restore(Long id, String description, Priority priority, ItemStatus status,
                                           BigDecimal laborCost, String resolutionNotes, Instant resolvedAt,
                                           Instant createdAt, List<PerformedService> services,
                                           List<UsedProduct> products) {
        return new ServiceOrderItem(id, description, priority, status, laborCost, resolutionNotes, resolvedAt,
                createdAt, services, products);
    }

    void resolve(ItemResolution resolution, Instant now) {
        if (status == ItemStatus.RESOLVED) {
            throw new BusinessRuleException("ITEM_ALREADY_RESOLVED", "Este item já foi resolvido");
        }
        Guard.requireNonNull(resolution, "Resolução");
        this.laborCost = Guard.requireNonNegative(resolution.laborCost(), "Custo de mão de obra");
        this.resolutionNotes = Guard.optionalText(resolution.notes(), "Observações", 1000);
        this.services.addAll(resolution.services());
        this.products.addAll(resolution.products());
        this.status = ItemStatus.RESOLVED;
        this.resolvedAt = now;
    }

    public CostSummary costs() {
        BigDecimal productsCost = products.stream().map(UsedProduct::totalCost).reduce(BigDecimal.ZERO, BigDecimal::add);
        BigDecimal servicesCost = services.stream().map(PerformedService::cost).reduce(BigDecimal.ZERO, BigDecimal::add);
        return new CostSummary(productsCost, servicesCost, laborCost);
    }

    public boolean isResolved() {
        return status == ItemStatus.RESOLVED;
    }

    public Long getId() {
        return id;
    }

    public String getDescription() {
        return description;
    }

    public Priority getPriority() {
        return priority;
    }

    public ItemStatus getStatus() {
        return status;
    }

    public BigDecimal getLaborCost() {
        return laborCost;
    }

    public String getResolutionNotes() {
        return resolutionNotes;
    }

    public Instant getResolvedAt() {
        return resolvedAt;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }

    public List<PerformedService> getServices() {
        return List.copyOf(services);
    }

    public List<UsedProduct> getProducts() {
        return List.copyOf(products);
    }
}
