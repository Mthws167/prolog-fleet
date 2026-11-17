package com.prolog.fleet.infrastructure.persistence.repository;

import com.prolog.fleet.infrastructure.persistence.entity.*;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface ServiceOrderJpaRepository extends JpaRepository<ServiceOrderEntity, Long>,
        JpaSpecificationExecutor<ServiceOrderEntity> {

    /** {@code SELECT ... FOR UPDATE}: serializa alterações concorrentes nos itens da mesma OS. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select o from ServiceOrderEntity o where o.id = :id")
    Optional<ServiceOrderEntity> findByIdForUpdate(@Param("id") Long id);
}
