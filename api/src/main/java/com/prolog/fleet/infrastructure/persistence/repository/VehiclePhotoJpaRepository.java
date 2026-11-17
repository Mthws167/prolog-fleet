package com.prolog.fleet.infrastructure.persistence.repository;

import com.prolog.fleet.infrastructure.persistence.entity.*;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Query;

import java.util.List;
import java.util.Optional;

public interface VehiclePhotoJpaRepository extends JpaRepository<VehiclePhotoEntity, Long> {

    List<VehiclePhotoEntity> findByVehicleIdOrderByUploadedAtDesc(Long vehicleId);

    Optional<VehiclePhotoEntity> findByIdAndVehicleId(Long id, Long vehicleId);
}
