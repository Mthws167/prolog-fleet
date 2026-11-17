package com.prolog.fleet.domain.catalog;

import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface SupplierRepository {

    Optional<Supplier> findById(Long id);

    List<Supplier> findAllByIds(Collection<Long> ids);

    boolean existsByCnpj(Cnpj cnpj);

    Supplier save(Supplier supplier);

    PageResult<Supplier> search(String search, PageQuery page);
}
