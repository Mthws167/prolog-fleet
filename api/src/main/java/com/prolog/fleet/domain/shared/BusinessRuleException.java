package com.prolog.fleet.domain.shared;

/** Violação de uma regra de negócio (invariante). */
public class BusinessRuleException extends DomainException {

    public BusinessRuleException(String code, String message) {
        super(code, message);
    }
}
