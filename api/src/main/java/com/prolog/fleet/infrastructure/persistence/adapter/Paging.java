package com.prolog.fleet.infrastructure.persistence.adapter;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;

import java.util.Map;
import java.util.function.Function;

/** Converte paginação de domínio para Spring Data, aceitando apenas campos de ordenação permitidos. */
final class Paging {

    /** Caractere de escape usado nos padrões LIKE. */
    static final char ESCAPE = '\\';

    private Paging() {
    }

    static Pageable toPageable(PageQuery query, Map<String, String> allowedSorts, String defaultSort) {
        String sortKey = query.sort() == null || query.sort().isBlank() ? defaultSort : query.sort();
        String property = allowedSorts.get(sortKey);
        if (property == null) {
            throw new BusinessRuleException("INVALID_SORT",
                    "Ordenação inválida. Use um de: " + String.join(", ", allowedSorts.keySet()));
        }
        Sort sort = Sort.by(query.ascending() ? Sort.Direction.ASC : Sort.Direction.DESC, property)
                .and(Sort.by(Sort.Direction.ASC, "id"));
        return PageRequest.of(query.page(), query.size(), sort);
    }

    static <E, D> PageResult<D> toResult(Page<E> page, Function<E, D> mapper) {
        return new PageResult<>(page.getContent().stream().map(mapper).toList(), page.getNumber(), page.getSize(),
                page.getTotalElements());
    }

    /** Padrão LIKE em minúsculas com curingas escapados (busca "contém"). */
    static String likePattern(String search) {
        String escaped = search.trim().toLowerCase()
                .replace("\\", "\\\\")
                .replace("%", "\\%")
                .replace("_", "\\_");
        return "%" + escaped + "%";
    }
}
