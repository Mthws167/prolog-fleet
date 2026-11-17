package com.prolog.fleet.domain.tire;

import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface TireRepository {

    Optional<Tire> findById(Long id);

    List<Tire> findAllByIds(Collection<Long> ids);

    boolean existsByFireNumber(String fireNumber);

    Tire save(Tire tire);

    PageResult<Tire> search(TireFilter filter, PageQuery page);
}
