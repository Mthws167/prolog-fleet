package com.prolog.fleet.domain.vehicle;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import java.time.Instant;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class VehicleTest {

    static final Instant NOW = Instant.parse("2026-11-16T12:00:00Z");
    static final VehicleType TRUCK = new VehicleType(1L, "Truck", List.of(
            new TirePosition(1L, "111", 1, AxleType.FRONT, VehicleSide.LEFT, 1),
            new TirePosition(2L, "121", 1, AxleType.FRONT, VehicleSide.RIGHT, 1)));
    static final VehicleType VAN = new VehicleType(2L, "Van", List.of());

    static Vehicle truck(long km) {
        return Vehicle.create(new Plate("abc-1d23"), "Volkswagen", "VW 24.280", TRUCK, 2024, 2025, km,
                VehicleStatus.ACTIVE, NOW);
    }

    @Test
    void normalizesPlateAndKeepsData() {
        Vehicle vehicle = truck(1000);
        assertThat(vehicle.getPlate().value()).isEqualTo("ABC1D23");
        assertThat(vehicle.getOdometerKm()).isEqualTo(1000);
        assertThat(vehicle.getStatus()).isEqualTo(VehicleStatus.ACTIVE);
    }

    @ParameterizedTest
    @ValueSource(strings = {"AB1234", "ABCD123", "1234567", "ABC12D3", ""})
    void rejectsInvalidPlates(String plate) {
        assertThatThrownBy(() -> new Plate(plate)).isInstanceOf(BusinessRuleException.class);
    }

    @Test
    void acceptsOldAndMercosulPlates() {
        assertThat(new Plate("ABC1234").value()).isEqualTo("ABC1234");
        assertThat(new Plate("abc1d23").value()).isEqualTo("ABC1D23");
    }

    @Test
    void modelYearMustBeManufactureYearOrNext() {
        assertThatThrownBy(() -> Vehicle.create(new Plate("ABC1234"), "VW", "X", TRUCK, 2020, 2022, 0,
                VehicleStatus.ACTIVE, NOW))
                .isInstanceOf(BusinessRuleException.class)
                .hasMessageContaining("Ano modelo");
        assertThatThrownBy(() -> Vehicle.create(new Plate("ABC1234"), "VW", "X", TRUCK, 2020, 2019, 0,
                VehicleStatus.ACTIVE, NOW))
                .isInstanceOf(BusinessRuleException.class);
    }

    @Test
    void manufactureYearCannotBeInTheFuture() {
        assertThatThrownBy(() -> Vehicle.create(new Plate("ABC1234"), "VW", "X", TRUCK, 2027, 2027, 0,
                VehicleStatus.ACTIVE, NOW))
                .isInstanceOf(BusinessRuleException.class)
                .hasMessageContaining("Ano de fabricação");
    }

    @Test
    void odometerNeverDecreases() {
        Vehicle vehicle = truck(5000);
        vehicle.registerOdometer(5000);
        vehicle.registerOdometer(6000);
        assertThat(vehicle.getOdometerKm()).isEqualTo(6000);
        assertThatThrownBy(() -> vehicle.registerOdometer(5999))
                .isInstanceOf(BusinessRuleException.class)
                .extracting("code").isEqualTo("ODOMETER_DECREASE");
    }

    @Test
    void negativeOdometerIsRejected() {
        assertThatThrownBy(() -> truck(-1)).isInstanceOf(BusinessRuleException.class);
    }

    @Test
    void typeCannotChangeWithMountedTires() {
        Vehicle vehicle = Vehicle.restore(10L, new Plate("ABC1234"), "VW", "X", TRUCK, 2024, 2024, 100,
                VehicleStatus.ACTIVE, NOW, 0L);
        assertThatThrownBy(() -> vehicle.update("VW", "X", VAN, 2024, 2024, 100, VehicleStatus.ACTIVE, true, NOW))
                .isInstanceOf(BusinessRuleException.class)
                .extracting("code").isEqualTo("TYPE_CHANGE_WITH_TIRES");

        vehicle.update("VW", "X", VAN, 2024, 2024, 100, VehicleStatus.INACTIVE, false, NOW);
        assertThat(vehicle.getType()).isEqualTo(VAN);
        assertThat(vehicle.getStatus()).isEqualTo(VehicleStatus.INACTIVE);
    }

    @Test
    void positionMustExistInDiagram() {
        Vehicle vehicle = truck(0);
        assertThat(vehicle.requirePosition("121").id()).isEqualTo(2L);
        assertThatThrownBy(() -> vehicle.requirePosition("211"))
                .isInstanceOf(BusinessRuleException.class)
                .extracting("code").isEqualTo("POSITION_NOT_IN_DIAGRAM");
    }

    @Test
    void diagramPositionsAreSortedByAxleSideAndIndex() {
        VehicleType type = new VehicleType(3L, "Toco", List.of(
                new TirePosition(3L, "212", 2, AxleType.REAR, VehicleSide.LEFT, 2),
                new TirePosition(1L, "121", 1, AxleType.FRONT, VehicleSide.RIGHT, 1),
                new TirePosition(2L, "111", 1, AxleType.FRONT, VehicleSide.LEFT, 1)));
        assertThat(type.positions()).extracting(TirePosition::code).containsExactly("111", "121", "212");
    }
}
