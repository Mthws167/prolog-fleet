package com.prolog.fleet.domain.catalog;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.shared.Guard;

import java.math.BigDecimal;

/** Produto do estoque utilizado na resolução de itens da OS. */
public class Product {

    private final Long id;
    private final String name;
    private final MeasurementUnit unit;
    private final BigDecimal unitCost;
    private BigDecimal stockQuantity;
    private final Long version;

    private Product(Long id, String name, MeasurementUnit unit, BigDecimal unitCost, BigDecimal stockQuantity,
                    Long version) {
        this.id = id;
        this.name = name;
        this.unit = unit;
        this.unitCost = unitCost;
        this.stockQuantity = stockQuantity;
        this.version = version;
    }

    public static Product create(String name, MeasurementUnit unit, BigDecimal unitCost, BigDecimal stockQuantity) {
        return new Product(null,
                Guard.requireText(name, "Nome", 100),
                Guard.requireNonNull(unit, "Unidade"),
                Guard.requireNonNegative(unitCost, "Custo unitário"),
                Guard.requireNonNegative(stockQuantity, "Quantidade em estoque"),
                null);
    }

    public static Product restore(Long id, String name, MeasurementUnit unit, BigDecimal unitCost,
                                  BigDecimal stockQuantity, Long version) {
        return new Product(id, name, unit, unitCost, stockQuantity, version);
    }

    /** Baixa do estoque ao ser utilizado em uma OS. */
    public void consume(BigDecimal quantity) {
        Guard.requirePositive(quantity, "Quantidade");
        if (quantity.compareTo(stockQuantity) > 0) {
            throw new BusinessRuleException("INSUFFICIENT_STOCK",
                    "Estoque insuficiente para " + name + ". Disponível: " + stockQuantity.toPlainString());
        }
        stockQuantity = stockQuantity.subtract(quantity);
    }

    public Long getId() {
        return id;
    }

    public String getName() {
        return name;
    }

    public MeasurementUnit getUnit() {
        return unit;
    }

    public BigDecimal getUnitCost() {
        return unitCost;
    }

    public BigDecimal getStockQuantity() {
        return stockQuantity;
    }

    public Long getVersion() {
        return version;
    }
}
