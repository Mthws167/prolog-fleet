package com.prolog.fleet.domain.tire;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.vehicle.AxleType;
import com.prolog.fleet.domain.vehicle.TirePosition;
import com.prolog.fleet.domain.vehicle.VehicleSide;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class AxleBalanceTest {

    static final TirePosition P111 = position("111", 1, VehicleSide.LEFT, 1);
    static final TirePosition P121 = position("121", 1, VehicleSide.RIGHT, 1);
    static final TirePosition P311 = position("311", 3, VehicleSide.LEFT, 1);
    static final TirePosition P312 = position("312", 3, VehicleSide.LEFT, 2);
    static final TirePosition P321 = position("321", 3, VehicleSide.RIGHT, 1);
    static final TirePosition P322 = position("322", 3, VehicleSide.RIGHT, 2);

    static TirePosition position(String code, int axle, VehicleSide side, int index) {
        return new TirePosition((long) code.hashCode(), code, axle, AxleType.REAR, side, index);
    }

    @Test
    void blocksRemovingTheOnlyTireOfOneSideWhenTheOtherSideHasOne() {
        assertThatThrownBy(() -> AxleBalance.requireUnmountKeepsBalance(P111, List.of(P111, P121)))
                .isInstanceOf(BusinessRuleException.class)
                .extracting("code").isEqualTo("AXLE_UNBALANCED");
    }

    @Test
    void blocksAnyRemovalFromACompleteDualAxle() {
        List<TirePosition> full = List.of(P311, P312, P321, P322);
        for (TirePosition removed : full) {
            assertThatThrownBy(() -> AxleBalance.requireUnmountKeepsBalance(removed, full))
                    .extracting("code").isEqualTo("AXLE_UNBALANCED");
        }
    }

    @Test
    void allowsRemovalThatBalancesOrEmptiesTheAxle() {
        // 2 x 1: tirar do lado com mais pneus equilibra o eixo
        assertThatCode(() -> AxleBalance.requireUnmountKeepsBalance(P312, List.of(P311, P312, P321)))
                .doesNotThrowAnyException();
        // 1 x 0: desfazer o único vínculo do eixo deixa os dois lados vazios
        assertThatCode(() -> AxleBalance.requireUnmountKeepsBalance(P111, List.of(P111)))
                .doesNotThrowAnyException();
    }

    @Test
    void blocksRemovalFromTheSideWithFewerTires() {
        assertThatThrownBy(() -> AxleBalance.requireUnmountKeepsBalance(P321, List.of(P311, P312, P321)))
                .extracting("code").isEqualTo("AXLE_UNBALANCED");
    }

    @Test
    void otherAxlesDoNotCount() {
        assertThatCode(() -> AxleBalance.requireUnmountKeepsBalance(P111, List.of(P111, P311, P312, P321)))
                .doesNotThrowAnyException();
    }

    @Test
    void countsTheRemovedPositionEvenWhenItIsNotInTheList() {
        assertThatThrownBy(() -> AxleBalance.requireUnmountKeepsBalance(P111, List.of(P121)))
                .extracting("code").isEqualTo("AXLE_UNBALANCED");
    }
}
