package com.prolog.fleet.domain.tire;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.EnumSource;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class TireTest {

    static final Instant NOW = Instant.parse("2026-11-16T12:00:00Z");

    static Tire newTire() {
        return Tire.register("pn-0100", "Michelin", new TireDimension(295, 80, new BigDecimal("22.5")),
                new BigDecimal("2890.00"), new BigDecimal("110"), null, NOW);
    }

    @Test
    void newTireStartsAvailableWithNormalizedFireNumber() {
        Tire tire = newTire();
        assertThat(tire.getStatus()).isEqualTo(TireStatus.AVAILABLE);
        assertThat(tire.getFireNumber()).isEqualTo("PN-0100");
        assertThat(tire.getDimension().format()).isEqualTo("295/80 R22.5");
        assertThat(tire.getCurrentPressurePsi()).isNull();
    }

    @Test
    void fireNumberAcceptsOnlyLettersDigitsAndHyphen() {
        assertThatThrownBy(() -> Tire.normalizeFireNumber("PN 01"))
                .isInstanceOf(BusinessRuleException.class)
                .extracting("code").isEqualTo("INVALID_FIRE_NUMBER");
    }

    @Test
    void onlyAvailableTireCanBeMounted() {
        Tire tire = newTire();
        tire.markMounted();
        assertThat(tire.getStatus()).isEqualTo(TireStatus.IN_USE);
        assertThatThrownBy(tire::markMounted)
                .isInstanceOf(BusinessRuleException.class)
                .extracting("code").isEqualTo("TIRE_NOT_AVAILABLE");
    }

    @Test
    void unmountMovesToChosenDestination() {
        Tire tire = newTire();
        tire.markMounted();
        tire.markUnmounted(TireStatus.UNDER_ANALYSIS);
        assertThat(tire.getStatus()).isEqualTo(TireStatus.UNDER_ANALYSIS);
    }

    @Test
    void unmountRejectsInUseDestinationAndTireNotInUse() {
        Tire tire = newTire();
        assertThatThrownBy(() -> tire.markUnmounted(TireStatus.AVAILABLE))
                .extracting("code").isEqualTo("TIRE_NOT_IN_USE");
        tire.markMounted();
        assertThatThrownBy(() -> tire.markUnmounted(TireStatus.IN_USE))
                .extracting("code").isEqualTo("INVALID_DESTINATION");
    }

    @Test
    void manualStatusChangeCannotTouchInUse() {
        Tire tire = newTire();
        assertThatThrownBy(() -> tire.changeStatus(TireStatus.IN_USE))
                .extracting("code").isEqualTo("STATUS_REQUIRES_MOUNTING");
        tire.markMounted();
        assertThatThrownBy(() -> tire.changeStatus(TireStatus.AVAILABLE))
                .extracting("code").isEqualTo("STATUS_REQUIRES_MOUNTING");
    }

    @Test
    void discardedIsFinal() {
        Tire tire = newTire();
        tire.changeStatus(TireStatus.DISCARDED);
        assertThatThrownBy(() -> tire.changeStatus(TireStatus.AVAILABLE)).extracting("code").isEqualTo("TIRE_DISCARDED");
        assertThatThrownBy(() -> tire.registerPressure(BigDecimal.TEN, NOW)).extracting("code").isEqualTo("TIRE_DISCARDED");
        assertThatThrownBy(tire::markMounted).extracting("code").isEqualTo("TIRE_NOT_AVAILABLE");
    }

    @Test
    void sameStatusIsRejected() {
        Tire tire = newTire();
        assertThatThrownBy(() -> tire.changeStatus(TireStatus.AVAILABLE)).extracting("code").isEqualTo("STATUS_UNCHANGED");
    }

    @Test
    void pressureMustBeWithinRangeAndRecordsMeasurementTime() {
        Tire tire = newTire();
        tire.registerPressure(new BigDecimal("105.5"), NOW);
        assertThat(tire.getCurrentPressurePsi()).isEqualByComparingTo("105.5");
        assertThat(tire.getPressureMeasuredAt()).isEqualTo(NOW);
        assertThatThrownBy(() -> tire.registerPressure(new BigDecimal("201"), NOW)).isInstanceOf(BusinessRuleException.class);
        assertThatThrownBy(() -> tire.registerPressure(new BigDecimal("-1"), NOW)).isInstanceOf(BusinessRuleException.class);
    }

    @ParameterizedTest
    @EnumSource(value = TireStatus.class, names = {"AVAILABLE", "UNDER_ANALYSIS"})
    void registrationCanBeUpdatedWhileNotDiscarded(TireStatus status) {
        Tire tire = Tire.restore(1L, "PN1", "Pirelli", new TireDimension(295, 80, new BigDecimal("22.5")),
                BigDecimal.TEN, status, BigDecimal.TEN, null, null, NOW, 0L);
        tire.updateRegistration("Goodyear", new TireDimension(275, 80, new BigDecimal("22.5")), BigDecimal.ONE,
                new BigDecimal("115"));
        assertThat(tire.getBrand()).isEqualTo("Goodyear");
        assertThat(tire.getDimension().width()).isEqualTo(275);
    }

    @Test
    void dimensionOfTireInUseCannotChange() {
        Tire tire = Tire.restore(1L, "PN1", "Pirelli", new TireDimension(295, 80, new BigDecimal("22.5")),
                BigDecimal.TEN, TireStatus.IN_USE, BigDecimal.TEN, null, null, NOW, 0L);
        assertThatThrownBy(() -> tire.updateRegistration("Pirelli", new TireDimension(275, 80, new BigDecimal("22.5")),
                BigDecimal.TEN, BigDecimal.TEN))
                .isInstanceOf(BusinessRuleException.class)
                .extracting("code").isEqualTo("TIRE_DIMENSION_LOCKED");

        tire.updateRegistration("Goodyear", new TireDimension(295, 80, new BigDecimal("22.50")), BigDecimal.TEN,
                BigDecimal.TEN);
        assertThat(tire.getBrand()).isEqualTo("Goodyear");
    }

    @Test
    void tiresOnSameAxleMustShareDimension() {
        Tire tire = newTire();
        Tire same = Tire.restore(2L, "PN2", "Pirelli", new TireDimension(295, 80, new BigDecimal("22.50")),
                BigDecimal.TEN, TireStatus.IN_USE, BigDecimal.TEN, null, null, NOW, 0L);
        Tire other = Tire.restore(3L, "PN3", "Pirelli", new TireDimension(275, 80, new BigDecimal("22.5")),
                BigDecimal.TEN, TireStatus.IN_USE, BigDecimal.TEN, null, null, NOW, 0L);

        tire.requireSameDimensionOnAxle(2, List.of());
        tire.requireSameDimensionOnAxle(2, List.of(same));
        assertThatThrownBy(() -> tire.requireSameDimensionOnAxle(2, List.of(same, other)))
                .isInstanceOf(BusinessRuleException.class)
                .hasMessageContaining("eixo 2")
                .hasMessageContaining("275/80 R22.5")
                .extracting("code").isEqualTo("AXLE_DIMENSION_MISMATCH");
    }

    @Test
    void dimensionValidatesRanges() {
        assertThatThrownBy(() -> new TireDimension(99, 80, new BigDecimal("22.5"))).isInstanceOf(BusinessRuleException.class);
        assertThatThrownBy(() -> new TireDimension(295, 10, new BigDecimal("22.5"))).isInstanceOf(BusinessRuleException.class);
        assertThatThrownBy(() -> new TireDimension(295, 80, new BigDecimal("9"))).isInstanceOf(BusinessRuleException.class);
        assertThatThrownBy(() -> new TireDimension(295, 80, new BigDecimal("22.55"))).isInstanceOf(BusinessRuleException.class);
        assertThat(new TireDimension(225, 75, new BigDecimal("16.0")).format()).isEqualTo("225/75 R16");
    }

    @Test
    void mountingKeepsHistory() {
        TireMounting mounting = TireMounting.mount(1L, 2L, null, NOW);
        assertThat(mounting.isActive()).isTrue();
        mounting.unmount(NOW.plusSeconds(60));
        assertThat(mounting.isActive()).isFalse();
        assertThatThrownBy(() -> mounting.unmount(NOW)).extracting("code").isEqualTo("MOUNTING_ALREADY_CLOSED");
    }
}
