package com.prolog.fleet.domain.catalog;

import com.prolog.fleet.domain.shared.Guard;

/** Fornecedor externo (empresa identificada por CNPJ) que executa OS externas. */
public record Supplier(Long id, String name, Cnpj cnpj) {

    public static Supplier create(String name, Cnpj cnpj) {
        return new Supplier(null, Guard.requireText(name, "Nome", 120), Guard.requireNonNull(cnpj, "CNPJ"));
    }
}
