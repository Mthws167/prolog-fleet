package com.prolog.fleet.domain.vehicle;

/** Filtros da listagem de veículos. Campos nulos são ignorados. */
public record VehicleFilter(String search, VehicleStatus status, Long typeId) {
}
