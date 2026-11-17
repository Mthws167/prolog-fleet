package com.prolog.fleet.domain.catalog;

import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;

import java.util.Collection;
import java.util.List;

public interface ProductRepository {

    List<Product> findAllByIds(Collection<Long> ids);

    boolean existsByName(String name);

    Product save(Product product);

    PageResult<Product> search(String search, PageQuery page);
}
