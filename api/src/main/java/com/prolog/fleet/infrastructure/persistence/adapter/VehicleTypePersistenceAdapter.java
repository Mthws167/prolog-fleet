package com.prolog.fleet.infrastructure.persistence.adapter;

import com.prolog.fleet.domain.vehicle.VehicleType;
import com.prolog.fleet.domain.vehicle.VehicleTypeRepository;
import com.prolog.fleet.infrastructure.persistence.repository.VehicleTypeJpaRepository;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Optional;

@Component
class VehicleTypePersistenceAdapter implements VehicleTypeRepository {

    private final VehicleTypeJpaRepository types;

    VehicleTypePersistenceAdapter(VehicleTypeJpaRepository types) {
        this.types = types;
    }

    @Override
    public List<VehicleType> findAll() {
        return types.findAllWithPositions().stream().map(VehicleTypeMapper::toDomain).toList();
    }

    @Override
    public Optional<VehicleType> findById(Long id) {
        return types.findById(id).map(VehicleTypeMapper::toDomain);
    }
}
