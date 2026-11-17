package com.prolog.fleet.domain.catalog;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import java.math.BigDecimal;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class CatalogDomainTest {

    @Test
    void validCnpjIsNormalizedAndFormatted() {
        Cnpj cnpj = new Cnpj("11.222.333/0001-81");
        assertThat(cnpj.value()).isEqualTo("11222333000181");
        assertThat(cnpj.formatted()).isEqualTo("11.222.333/0001-81");
    }

    @ParameterizedTest
    @ValueSource(strings = {"11.222.333/0001-82", "11111111111111", "123", "abcdefghijklmn"})
    void invalidCnpjIsRejected(String value) {
        assertThatThrownBy(() -> new Cnpj(value)).isInstanceOf(BusinessRuleException.class);
    }

    @Test
    void productConsumptionDecrementsStock() {
        Product product = Product.create("Filtro", MeasurementUnit.UNIT, new BigDecimal("85.90"), new BigDecimal("3"));
        product.consume(new BigDecimal("2"));
        assertThat(product.getStockQuantity()).isEqualByComparingTo("1");
    }

    @Test
    void stockCannotGoNegative() {
        Product product = Product.create("Óleo", MeasurementUnit.LITER, BigDecimal.TEN, new BigDecimal("1.5"));
        assertThatThrownBy(() -> product.consume(new BigDecimal("1.6")))
                .extracting("code").isEqualTo("INSUFFICIENT_STOCK");
        assertThatThrownBy(() -> product.consume(BigDecimal.ZERO)).isInstanceOf(BusinessRuleException.class);
    }

    @Test
    void collaboratorAndSupplierRequireName() {
        assertThatThrownBy(() -> Collaborator.create(" ", CollaboratorRole.MECHANIC)).isInstanceOf(BusinessRuleException.class);
        assertThatThrownBy(() -> Supplier.create("", new Cnpj("11222333000181"))).isInstanceOf(BusinessRuleException.class);
    }
}
