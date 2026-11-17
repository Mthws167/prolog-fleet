package com.prolog.fleet.domain.serviceorder;

import com.prolog.fleet.domain.shared.Guard;

import java.math.BigDecimal;

/** Serviço realizado ao resolver um item (troca de óleo, alinhamento...). */
public record PerformedService(Long id, Long serviceTypeId, String serviceTypeName, String description,
                               BigDecimal cost) {

    public static PerformedService of(Long serviceTypeId, String serviceTypeName, String description,
                                      BigDecimal cost) {
        return new PerformedService(null,
                Guard.requireNonNull(serviceTypeId, "Tipo de serviço"),
                serviceTypeName,
                Guard.optionalText(description, "Descrição do serviço", 255),
                Guard.requireNonNegative(cost, "Custo do serviço"));
    }
}
