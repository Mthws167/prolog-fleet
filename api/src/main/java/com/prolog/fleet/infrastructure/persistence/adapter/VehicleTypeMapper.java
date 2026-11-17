package com.prolog.fleet.infrastructure.persistence.adapter;

import com.prolog.fleet.domain.vehicle.AxleType;
import com.prolog.fleet.domain.vehicle.TirePosition;
import com.prolog.fleet.domain.vehicle.VehicleSide;
import com.prolog.fleet.domain.vehicle.VehicleType;
import com.prolog.fleet.infrastructure.persistence.entity.TirePositionEntity;
import com.prolog.fleet.infrastructure.persistence.entity.VehicleTypeEntity;

final class VehicleTypeMapper {

    private VehicleTypeMapper() {
    }

    static VehicleType toDomain(VehicleTypeEntity entity) {
        return new VehicleType(entity.getId(), entity.getName(),
                entity.getPositions().stream().map(VehicleTypeMapper::toDomain).toList());
    }

    static TirePosition toDomain(TirePositionEntity entity) {
        return new TirePosition(entity.getId(), entity.getCode(), entity.getAxle(),
                AxleType.valueOf(entity.getAxleType()), VehicleSide.valueOf(entity.getSide()), entity.getSideIndex());
    }
}
