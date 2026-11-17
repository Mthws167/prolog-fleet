package com.prolog.fleet.domain.catalog;

import java.util.Collection;
import java.util.List;

public interface ServiceTypeRepository {

    List<ServiceType> findAll();

    List<ServiceType> findAllByIds(Collection<Long> ids);
}
