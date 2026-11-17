package com.prolog.fleet.domain.tire;

import java.util.List;
import java.util.Optional;

public interface TireMountingRepository {

    List<TireMounting> findActiveByVehicle(Long vehicleId);

    Optional<TireMounting> findActiveByTire(Long tireId);

    boolean existsActiveAtPosition(Long vehicleId, Long positionId);

    List<TireMounting> findHistoryByTire(Long tireId);

    TireMounting save(TireMounting mounting);
}
