package com.prolog.fleet.domain.shared;

/**
 * Base de todas as exceções de domínio. O {@code code} é estável e pode ser usado pelo client.
 */
public abstract class DomainException extends RuntimeException {

    private final String code;

    protected DomainException(String code, String message) {
        super(message);
        this.code = code;
    }

    public String getCode() {
        return code;
    }
}
