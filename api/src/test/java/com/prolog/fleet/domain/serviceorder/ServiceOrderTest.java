package com.prolog.fleet.domain.serviceorder;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.shared.NotFoundException;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class ServiceOrderTest {

    static final Instant NOW = Instant.parse("2026-11-16T12:00:00Z");

    static ServiceOrder openWithTwoPersistedItems() {
        ServiceOrderItem item1 = ServiceOrderItem.restore(1L, "Troca de óleo", Priority.MEDIUM, ItemStatus.PENDING,
                BigDecimal.ZERO, null, null, NOW, List.of(), List.of());
        ServiceOrderItem item2 = ServiceOrderItem.restore(2L, "Freio", Priority.HIGH, ItemStatus.PENDING,
                BigDecimal.ZERO, null, null, NOW, List.of(), List.of());
        return ServiceOrder.restore(10L, 1L, 1000, ExecutionType.INTERNAL, 5L, null, null, ServiceOrderStatus.OPEN,
                NOW, null, List.of(item1, item2), 0L);
    }

    @Test
    void internalOrderRequiresCollaboratorAndNoSupplier() {
        List<NewItem> items = List.of(new NewItem("Ruído", Priority.LOW));
        assertThatThrownBy(() -> ServiceOrder.open(1L, 0, ExecutionType.INTERNAL, null, null, null, items, NOW))
                .extracting("code").isEqualTo("INVALID_EXECUTOR");
        assertThatThrownBy(() -> ServiceOrder.open(1L, 0, ExecutionType.INTERNAL, 1L, 2L, null, items, NOW))
                .extracting("code").isEqualTo("INVALID_EXECUTOR");
        assertThat(ServiceOrder.open(1L, 0, ExecutionType.INTERNAL, 1L, null, null, items, NOW).isOpen()).isTrue();
    }

    @Test
    void externalOrderRequiresSupplierAndNoCollaborator() {
        List<NewItem> items = List.of(new NewItem("Ruído", Priority.LOW));
        assertThatThrownBy(() -> ServiceOrder.open(1L, 0, ExecutionType.EXTERNAL, null, null, null, items, NOW))
                .extracting("code").isEqualTo("INVALID_EXECUTOR");
        assertThatThrownBy(() -> ServiceOrder.open(1L, 0, ExecutionType.EXTERNAL, 1L, 2L, null, items, NOW))
                .extracting("code").isEqualTo("INVALID_EXECUTOR");
        ServiceOrder order = ServiceOrder.open(1L, 0, ExecutionType.EXTERNAL, null, 2L, " Desc ", items, NOW);
        assertThat(order.getSupplierId()).isEqualTo(2L);
        assertThat(order.getDescription()).isEqualTo("Desc");
    }

    @Test
    void orderNeedsAtLeastOneItemAndItemsStartPending() {
        assertThatThrownBy(() -> ServiceOrder.open(1L, 0, ExecutionType.INTERNAL, 1L, null, null, List.of(), NOW))
                .extracting("code").isEqualTo("SERVICE_ORDER_WITHOUT_ITEMS");
        ServiceOrder order = ServiceOrder.open(1L, 0, ExecutionType.INTERNAL, 1L, null, null,
                List.of(new NewItem("A", Priority.HIGH), new NewItem("B", Priority.LOW)), NOW);
        assertThat(order.getItems()).allMatch(i -> i.getStatus() == ItemStatus.PENDING);
        assertThat(order.getStatus()).isEqualTo(ServiceOrderStatus.OPEN);
    }

    @Test
    void itemRequiresDescriptionAndPriority() {
        assertThatThrownBy(() -> ServiceOrder.open(1L, 0, ExecutionType.INTERNAL, 1L, null, null,
                List.of(new NewItem(" ", Priority.HIGH)), NOW)).isInstanceOf(BusinessRuleException.class);
        assertThatThrownBy(() -> ServiceOrder.open(1L, 0, ExecutionType.INTERNAL, 1L, null, null,
                List.of(new NewItem("A", null)), NOW)).isInstanceOf(BusinessRuleException.class);
    }

    @Test
    void closesAutomaticallyWhenAllItemsAreResolved() {
        ServiceOrder order = openWithTwoPersistedItems();
        order.resolveItem(1L, new ItemResolution(List.of(), List.of(), BigDecimal.TEN, null), NOW);
        assertThat(order.getStatus()).isEqualTo(ServiceOrderStatus.OPEN);
        assertThat(order.getClosedAt()).isNull();

        Instant later = NOW.plusSeconds(3600);
        order.resolveItem(2L, new ItemResolution(List.of(), List.of(), BigDecimal.ONE, "ok"), later);
        assertThat(order.getStatus()).isEqualTo(ServiceOrderStatus.CLOSED);
        assertThat(order.getClosedAt()).isEqualTo(later);
    }

    @Test
    void itemCannotBeResolvedTwice() {
        ServiceOrder order = openWithTwoPersistedItems();
        order.resolveItem(1L, new ItemResolution(null, null, null, null), NOW);
        assertThatThrownBy(() -> order.resolveItem(1L, new ItemResolution(null, null, null, null), NOW))
                .extracting("code").isEqualTo("ITEM_ALREADY_RESOLVED");
    }

    @Test
    void closedOrderCannotBeChanged() {
        ServiceOrder order = openWithTwoPersistedItems();
        order.resolveItem(1L, new ItemResolution(null, null, null, null), NOW);
        order.resolveItem(2L, new ItemResolution(null, null, null, null), NOW);
        assertThatThrownBy(() -> order.addItem(new NewItem("Novo", Priority.LOW), NOW))
                .extracting("code").isEqualTo("SERVICE_ORDER_CLOSED");
    }

    @Test
    void unknownItemIsNotFound() {
        assertThatThrownBy(() -> openWithTwoPersistedItems().resolveItem(99L,
                new ItemResolution(null, null, null, null), NOW)).isInstanceOf(NotFoundException.class);
    }

    @Test
    void costsAreDetailedPerItemAndConsolidatedForTheOrder() {
        ServiceOrder order = openWithTwoPersistedItems();
        order.resolveItem(1L, new ItemResolution(
                List.of(PerformedService.of(1L, "Troca de óleo", null, new BigDecimal("80.00"))),
                List.of(UsedProduct.of(1L, "Filtro", new BigDecimal("1"), new BigDecimal("85.90")),
                        UsedProduct.of(2L, "Óleo", new BigDecimal("28"), new BigDecimal("32.50"))),
                new BigDecimal("120.00"), null), NOW);
        order.resolveItem(2L, new ItemResolution(
                List.of(PerformedService.of(2L, "Troca de peça", null, new BigDecimal("150.00"))),
                List.of(UsedProduct.of(3L, "Graxa", new BigDecimal("0.5"), new BigDecimal("28.00"))),
                new BigDecimal("250.00"), null), NOW);

        CostSummary item1 = order.findItem(1L).costs();
        assertThat(item1.products()).isEqualByComparingTo("995.90");
        assertThat(item1.services()).isEqualByComparingTo("80.00");
        assertThat(item1.labor()).isEqualByComparingTo("120.00");
        assertThat(item1.total()).isEqualByComparingTo("1195.90");

        CostSummary total = order.costs();
        assertThat(total.products()).isEqualByComparingTo("1009.90");
        assertThat(total.services()).isEqualByComparingTo("230.00");
        assertThat(total.labor()).isEqualByComparingTo("370.00");
        assertThat(total.total()).isEqualByComparingTo("1609.90");
    }

    @Test
    void negativeCostsAreRejected() {
        assertThatThrownBy(() -> PerformedService.of(1L, "x", null, new BigDecimal("-1"))).isInstanceOf(BusinessRuleException.class);
        assertThatThrownBy(() -> UsedProduct.of(1L, "x", BigDecimal.ZERO, BigDecimal.ONE)).isInstanceOf(BusinessRuleException.class);
        ServiceOrder order = openWithTwoPersistedItems();
        assertThatThrownBy(() -> order.resolveItem(1L,
                new ItemResolution(null, null, new BigDecimal("-5"), null), NOW)).isInstanceOf(BusinessRuleException.class);
    }
}
