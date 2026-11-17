package com.prolog.fleet.domain.shared;

/** Recurso inexistente. */
public class NotFoundException extends DomainException {

    public NotFoundException(String resource, Object id) {
        super(resource.toUpperCase() + "_NOT_FOUND", resource + " não encontrado(a): " + id);
    }
}
