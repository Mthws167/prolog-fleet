package com.prolog.fleet.domain.vehicle;

import java.util.List;
import java.util.Optional;

public interface VehicleTypeRepository {

    List<VehicleType> findAll();

    Optional<VehicleType> findById(Long id);
}
