package com.prolog.fleet.domain.vehicle;

/**
 * Posição de pneu no diagrama de um tipo de veículo.
 * Código no padrão EIXO + LADO + ÍNDICE (ex.: 111 = eixo 1, esquerdo, externo; 222 = eixo 2, direito, interno).
 */
public record TirePosition(Long id, String code, int axle, AxleType axleType, VehicleSide side, int index) {
}
