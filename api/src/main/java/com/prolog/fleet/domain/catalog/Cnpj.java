package com.prolog.fleet.domain.catalog;

import com.prolog.fleet.domain.shared.BusinessRuleException;

/** CNPJ com validação dos dígitos verificadores. Armazenado apenas com dígitos. */
public record Cnpj(String value) {

    private static final int[] WEIGHTS_1 = {5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2};
    private static final int[] WEIGHTS_2 = {6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2};

    public Cnpj {
        if (value == null) {
            throw new BusinessRuleException("FIELD_REQUIRED", "CNPJ é obrigatório");
        }
        value = value.replaceAll("\\D", "");
        if (!isValid(value)) {
            throw new BusinessRuleException("INVALID_CNPJ", "CNPJ inválido");
        }
    }

    private static boolean isValid(String digits) {
        if (digits.length() != 14 || digits.chars().distinct().count() == 1) {
            return false;
        }
        return checkDigit(digits, WEIGHTS_1) == Character.getNumericValue(digits.charAt(12))
                && checkDigit(digits, WEIGHTS_2) == Character.getNumericValue(digits.charAt(13));
    }

    private static int checkDigit(String digits, int[] weights) {
        int sum = 0;
        for (int i = 0; i < weights.length; i++) {
            sum += Character.getNumericValue(digits.charAt(i)) * weights[i];
        }
        int remainder = sum % 11;
        return remainder < 2 ? 0 : 11 - remainder;
    }

    /** Formato 00.000.000/0000-00. */
    public String formatted() {
        return value.substring(0, 2) + "." + value.substring(2, 5) + "." + value.substring(5, 8) + "/"
                + value.substring(8, 12) + "-" + value.substring(12);
    }
}
