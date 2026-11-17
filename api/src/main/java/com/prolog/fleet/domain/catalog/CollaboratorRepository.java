package com.prolog.fleet.domain.catalog;

import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface CollaboratorRepository {

    Optional<Collaborator> findById(Long id);

    List<Collaborator> findAllByIds(Collection<Long> ids);

    Collaborator save(Collaborator collaborator);

    PageResult<Collaborator> search(String search, CollaboratorRole role, PageQuery page);
}
