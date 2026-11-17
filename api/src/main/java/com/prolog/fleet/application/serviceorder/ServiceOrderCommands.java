package com.prolog.fleet.application.serviceorder;

import com.prolog.fleet.domain.serviceorder.ExecutionType;
import com.prolog.fleet.domain.serviceorder.NewItem;

import java.math.BigDecimal;
import java.util.List;

/** Comandos dos casos de uso de OS. */
public final class ServiceOrderCommands {

    private ServiceOrderCommands() {
    }

    public record Open(Long vehicleId, long odometerKm, ExecutionType executionType, Long collaboratorId,
                       Long supplierId, String description, List<NewItem> items) {
    }

    public record ResolveItem(List<ServiceInput> services, List<ProductInput> products, BigDecimal laborCost,
                              String notes) {

        public ResolveItem {
            services = services == null ? List.of() : services;
            products = products == null ? List.of() : products;
        }
    }

    public record ServiceInput(Long serviceTypeId, String description, BigDecimal cost) {
    }

    public record ProductInput(Long productId, BigDecimal quantity) {
    }
}
