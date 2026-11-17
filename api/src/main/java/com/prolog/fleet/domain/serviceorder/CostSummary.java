package com.prolog.fleet.domain.serviceorder;

import java.math.BigDecimal;
import java.math.RoundingMode;

/** Custos detalhados de um item ou da OS inteira. */
public record CostSummary(BigDecimal products, BigDecimal services, BigDecimal labor) {

    public static final CostSummary ZERO = new CostSummary(BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO);

    public CostSummary {
        products = products.setScale(2, RoundingMode.HALF_UP);
        services = services.setScale(2, RoundingMode.HALF_UP);
        labor = labor.setScale(2, RoundingMode.HALF_UP);
    }

    public BigDecimal total() {
        return products.add(services).add(labor);
    }

    public CostSummary plus(CostSummary other) {
        return new CostSummary(products.add(other.products), services.add(other.services), labor.add(other.labor));
    }
}
