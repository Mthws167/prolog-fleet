package com.prolog.fleet.domain.serviceorder;

/** Item/problema informado na abertura ou adicionado a uma OS aberta. */
public record NewItem(String description, Priority priority) {
}
