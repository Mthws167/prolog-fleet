package com.prolog.fleet.domain.vehicle;

import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface VehicleRepository {

    Optional<Vehicle> findById(Long id);

    List<Vehicle> findAllByIds(Collection<Long> ids);

    boolean existsByPlate(Plate plate);

    Vehicle save(Vehicle vehicle);

    PageResult<Vehicle> search(VehicleFilter filter, PageQuery page);
}
