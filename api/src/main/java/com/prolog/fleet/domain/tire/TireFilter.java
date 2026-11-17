package com.prolog.fleet.domain.tire;

import java.math.BigDecimal;

/** Filtros da listagem de pneus. Campos nulos são ignorados. Medida: largura, altura e aro. */
public record TireFilter(String search, TireStatus status, Integer width, Integer aspectRatio, BigDecimal rim) {

    public TireFilter(String search, TireStatus status) {
        this(search, status, null, null, null);
    }
}
