package com.prolog.fleet.infrastructure.persistence.repository;

import com.prolog.fleet.infrastructure.persistence.entity.*;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Query;

import java.util.List;
import java.util.Optional;

public interface VehicleTypeJpaRepository extends JpaRepository<VehicleTypeEntity, Long> {

    @Query("select distinct t from VehicleTypeEntity t left join fetch t.positions order by t.name")
    List<VehicleTypeEntity> findAllWithPositions();
}
