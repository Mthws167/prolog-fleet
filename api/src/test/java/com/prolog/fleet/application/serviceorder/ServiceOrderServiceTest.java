package com.prolog.fleet.application.serviceorder;

import com.prolog.fleet.domain.catalog.CollaboratorRepository;
import com.prolog.fleet.domain.catalog.MeasurementUnit;
import com.prolog.fleet.domain.catalog.Product;
import com.prolog.fleet.domain.catalog.ProductRepository;
import com.prolog.fleet.domain.catalog.ServiceTypeRepository;
import com.prolog.fleet.domain.catalog.SupplierRepository;
import com.prolog.fleet.domain.serviceorder.ExecutionType;
import com.prolog.fleet.domain.serviceorder.ItemStatus;
import com.prolog.fleet.domain.serviceorder.NewItem;
import com.prolog.fleet.domain.serviceorder.Priority;
import com.prolog.fleet.domain.serviceorder.ServiceOrder;
import com.prolog.fleet.domain.serviceorder.ServiceOrderAttachmentRepository;
import com.prolog.fleet.domain.serviceorder.ServiceOrderItem;
import com.prolog.fleet.domain.serviceorder.ServiceOrderRepository;
import com.prolog.fleet.domain.serviceorder.ServiceOrderStatus;
import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.vehicle.Plate;
import com.prolog.fleet.domain.vehicle.Vehicle;
import com.prolog.fleet.domain.vehicle.VehicleRepository;
import com.prolog.fleet.domain.vehicle.VehicleStatus;
import com.prolog.fleet.domain.vehicle.VehicleType;
import com.prolog.fleet.domain.catalog.Collaborator;
import com.prolog.fleet.domain.catalog.CollaboratorRole;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.Spy;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ServiceOrderServiceTest {

    static final Instant NOW = Instant.parse("2026-11-16T12:00:00Z");

    @Mock ServiceOrderRepository orders;
    @Mock ServiceOrderAttachmentRepository attachments;
    @Mock VehicleRepository vehicles;
    @Mock CollaboratorRepository collaborators;
    @Mock SupplierRepository suppliers;
    @Mock ServiceTypeRepository serviceTypes;
    @Mock ProductRepository products;
    @Spy Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);
    @InjectMocks ServiceOrderService service;

    Vehicle vehicle(long km) {
        return Vehicle.restore(1L, new Plate("ABC1234"), "VW", "X", new VehicleType(1L, "Truck", List.of()), 2024,
                2024, km, VehicleStatus.ACTIVE, NOW, 0L);
    }

    @Test
    void openingRejectsOdometerLowerThanVehicle() {
        when(vehicles.findById(1L)).thenReturn(Optional.of(vehicle(10_000)));
        when(collaborators.findById(5L)).thenReturn(Optional.of(new Collaborator(5L, "Carlos", CollaboratorRole.MECHANIC)));

        assertThatThrownBy(() -> service.open(new ServiceOrderCommands.Open(1L, 9_000, ExecutionType.INTERNAL, 5L,
                null, null, List.of(new NewItem("Freio", Priority.HIGH)))))
                .isInstanceOf(BusinessRuleException.class)
                .extracting("code").isEqualTo("ODOMETER_DECREASE");
        verify(orders, never()).save(any());
    }

    @Test
    void resolvingConsumesStockWithFrozenUnitCost() {
        ServiceOrderItem item = ServiceOrderItem.restore(3L, "Troca de óleo", Priority.MEDIUM, ItemStatus.PENDING,
                BigDecimal.ZERO, null, null, NOW, List.of(), List.of());
        ServiceOrder order = ServiceOrder.restore(10L, 1L, 100, ExecutionType.INTERNAL, 5L, null, null,
                ServiceOrderStatus.OPEN, NOW, null, List.of(item), 0L);
        Product oil = Product.restore(8L, "Óleo", MeasurementUnit.LITER, new BigDecimal("32.50"), new BigDecimal("30"), 0L);
        when(orders.findByIdForUpdate(10L)).thenReturn(Optional.of(order));
        when(products.findAllByIds(List.of(8L))).thenReturn(List.of(oil));
        when(orders.save(any())).thenAnswer(inv -> inv.getArgument(0));
        when(vehicles.findById(anyLong())).thenReturn(Optional.of(vehicle(100)));
        when(collaborators.findById(5L)).thenReturn(Optional.of(new Collaborator(5L, "Carlos", CollaboratorRole.MECHANIC)));

        ServiceOrderViews.Details details = service.resolveItem(10L, 3L, new ServiceOrderCommands.ResolveItem(
                List.of(), List.of(new ServiceOrderCommands.ProductInput(8L, new BigDecimal("28"))),
                new BigDecimal("120"), null));

        assertThat(oil.getStockQuantity()).isEqualByComparingTo("2");
        verify(products).save(oil);
        assertThat(details.order().getStatus()).isEqualTo(ServiceOrderStatus.CLOSED);
        assertThat(details.order().costs().products()).isEqualByComparingTo("910.00");
        assertThat(details.order().costs().total()).isEqualByComparingTo("1030.00");
    }

    @Test
    void resolvingOnClosedOrderIsRejectedBeforeTouchingStock() {
        ServiceOrder closed = ServiceOrder.restore(10L, 1L, 100, ExecutionType.INTERNAL, 5L, null, null,
                ServiceOrderStatus.CLOSED, NOW, NOW, List.of(), 0L);
        when(orders.findByIdForUpdate(10L)).thenReturn(Optional.of(closed));

        assertThatThrownBy(() -> service.resolveItem(10L, 3L, new ServiceOrderCommands.ResolveItem(null, null,
                BigDecimal.ZERO, null))).extracting("code").isEqualTo("SERVICE_ORDER_CLOSED");
        verify(products, never()).save(any());
    }
}
