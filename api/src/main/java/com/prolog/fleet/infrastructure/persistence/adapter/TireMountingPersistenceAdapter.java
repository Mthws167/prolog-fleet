package com.prolog.fleet.infrastructure.persistence.adapter;

import com.prolog.fleet.domain.tire.TireMounting;
import com.prolog.fleet.domain.tire.TireMountingRepository;
import com.prolog.fleet.infrastructure.persistence.entity.TireMountingEntity;
import com.prolog.fleet.infrastructure.persistence.entity.TirePositionEntity;
import com.prolog.fleet.infrastructure.persistence.repository.TireMountingJpaRepository;
import jakarta.persistence.EntityManager;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Optional;

@Component
class TireMountingPersistenceAdapter implements TireMountingRepository {

    private final TireMountingJpaRepository mountings;
    private final EntityManager entityManager;

    TireMountingPersistenceAdapter(TireMountingJpaRepository mountings, EntityManager entityManager) {
        this.mountings = mountings;
        this.entityManager = entityManager;
    }

    @Override
    public List<TireMounting> findActiveByVehicle(Long vehicleId) {
        return mountings.findByVehicleIdAndRemovedAtIsNull(vehicleId).stream()
                .map(TireMountingPersistenceAdapter::toDomain).toList();
    }

    @Override
    public Optional<TireMounting> findActiveByTire(Long tireId) {
        return mountings.findByTireIdAndRemovedAtIsNull(tireId).map(TireMountingPersistenceAdapter::toDomain);
    }

    @Override
    public boolean existsActiveAtPosition(Long vehicleId, Long positionId) {
        return mountings.existsByVehicleIdAndPositionIdAndRemovedAtIsNull(vehicleId, positionId);
    }

    @Override
    public List<TireMounting> findHistoryByTire(Long tireId) {
        return mountings.findByTireIdOrderByMountedAtDesc(tireId).stream()
                .map(TireMountingPersistenceAdapter::toDomain).toList();
    }

    @Override
    public TireMounting save(TireMounting mounting) {
        TireMountingEntity entity = mounting.getId() == null
                ? new TireMountingEntity()
                : mountings.findById(mounting.getId()).orElseThrow();
        entity.setVehicleId(mounting.getVehicleId());
        entity.setTireId(mounting.getTireId());
        entity.setPosition(entityManager.getReference(TirePositionEntity.class, mounting.getPosition().id()));
        entity.setMountedAt(mounting.getMountedAt());
        entity.setRemovedAt(mounting.getUnmountedAt());
        TireMountingEntity saved = mountings.saveAndFlush(entity);
        return TireMounting.restore(saved.getId(), saved.getVehicleId(), saved.getTireId(), mounting.getPosition(),
                saved.getMountedAt(), saved.getRemovedAt());
    }

    private static TireMounting toDomain(TireMountingEntity e) {
        return TireMounting.restore(e.getId(), e.getVehicleId(), e.getTireId(),
                VehicleTypeMapper.toDomain(e.getPosition()), e.getMountedAt(), e.getRemovedAt());
    }
}
