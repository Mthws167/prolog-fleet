package com.prolog.fleet.application.vehicle;

import com.prolog.fleet.domain.tire.Tire;
import com.prolog.fleet.domain.vehicle.TirePosition;
import com.prolog.fleet.domain.vehicle.Vehicle;
import com.prolog.fleet.domain.vehicle.VehiclePhoto;

import java.time.Instant;
import java.util.List;

/** Veículo completo: cadastro, diagrama com pneus aplicados e fotos. */
public record VehicleDetails(Vehicle vehicle, List<PositionSlot> positions, List<VehiclePhoto> photos) {

    /** Posição do diagrama com o pneu aplicado (ou vazia: tire e mountedAt nulos). */
    public record PositionSlot(TirePosition position, Tire tire, Instant mountedAt) {
    }
}
