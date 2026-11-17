package com.prolog.fleet.domain.shared;

import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

class NotFoundExceptionTest {

    @Test
    void codesAreStableAsciiIdentifiers() {
        for (NotFoundException.Resource resource : NotFoundException.Resource.values()) {
            assertThat(new NotFoundException(resource, 1).getCode()).matches("[A-Z_]+_NOT_FOUND");
        }
    }

    @Test
    void messageUsesTheResourceGender() {
        NotFoundException vehicle = new NotFoundException(NotFoundException.Resource.VEHICLE, 42);
        assertThat(vehicle.getCode()).isEqualTo("VEHICLE_NOT_FOUND");
        assertThat(vehicle.getMessage()).isEqualTo("Veículo 42 não encontrado");

        NotFoundException order = new NotFoundException(NotFoundException.Resource.SERVICE_ORDER, 7);
        assertThat(order.getCode()).isEqualTo("SERVICE_ORDER_NOT_FOUND");
        assertThat(order.getMessage()).isEqualTo("Ordem de serviço 7 não encontrada");
    }
}
