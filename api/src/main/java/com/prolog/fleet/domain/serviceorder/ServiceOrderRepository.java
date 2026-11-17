package com.prolog.fleet.domain.serviceorder;

import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;

import java.util.Optional;

public interface ServiceOrderRepository {

    Optional<ServiceOrder> findById(Long id);

    ServiceOrder save(ServiceOrder serviceOrder);

    PageResult<ServiceOrder> search(ServiceOrderFilter filter, PageQuery page);
}
