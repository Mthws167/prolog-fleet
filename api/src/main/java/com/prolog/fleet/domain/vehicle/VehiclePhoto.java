package com.prolog.fleet.domain.vehicle;

import java.time.Instant;

/** Foto de registro do veículo (metadados; o binário fica no armazenamento de arquivos). */
public record VehiclePhoto(Long id, Long vehicleId, String fileName, String contentType, long sizeBytes,
                           String storageKey, Instant uploadedAt) {
}
