package com.prolog.fleet.application.vehicle;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.shared.ConflictException;
import com.prolog.fleet.domain.tire.Tire;
import com.prolog.fleet.domain.tire.TireDimension;
import com.prolog.fleet.domain.tire.TireMounting;
import com.prolog.fleet.domain.tire.TireMountingRepository;
import com.prolog.fleet.domain.tire.TireRepository;
import com.prolog.fleet.domain.tire.TireStatus;
import com.prolog.fleet.domain.vehicle.AxleType;
import com.prolog.fleet.domain.vehicle.Plate;
import com.prolog.fleet.domain.vehicle.TirePosition;
import com.prolog.fleet.domain.vehicle.Vehicle;
import com.prolog.fleet.domain.vehicle.VehicleRepository;
import com.prolog.fleet.domain.vehicle.VehicleSide;
import com.prolog.fleet.domain.vehicle.VehicleStatus;
import com.prolog.fleet.domain.vehicle.VehicleType;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.Spy;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class TireMountingServiceTest {

    static final Instant NOW = Instant.parse("2026-11-16T12:00:00Z");
    static final TirePosition P111 = new TirePosition(7L, "111", 1, AxleType.FRONT, VehicleSide.LEFT, 1);
    static final TirePosition P121 = new TirePosition(8L, "121", 1, AxleType.FRONT, VehicleSide.RIGHT, 1);
    static final TirePosition P211 = new TirePosition(9L, "211", 2, AxleType.REAR, VehicleSide.LEFT, 1);

    @Mock VehicleRepository vehicles;
    @Mock TireRepository tires;
    @Mock TireMountingRepository mountings;
    @Mock VehicleDetailsAssembler assembler;
    @Spy Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);
    @InjectMocks TireMountingService service;

    Vehicle vehicle;
    Tire tire;

    @BeforeEach
    void setUp() {
        vehicle = Vehicle.restore(1L, new Plate("ABC1234"), "VW", "X", new VehicleType(1L, "Truck", List.of(P111, P121, P211)),
                2024, 2024, 0, VehicleStatus.ACTIVE, NOW, 0L);
        tire = Tire.restore(2L, "PN1", "Michelin", new TireDimension(295, 80, new BigDecimal("22.5")), BigDecimal.TEN,
                TireStatus.AVAILABLE, BigDecimal.TEN, null, null, NOW, 0L);
    }

    @Test
    void mountsAvailableTireOnFreePosition() {
        when(vehicles.findById(1L)).thenReturn(Optional.of(vehicle));
        when(tires.findById(2L)).thenReturn(Optional.of(tire));
        when(mountings.existsActiveAtPosition(1L, 7L)).thenReturn(false);
        when(mountings.findActiveByTire(2L)).thenReturn(Optional.empty());

        service.mount(1L, new Commands.MountTire(2L, "111"));

        ArgumentCaptor<TireMounting> captor = ArgumentCaptor.forClass(TireMounting.class);
        verify(mountings).save(captor.capture());
        assertThat(captor.getValue().getPosition().code()).isEqualTo("111");
        assertThat(captor.getValue().getMountedAt()).isEqualTo(NOW);
        assertThat(tire.getStatus()).isEqualTo(TireStatus.IN_USE);
        verify(tires).save(tire);
    }

    @Test
    void rejectsTireWithDifferentDimensionFromSameAxle() {
        Tire otherSize = Tire.restore(5L, "PN5", "Pirelli", new TireDimension(275, 80, new BigDecimal("22.5")),
                BigDecimal.TEN, TireStatus.IN_USE, BigDecimal.TEN, null, null, NOW, 0L);
        when(vehicles.findById(1L)).thenReturn(Optional.of(vehicle));
        when(tires.findById(2L)).thenReturn(Optional.of(tire));
        when(mountings.existsActiveAtPosition(1L, 8L)).thenReturn(false);
        when(mountings.findActiveByTire(2L)).thenReturn(Optional.empty());
        when(mountings.findActiveByVehicle(1L)).thenReturn(List.of(
                TireMounting.restore(1L, 1L, 5L, P111, NOW, null),
                TireMounting.restore(2L, 1L, 6L, P211, NOW, null)));
        when(tires.findAllByIds(List.of(5L))).thenReturn(List.of(otherSize));

        assertThatThrownBy(() -> service.mount(1L, new Commands.MountTire(2L, "121")))
                .isInstanceOf(BusinessRuleException.class)
                .extracting("code").isEqualTo("AXLE_DIMENSION_MISMATCH");
        verify(mountings, never()).save(any());
        verify(tires, never()).save(any());
    }

    @Test
    void otherAxlesDoNotRestrictDimension() {
        when(vehicles.findById(1L)).thenReturn(Optional.of(vehicle));
        when(tires.findById(2L)).thenReturn(Optional.of(tire));
        when(mountings.existsActiveAtPosition(1L, 8L)).thenReturn(false);
        when(mountings.findActiveByTire(2L)).thenReturn(Optional.empty());
        when(mountings.findActiveByVehicle(1L)).thenReturn(List.of(TireMounting.restore(2L, 1L, 6L, P211, NOW, null)));

        service.mount(1L, new Commands.MountTire(2L, "121"));

        verify(tires, never()).findAllByIds(any());
        assertThat(tire.getStatus()).isEqualTo(TireStatus.IN_USE);
    }

    @Test
    void rejectsOccupiedPosition() {
        when(vehicles.findById(1L)).thenReturn(Optional.of(vehicle));
        when(tires.findById(2L)).thenReturn(Optional.of(tire));
        when(mountings.existsActiveAtPosition(1L, 7L)).thenReturn(true);

        assertThatThrownBy(() -> service.mount(1L, new Commands.MountTire(2L, "111")))
                .isInstanceOf(ConflictException.class)
                .extracting("code").isEqualTo("POSITION_OCCUPIED");
        verify(mountings, never()).save(any());
        assertThat(tire.getStatus()).isEqualTo(TireStatus.AVAILABLE);
    }

    @Test
    void rejectsPositionOutsideDiagram() {
        when(vehicles.findById(1L)).thenReturn(Optional.of(vehicle));
        assertThatThrownBy(() -> service.mount(1L, new Commands.MountTire(2L, "322")))
                .isInstanceOf(BusinessRuleException.class)
                .extracting("code").isEqualTo("POSITION_NOT_IN_DIAGRAM");
    }

    @Test
    void unmountRequiresTireOnThatVehicle() {
        when(vehicles.findById(1L)).thenReturn(Optional.of(vehicle));
        when(mountings.findActiveByTire(2L)).thenReturn(Optional.of(TireMounting.restore(9L, 99L, 2L, P111, NOW, null)));

        assertThatThrownBy(() -> service.unmount(1L, 2L, null))
                .extracting("code").isEqualTo("TIRE_NOT_ON_VEHICLE");
    }

    @Test
    void unmountClosesMountingAndReturnsTireToStock() {
        tire.markMounted();
        TireMounting active = TireMounting.restore(9L, 1L, 2L, P111, NOW.minusSeconds(60), null);
        when(vehicles.findById(1L)).thenReturn(Optional.of(vehicle));
        when(mountings.findActiveByTire(2L)).thenReturn(Optional.of(active));
        when(tires.findById(2L)).thenReturn(Optional.of(tire));

        service.unmount(1L, 2L, null);

        assertThat(tire.getStatus()).isEqualTo(TireStatus.AVAILABLE);
        assertThat(active.getUnmountedAt()).isEqualTo(NOW);
        verify(mountings).save(active);
    }

    @Test
    void unmountCannotLeaveOneSideOfTheAxleWithoutTire() {
        tire.markMounted();
        TireMounting active = TireMounting.restore(9L, 1L, 2L, P111, NOW.minusSeconds(60), null);
        when(vehicles.findById(1L)).thenReturn(Optional.of(vehicle));
        when(mountings.findActiveByTire(2L)).thenReturn(Optional.of(active));
        when(mountings.findActiveByVehicle(1L)).thenReturn(List.of(active,
                TireMounting.restore(10L, 1L, 3L, P121, NOW.minusSeconds(60), null)));

        assertThatThrownBy(() -> service.unmount(1L, 2L, null))
                .isInstanceOf(BusinessRuleException.class)
                .extracting("code").isEqualTo("AXLE_UNBALANCED");
        verify(mountings, never()).save(any());
        verify(tires, never()).save(any());
        assertThat(tire.getStatus()).isEqualTo(TireStatus.IN_USE);
    }

    @Test
    void replaceSwapsTiresInTheSamePositionClosingTheOldMountingFirst() {
        tire.markMounted();
        Tire replacement = Tire.restore(3L, "PN3", "Pirelli", new TireDimension(295, 80, new BigDecimal("22.5")),
                BigDecimal.TEN, TireStatus.AVAILABLE, BigDecimal.TEN, null, null, NOW, 0L);
        Tire sameAxle = Tire.restore(4L, "PN4", "Pirelli", new TireDimension(295, 80, new BigDecimal("22.5")),
                BigDecimal.TEN, TireStatus.IN_USE, BigDecimal.TEN, null, null, NOW, 0L);
        TireMounting active = TireMounting.restore(9L, 1L, 2L, P111, NOW.minusSeconds(60), null);
        when(vehicles.findById(1L)).thenReturn(Optional.of(vehicle));
        when(mountings.findActiveByTire(2L)).thenReturn(Optional.of(active));
        when(mountings.findActiveByTire(3L)).thenReturn(Optional.empty());
        when(tires.findById(2L)).thenReturn(Optional.of(tire));
        when(tires.findById(3L)).thenReturn(Optional.of(replacement));
        when(mountings.findActiveByVehicle(1L)).thenReturn(List.of(active,
                TireMounting.restore(10L, 1L, 4L, P121, NOW.minusSeconds(60), null)));
        when(tires.findAllByIds(List.of(4L))).thenReturn(List.of(sameAxle));

        service.replace(1L, 2L, new Commands.ReplaceTire(3L, TireStatus.UNDER_ANALYSIS));

        assertThat(tire.getStatus()).isEqualTo(TireStatus.UNDER_ANALYSIS);
        assertThat(replacement.getStatus()).isEqualTo(TireStatus.IN_USE);
        ArgumentCaptor<TireMounting> captor = ArgumentCaptor.forClass(TireMounting.class);
        org.mockito.InOrder order = org.mockito.Mockito.inOrder(mountings);
        order.verify(mountings, org.mockito.Mockito.times(2)).save(captor.capture());
        assertThat(captor.getAllValues().get(0)).isSameAs(active);
        assertThat(active.getUnmountedAt()).isEqualTo(NOW);
        assertThat(captor.getAllValues().get(1).getTireId()).isEqualTo(3L);
        assertThat(captor.getAllValues().get(1).getPosition().code()).isEqualTo("111");
        assertThat(captor.getAllValues().get(1).getMountedAt()).isEqualTo(NOW);
    }

    @Test
    void replaceRejectsTireWithDifferentDimensionFromTheAxle() {
        tire.markMounted();
        Tire replacement = Tire.restore(3L, "PN3", "Pirelli", new TireDimension(275, 80, new BigDecimal("22.5")),
                BigDecimal.TEN, TireStatus.AVAILABLE, BigDecimal.TEN, null, null, NOW, 0L);
        Tire sameAxle = Tire.restore(4L, "PN4", "Pirelli", new TireDimension(295, 80, new BigDecimal("22.5")),
                BigDecimal.TEN, TireStatus.IN_USE, BigDecimal.TEN, null, null, NOW, 0L);
        TireMounting active = TireMounting.restore(9L, 1L, 2L, P111, NOW.minusSeconds(60), null);
        when(vehicles.findById(1L)).thenReturn(Optional.of(vehicle));
        when(mountings.findActiveByTire(2L)).thenReturn(Optional.of(active));
        when(mountings.findActiveByTire(3L)).thenReturn(Optional.empty());
        when(tires.findById(2L)).thenReturn(Optional.of(tire));
        when(tires.findById(3L)).thenReturn(Optional.of(replacement));
        when(mountings.findActiveByVehicle(1L)).thenReturn(List.of(active,
                TireMounting.restore(10L, 1L, 4L, P121, NOW.minusSeconds(60), null)));
        when(tires.findAllByIds(List.of(4L))).thenReturn(List.of(sameAxle));

        assertThatThrownBy(() -> service.replace(1L, 2L, new Commands.ReplaceTire(3L, null)))
                .extracting("code").isEqualTo("AXLE_DIMENSION_MISMATCH");
        verify(mountings, never()).save(any());
        verify(tires, never()).save(any());
    }

    @Test
    void replaceRejectsSameTireAndTireMountedElsewhere() {
        when(vehicles.findById(1L)).thenReturn(Optional.of(vehicle));
        assertThatThrownBy(() -> service.replace(1L, 2L, new Commands.ReplaceTire(2L, null)))
                .extracting("code").isEqualTo("SAME_TIRE");

        TireMounting active = TireMounting.restore(9L, 1L, 2L, P111, NOW.minusSeconds(60), null);
        Tire elsewhere = Tire.restore(3L, "PN3", "Pirelli", new TireDimension(295, 80, new BigDecimal("22.5")),
                BigDecimal.TEN, TireStatus.IN_USE, BigDecimal.TEN, null, null, NOW, 0L);
        when(mountings.findActiveByTire(2L)).thenReturn(Optional.of(active));
        when(mountings.findActiveByTire(3L)).thenReturn(Optional.of(TireMounting.restore(11L, 77L, 3L, P111, NOW, null)));
        when(tires.findById(2L)).thenReturn(Optional.of(tire));
        when(tires.findById(3L)).thenReturn(Optional.of(elsewhere));

        assertThatThrownBy(() -> service.replace(1L, 2L, new Commands.ReplaceTire(3L, null)))
                .isInstanceOf(ConflictException.class)
                .extracting("code").isEqualTo("TIRE_ALREADY_MOUNTED");
        verify(mountings, never()).save(any());
    }
}
