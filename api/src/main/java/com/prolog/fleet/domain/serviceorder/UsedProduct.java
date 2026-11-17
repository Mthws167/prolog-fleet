package com.prolog.fleet.domain.serviceorder;

import com.prolog.fleet.domain.shared.Guard;

import java.math.BigDecimal;

/**
 * Produto do estoque utilizado ao resolver um item. O custo unitário é copiado do produto no momento do uso
 * para que alterações futuras de preço não mudem o custo histórico da OS.
 */
public record UsedProduct(Long id, Long productId, String productName, BigDecimal quantity, BigDecimal unitCost) {

    public static UsedProduct of(Long productId, String productName, BigDecimal quantity, BigDecimal unitCost) {
        return new UsedProduct(null,
                Guard.requireNonNull(productId, "Produto"),
                productName,
                Guard.requirePositive(quantity, "Quantidade"),
                Guard.requireNonNegative(unitCost, "Custo unitário"));
    }

    public BigDecimal totalCost() {
        return quantity.multiply(unitCost);
    }
}
