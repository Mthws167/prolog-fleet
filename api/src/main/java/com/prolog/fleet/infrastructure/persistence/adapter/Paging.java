package com.prolog.fleet.infrastructure.persistence.adapter;

import com.prolog.fleet.domain.shared.InvalidQueryException;
import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;
import jakarta.persistence.criteria.CriteriaBuilder;
import jakarta.persistence.criteria.Expression;
import jakarta.persistence.criteria.Predicate;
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
            throw new InvalidQueryException("INVALID_SORT",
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

    /**
     * Busca "contém" sem diferenciar maiúsculas nem acentos ("onibus" encontra "Ônibus"). Usa a extensão
     * {@code unaccent} do PostgreSQL nos dois lados da comparação (migration V3).
     */
    static Predicate containsIgnoringAccents(CriteriaBuilder cb, Expression<String> field, String search) {
        Expression<String> value = cb.function("unaccent", String.class, cb.lower(field));
        Expression<String> pattern = cb.function("unaccent", String.class, cb.literal(likePattern(search)));
        return cb.like(value, pattern, ESCAPE);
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
