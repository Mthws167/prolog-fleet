package com.prolog.fleet.domain.shared;

/**
 * Parâmetro de consulta inválido (ex.: campo de ordenação fora da lista permitida). É erro do pedido (400),
 * não violação de regra de negócio (422).
 */
public class InvalidQueryException extends DomainException {

    public InvalidQueryException(String code, String message) {
        super(code, message);
    }
}
