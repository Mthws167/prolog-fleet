package com.prolog.fleet.domain.serviceorder;

/** Filtros da listagem de OS. Campos nulos são ignorados. */
public record ServiceOrderFilter(ServiceOrderStatus status, Long vehicleId, ExecutionType executionType) {
}
