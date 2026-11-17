package com.prolog.fleet.domain.serviceorder;

import java.math.BigDecimal;
import java.util.List;

/** Dados registrados ao resolver um item: serviços, produtos, mão de obra e observações. */
public record ItemResolution(List<PerformedService> services, List<UsedProduct> products, BigDecimal laborCost,
                             String notes) {

    public ItemResolution {
        services = services == null ? List.of() : List.copyOf(services);
        products = products == null ? List.of() : List.copyOf(products);
        laborCost = laborCost == null ? BigDecimal.ZERO : laborCost;
    }
}
