package com.prolog.fleet.domain.vehicle;

import com.prolog.fleet.domain.shared.BusinessRuleException;

import java.util.Comparator;
import java.util.List;
import java.util.Optional;

/** Tipo de veículo (Truck, Carreta, Van...) com seu diagrama de posições de pneus. */
public record VehicleType(Long id, String name, List<TirePosition> positions) {

    public VehicleType {
        positions = positions == null ? List.of() : positions.stream()
                .sorted(Comparator.comparingInt(TirePosition::axle)
                        .thenComparing(TirePosition::side)
                        .thenComparingInt(TirePosition::index))
                .toList();
    }

    public Optional<TirePosition> findPosition(String code) {
        return positions.stream().filter(p -> p.code().equals(code)).findFirst();
    }

    public TirePosition requirePosition(String code) {
        return findPosition(code).orElseThrow(() -> new BusinessRuleException(
                "POSITION_NOT_IN_DIAGRAM",
                "A posição " + code + " não existe no diagrama do tipo " + name));
    }
}
