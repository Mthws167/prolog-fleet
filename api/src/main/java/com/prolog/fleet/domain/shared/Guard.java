package com.prolog.fleet.domain.shared;

import java.math.BigDecimal;

/** Validações reutilizáveis das entidades de domínio. */
public final class Guard {

    private Guard() {
    }

    public static String requireText(String value, String field, int maxLength) {
        if (value == null || value.isBlank()) {
            throw new BusinessRuleException("FIELD_REQUIRED", field + " é obrigatório(a)");
        }
        String trimmed = value.trim();
        if (trimmed.length() > maxLength) {
            throw new BusinessRuleException("FIELD_TOO_LONG", field + " deve ter no máximo " + maxLength + " caracteres");
        }
        return trimmed;
    }

    public static String optionalText(String value, String field, int maxLength) {
        if (value == null || value.isBlank()) {
            return null;
        }
        return requireText(value, field, maxLength);
    }

    public static <T> T requireNonNull(T value, String field) {
        if (value == null) {
            throw new BusinessRuleException("FIELD_REQUIRED", field + " é obrigatório(a)");
        }
        return value;
    }

    public static BigDecimal requireNonNegative(BigDecimal value, String field) {
        requireNonNull(value, field);
        if (value.signum() < 0) {
            throw new BusinessRuleException("NEGATIVE_VALUE", field + " não pode ser negativo(a)");
        }
        return value;
    }

    public static BigDecimal requirePositive(BigDecimal value, String field) {
        requireNonNull(value, field);
        if (value.signum() <= 0) {
            throw new BusinessRuleException("NON_POSITIVE_VALUE", field + " deve ser maior que zero");
        }
        return value;
    }
}
