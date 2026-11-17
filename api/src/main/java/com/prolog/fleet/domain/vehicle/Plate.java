package com.prolog.fleet.domain.vehicle;

import com.prolog.fleet.domain.shared.BusinessRuleException;

import java.util.regex.Pattern;

/**
 * Placa brasileira. Aceita o padrão antigo (ABC1234) e o Mercosul (ABC1D23).
 * É normalizada para maiúsculas, sem hífen nem espaços.
 */
public record Plate(String value) {

    private static final Pattern FORMAT = Pattern.compile("^[A-Z]{3}[0-9][A-Z0-9][0-9]{2}$");

    public Plate {
        if (value == null) {
            throw new BusinessRuleException("FIELD_REQUIRED", "Placa é obrigatória");
        }
        value = normalize(value);
        if (!FORMAT.matcher(value).matches()) {
            throw new BusinessRuleException("INVALID_PLATE", "Placa inválida. Use ABC1234 ou ABC1D23");
        }
    }

    public static String normalize(String raw) {
        return raw.replaceAll("[\s-]", "").toUpperCase();
    }

    @Override
    public String toString() {
        return value;
    }
}
