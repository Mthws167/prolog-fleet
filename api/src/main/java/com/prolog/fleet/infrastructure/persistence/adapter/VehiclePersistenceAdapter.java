package com.prolog.fleet.infrastructure.persistence.adapter;

import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;
import com.prolog.fleet.domain.vehicle.Plate;
import com.prolog.fleet.domain.vehicle.Vehicle;
import com.prolog.fleet.domain.vehicle.VehicleFilter;
import com.prolog.fleet.domain.vehicle.VehicleRepository;
import com.prolog.fleet.domain.vehicle.VehicleStatus;
import com.prolog.fleet.infrastructure.persistence.entity.VehicleEntity;
import com.prolog.fleet.infrastructure.persistence.repository.VehicleJpaRepository;
import com.prolog.fleet.infrastructure.persistence.repository.VehicleTypeJpaRepository;
import jakarta.persistence.criteria.Predicate;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Optional;

/** Implementa a porta de veículos sobre JPA. */
@Component
class VehiclePersistenceAdapter implements VehicleRepository {

    private static final Map<String, String> SORTS = Map.of(
            "plate", "plate",
            "brand", "brand",
            "model", "model",
            "odometerKm", "odometerKm",
            "createdAt", "createdAt",
            "status", "status");

    private final VehicleJpaRepository vehicles;
    private final VehicleTypeJpaRepository types;

    VehiclePersistenceAdapter(VehicleJpaRepository vehicles, VehicleTypeJpaRepository types) {
        this.vehicles = vehicles;
        this.types = types;
    }

    @Override
    public Optional<Vehicle> findById(Long id) {
        return vehicles.findById(id).map(VehiclePersistenceAdapter::toDomain);
    }

    @Override
    public List<Vehicle> findAllByIds(Collection<Long> ids) {
        if (ids.isEmpty()) {
            return List.of();
        }
        return vehicles.findAllById(ids).stream().map(VehiclePersistenceAdapter::toDomain).toList();
    }

    @Override
    public boolean existsByPlate(Plate plate) {
        return vehicles.existsByPlate(plate.value());
    }

    @Override
    public Vehicle save(Vehicle vehicle) {
        VehicleEntity entity = vehicle.getId() == null
                ? new VehicleEntity()
                : vehicles.findById(vehicle.getId()).orElseThrow();
        entity.setPlate(vehicle.getPlate().value());
        entity.setBrand(vehicle.getBrand());
        entity.setModel(vehicle.getModel());
        entity.setVehicleType(types.getReferenceById(vehicle.getType().id()));
        entity.setManufactureYear(vehicle.getManufactureYear());
        entity.setModelYear(vehicle.getModelYear());
        entity.setOdometerKm(vehicle.getOdometerKm());
        entity.setStatus(vehicle.getStatus().name());
        if (entity.getCreatedAt() == null) {
            entity.setCreatedAt(vehicle.getCreatedAt());
        }
        VehicleEntity saved = vehicles.saveAndFlush(entity);
        return Vehicle.restore(saved.getId(), vehicle.getPlate(), saved.getBrand(), saved.getModel(),
                vehicle.getType(), saved.getManufactureYear(), saved.getModelYear(), saved.getOdometerKm(),
                vehicle.getStatus(), saved.getCreatedAt(), saved.getVersion());
    }

    @Override
    public PageResult<Vehicle> search(VehicleFilter filter, PageQuery page) {
        Specification<VehicleEntity> spec = (root, query, cb) -> {
            List<Predicate> predicates = new ArrayList<>();
            if (filter.search() != null && !filter.search().isBlank()) {
                String pattern = Paging.likePattern(filter.search());
                predicates.add(cb.or(
                        cb.like(cb.lower(root.get("plate")), pattern, Paging.ESCAPE),
                        cb.like(cb.lower(root.get("brand")), pattern, Paging.ESCAPE),
                        cb.like(cb.lower(root.get("model")), pattern, Paging.ESCAPE)));
            }
            if (filter.status() != null) {
                predicates.add(cb.equal(root.get("status"), filter.status().name()));
            }
            if (filter.typeId() != null) {
                predicates.add(cb.equal(root.get("vehicleType").get("id"), filter.typeId()));
            }
            return cb.and(predicates.toArray(Predicate[]::new));
        };
        return Paging.toResult(vehicles.findAll(spec, Paging.toPageable(page, SORTS, "plate")),
                VehiclePersistenceAdapter::toDomain);
    }

    static Vehicle toDomain(VehicleEntity e) {
        return Vehicle.restore(e.getId(), new Plate(e.getPlate()), e.getBrand(), e.getModel(),
                VehicleTypeMapper.toDomain(e.getVehicleType()), e.getManufactureYear(), e.getModelYear(),
                e.getOdometerKm(), VehicleStatus.valueOf(e.getStatus()), e.getCreatedAt(), e.getVersion());
    }
}
