package com.prolog.fleet.domain.tire;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.vehicle.TirePosition;
import com.prolog.fleet.domain.vehicle.VehicleSide;

import java.util.Collection;
import java.util.List;

/**
 * Equilíbrio dos lados de um eixo: os dois lados precisam ter a mesma quantidade de pneus
 * (no rodado simples, um de cada lado; no duplo, a mesma quantidade em cada lado).
 * <p>
 * Vincular é livre, um lado por vez, então o eixo pode ficar desigual enquanto é montado. Por isso a regra
 * vale para o desvínculo: ele nunca pode deixar o eixo mais desbalanceado do que estava. Desfazer um
 * vínculo que deixou o eixo desigual continua permitido; para trocar o único pneu de um lado, use a
 * substituição, que não altera a contagem.
 */
public final class AxleBalance {

    private AxleBalance() {
    }

    /**
     * @param removed  posição do pneu que será desvinculado
     * @param occupied posições ocupadas no veículo antes do desvínculo (com ou sem {@code removed})
     */
    public static void requireUnmountKeepsBalance(TirePosition removed, Collection<TirePosition> occupied) {
        List<TirePosition> others = occupied.stream().filter(p -> !p.code().equals(removed.code())).toList();
        long leftAfter = count(others, removed.axle(), VehicleSide.LEFT);
        long rightAfter = count(others, removed.axle(), VehicleSide.RIGHT);
        long left = removed.side() == VehicleSide.LEFT ? leftAfter + 1 : leftAfter;
        long right = removed.side() == VehicleSide.RIGHT ? rightAfter + 1 : rightAfter;
        if (Math.abs(leftAfter - rightAfter) > Math.abs(left - right)) {
            throw new BusinessRuleException("AXLE_UNBALANCED", String.format(
                    "O eixo %d ficaria com %d pneu(s) no lado esquerdo e %d no direito. Os dois lados do eixo "
                            + "precisam ter a mesma quantidade de pneus: use \"Substituir pneu\" para trocar este pneu",
                    removed.axle(), leftAfter, rightAfter));
        }
    }

    private static long count(Collection<TirePosition> occupied, int axle, VehicleSide side) {
        return occupied.stream().filter(p -> p.axle() == axle && p.side() == side).count();
    }
}
