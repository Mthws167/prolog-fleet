package com.prolog.fleet.domain.vehicle;

import java.util.List;
import java.util.Optional;

public interface VehiclePhotoRepository {

    VehiclePhoto save(VehiclePhoto photo);

    List<VehiclePhoto> findByVehicleId(Long vehicleId);

    Optional<VehiclePhoto> findByIdAndVehicleId(Long id, Long vehicleId);
}
