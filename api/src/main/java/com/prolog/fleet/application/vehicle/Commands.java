package com.prolog.fleet.application.vehicle;

import com.prolog.fleet.domain.tire.TireStatus;
import com.prolog.fleet.domain.vehicle.VehicleStatus;

/** Comandos dos casos de uso de veículos. */
public final class Commands {

    private Commands() {
    }

    public record CreateVehicle(String plate, String brand, String model, Long typeId, int manufactureYear,
                                int modelYear, long odometerKm, VehicleStatus status) {
    }

    public record UpdateVehicle(String brand, String model, Long typeId, int manufactureYear, int modelYear,
                                long odometerKm, VehicleStatus status) {
    }

    public record MountTire(Long tireId, String positionCode) {
    }

    /** Troca o pneu de uma posição por outro; o atual vai para {@code destination} (padrão: disponível). */
    public record ReplaceTire(Long newTireId, TireStatus destination) {
    }
}
