package com.prolog.fleet.domain.shared;

/** Conflito de unicidade ou de estado concorrente. */
public class ConflictException extends DomainException {

    public ConflictException(String code, String message) {
        super(code, message);
    }
}
