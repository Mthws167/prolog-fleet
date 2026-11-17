package com.prolog.fleet.infrastructure.persistence.adapter;

import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;
import com.prolog.fleet.domain.tire.Tire;
import com.prolog.fleet.domain.tire.TireDimension;
import com.prolog.fleet.domain.tire.TireFilter;
import com.prolog.fleet.domain.tire.TireRepository;
import com.prolog.fleet.domain.tire.TireStatus;
import com.prolog.fleet.infrastructure.persistence.entity.TireEntity;
import com.prolog.fleet.infrastructure.persistence.repository.TireJpaRepository;
import jakarta.persistence.criteria.Predicate;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Optional;

@Component
class TirePersistenceAdapter implements TireRepository {

    private static final Map<String, String> SORTS = Map.of(
            "fireNumber", "fireNumber",
            "brand", "brand",
            "status", "status",
            "acquisitionCost", "acquisitionCost",
            "createdAt", "createdAt");

    private final TireJpaRepository tires;

    TirePersistenceAdapter(TireJpaRepository tires) {
        this.tires = tires;
    }

    @Override
    public Optional<Tire> findById(Long id) {
        return tires.findById(id).map(TirePersistenceAdapter::toDomain);
    }

    @Override
    public List<Tire> findAllByIds(Collection<Long> ids) {
        if (ids.isEmpty()) {
            return List.of();
        }
        return tires.findAllById(ids).stream().map(TirePersistenceAdapter::toDomain).toList();
    }

    @Override
    public boolean existsByFireNumber(String fireNumber) {
        return tires.existsByFireNumber(fireNumber);
    }

    @Override
    public Tire save(Tire tire) {
        TireEntity entity = tire.getId() == null ? new TireEntity() : tires.findById(tire.getId()).orElseThrow();
        entity.setFireNumber(tire.getFireNumber());
        entity.setBrand(tire.getBrand());
        entity.setWidthMm(tire.getDimension().width());
        entity.setAspectRatio(tire.getDimension().aspectRatio());
        entity.setRimInches(tire.getDimension().rim());
        entity.setAcquisitionCost(tire.getAcquisitionCost());
        entity.setStatus(tire.getStatus().name());
        entity.setRecommendedPressurePsi(tire.getRecommendedPressurePsi());
        entity.setCurrentPressurePsi(tire.getCurrentPressurePsi());
        entity.setPressureMeasuredAt(tire.getPressureMeasuredAt());
        if (entity.getCreatedAt() == null) {
            entity.setCreatedAt(tire.getCreatedAt());
        }
        return toDomain(tires.saveAndFlush(entity));
    }

    @Override
    public PageResult<Tire> search(TireFilter filter, PageQuery page) {
        Specification<TireEntity> spec = (root, query, cb) -> {
            List<Predicate> predicates = new ArrayList<>();
            if (filter.search() != null && !filter.search().isBlank()) {
                String pattern = Paging.likePattern(filter.search());
                predicates.add(cb.or(
                        cb.like(cb.lower(root.get("fireNumber")), pattern, Paging.ESCAPE),
                        cb.like(cb.lower(root.get("brand")), pattern, Paging.ESCAPE)));
            }
            if (filter.status() != null) {
                predicates.add(cb.equal(root.get("status"), filter.status().name()));
            }
            if (filter.width() != null) {
                predicates.add(cb.equal(root.get("widthMm"), filter.width()));
            }
            if (filter.aspectRatio() != null) {
                predicates.add(cb.equal(root.get("aspectRatio"), filter.aspectRatio()));
            }
            if (filter.rim() != null) {
                predicates.add(cb.equal(root.get("rimInches"), filter.rim()));
            }
            return cb.and(predicates.toArray(Predicate[]::new));
        };
        return Paging.toResult(tires.findAll(spec, Paging.toPageable(page, SORTS, "fireNumber")),
                TirePersistenceAdapter::toDomain);
    }

    static Tire toDomain(TireEntity e) {
        return Tire.restore(e.getId(), e.getFireNumber(), e.getBrand(),
                new TireDimension(e.getWidthMm(), e.getAspectRatio(), e.getRimInches()), e.getAcquisitionCost(),
                TireStatus.valueOf(e.getStatus()), e.getRecommendedPressurePsi(), e.getCurrentPressurePsi(),
                e.getPressureMeasuredAt(), e.getCreatedAt(), e.getVersion());
    }
}
