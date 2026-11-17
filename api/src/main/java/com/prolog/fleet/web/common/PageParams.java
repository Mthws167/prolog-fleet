package com.prolog.fleet.web.common;

import com.prolog.fleet.domain.shared.PageQuery;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Pattern;

/** Parâmetros de paginação/ordenação recebidos na query string. */
public record PageParams(
        @Schema(description = "Página (base 0)", defaultValue = "0")
        @Min(value = 0, message = "page deve ser maior ou igual a 0") Integer page,
        @Schema(description = "Itens por página (1 a 100)", defaultValue = "20")
        @Min(value = 1, message = "size deve ser no mínimo 1") @Max(value = 100, message = "size deve ser no máximo 100") Integer size,
        @Schema(description = "Campo de ordenação")
        @Pattern(regexp = "^[a-zA-Z]{1,30}$", message = "sort inválido") String sort,
        @Schema(description = "Direção: asc ou desc", defaultValue = "asc")
        @Pattern(regexp = "^(asc|desc)$", message = "direction deve ser asc ou desc") String direction) {

    public PageQuery toQuery() {
        return new PageQuery(page == null ? 0 : page, size == null ? 20 : size, sort,
                direction == null || "asc".equals(direction));
    }
}
