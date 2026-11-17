package com.prolog.fleet.infrastructure.persistence.adapter;

import com.prolog.fleet.domain.serviceorder.ExecutionType;
import com.prolog.fleet.domain.serviceorder.ItemStatus;
import com.prolog.fleet.domain.serviceorder.PerformedService;
import com.prolog.fleet.domain.serviceorder.Priority;
import com.prolog.fleet.domain.serviceorder.ServiceOrder;
import com.prolog.fleet.domain.serviceorder.ServiceOrderFilter;
import com.prolog.fleet.domain.serviceorder.ServiceOrderItem;
import com.prolog.fleet.domain.serviceorder.ServiceOrderRepository;
import com.prolog.fleet.domain.serviceorder.ServiceOrderStatus;
import com.prolog.fleet.domain.serviceorder.UsedProduct;
import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;
import com.prolog.fleet.infrastructure.persistence.entity.ItemProductEntity;
import com.prolog.fleet.infrastructure.persistence.entity.ItemServiceEntity;
import com.prolog.fleet.infrastructure.persistence.entity.ProductEntity;
import com.prolog.fleet.infrastructure.persistence.entity.ServiceOrderEntity;
import com.prolog.fleet.infrastructure.persistence.entity.ServiceOrderItemEntity;
import com.prolog.fleet.infrastructure.persistence.entity.ServiceTypeEntity;
import com.prolog.fleet.infrastructure.persistence.repository.ServiceOrderJpaRepository;
import jakarta.persistence.EntityManager;
import jakarta.persistence.criteria.Predicate;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Optional;

/** Persiste o agregado OS (OS + itens + serviços + produtos) mantendo os ids já existentes. */
@Component
class ServiceOrderPersistenceAdapter implements ServiceOrderRepository {

    private static final Map<String, String> SORTS = Map.of(
            "openedAt", "openedAt",
            "status", "status",
            "id", "id");

    private final ServiceOrderJpaRepository orders;
    private final EntityManager entityManager;

    ServiceOrderPersistenceAdapter(ServiceOrderJpaRepository orders, EntityManager entityManager) {
        this.orders = orders;
        this.entityManager = entityManager;
    }

    @Override
    public Optional<ServiceOrder> findById(Long id) {
        return orders.findById(id).map(ServiceOrderPersistenceAdapter::toDomain);
    }

    @Override
    public Optional<ServiceOrder> findByIdForUpdate(Long id) {
        return orders.findByIdForUpdate(id).map(ServiceOrderPersistenceAdapter::toDomain);
    }

    @Override
    public ServiceOrder save(ServiceOrder order) {
        ServiceOrderEntity entity = order.getId() == null
                ? new ServiceOrderEntity()
                : orders.findById(order.getId()).orElseThrow();
        entity.setVehicleId(order.getVehicleId());
        entity.setOpenedOdometerKm(order.getOpenedOdometerKm());
        entity.setExecutionType(order.getExecutionType().name());
        entity.setCollaboratorId(order.getCollaboratorId());
        entity.setSupplierId(order.getSupplierId());
        entity.setDescription(order.getDescription());
        entity.setStatus(order.getStatus().name());
        entity.setOpenedAt(order.getOpenedAt());
        entity.setClosedAt(order.getClosedAt());
        for (ServiceOrderItem item : order.getItems()) {
            ServiceOrderItemEntity itemEntity = item.getId() == null
                    ? newItem(entity)
                    : entity.getItems().stream().filter(i -> Objects.equals(i.getId(), item.getId())).findFirst()
                    .orElseThrow();
            copyItem(item, itemEntity);
        }
        return toDomain(orders.saveAndFlush(entity));
    }

    private static ServiceOrderItemEntity newItem(ServiceOrderEntity order) {
        ServiceOrderItemEntity item = new ServiceOrderItemEntity();
        item.setServiceOrder(order);
        order.getItems().add(item);
        return item;
    }

    private void copyItem(ServiceOrderItem item, ServiceOrderItemEntity entity) {
        entity.setDescription(item.getDescription());
        entity.setPriority(item.getPriority().name());
        entity.setStatus(item.getStatus().name());
        entity.setLaborCost(item.getLaborCost());
        entity.setResolutionNotes(item.getResolutionNotes());
        entity.setCreatedAt(item.getCreatedAt());
        entity.setResolvedAt(item.getResolvedAt());
        // serviços e produtos só são acrescentados (nunca alterados) após registrados
        for (PerformedService service : item.getServices()) {
            if (service.id() == null) {
                ItemServiceEntity s = new ItemServiceEntity();
                s.setItem(entity);
                s.setServiceType(entityManager.getReference(ServiceTypeEntity.class, service.serviceTypeId()));
                s.setDescription(service.description());
                s.setCost(service.cost());
                entity.getServices().add(s);
            }
        }
        for (UsedProduct product : item.getProducts()) {
            if (product.id() == null) {
                ItemProductEntity p = new ItemProductEntity();
                p.setItem(entity);
                p.setProduct(entityManager.getReference(ProductEntity.class, product.productId()));
                p.setQuantity(product.quantity());
                p.setUnitCost(product.unitCost());
                entity.getProducts().add(p);
            }
        }
    }

    @Override
    public PageResult<ServiceOrder> search(ServiceOrderFilter filter, PageQuery page) {
        Specification<ServiceOrderEntity> spec = (root, query, cb) -> {
            List<Predicate> predicates = new ArrayList<>();
            if (filter.status() != null) {
                predicates.add(cb.equal(root.get("status"), filter.status().name()));
            }
            if (filter.vehicleId() != null) {
                predicates.add(cb.equal(root.get("vehicleId"), filter.vehicleId()));
            }
            if (filter.executionType() != null) {
                predicates.add(cb.equal(root.get("executionType"), filter.executionType().name()));
            }
            return cb.and(predicates.toArray(Predicate[]::new));
        };
        PageQuery effective = page.sort() == null ? new PageQuery(page.page(), page.size(), "openedAt", false) : page;
        return Paging.toResult(orders.findAll(spec, Paging.toPageable(effective, SORTS, "openedAt")),
                ServiceOrderPersistenceAdapter::toDomain);
    }

    private static ServiceOrder toDomain(ServiceOrderEntity e) {
        List<ServiceOrderItem> items = e.getItems().stream().map(ServiceOrderPersistenceAdapter::toDomain).toList();
        return ServiceOrder.restore(e.getId(), e.getVehicleId(), e.getOpenedOdometerKm(),
                ExecutionType.valueOf(e.getExecutionType()), e.getCollaboratorId(), e.getSupplierId(),
                e.getDescription(), ServiceOrderStatus.valueOf(e.getStatus()), e.getOpenedAt(), e.getClosedAt(),
                items, e.getVersion());
    }

    private static ServiceOrderItem toDomain(ServiceOrderItemEntity e) {
        List<PerformedService> services = e.getServices().stream()
                .map(s -> new PerformedService(s.getId(), s.getServiceType().getId(), s.getServiceType().getName(),
                        s.getDescription(), s.getCost()))
                .toList();
        List<UsedProduct> products = e.getProducts().stream()
                .map(p -> new UsedProduct(p.getId(), p.getProduct().getId(), p.getProduct().getName(),
                        p.getQuantity(), p.getUnitCost()))
                .toList();
        return ServiceOrderItem.restore(e.getId(), e.getDescription(), Priority.valueOf(e.getPriority()),
                ItemStatus.valueOf(e.getStatus()), e.getLaborCost(), e.getResolutionNotes(), e.getResolvedAt(),
                e.getCreatedAt(), services, products);
    }
}
