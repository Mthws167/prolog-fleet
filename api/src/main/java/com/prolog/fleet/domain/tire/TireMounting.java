package com.prolog.fleet.domain.tire;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.vehicle.TirePosition;

import java.time.Instant;

/**
 * Vínculo de um pneu a uma posição do diagrama de um veículo. Mantém histórico:
 * o vínculo ativo é aquele sem data de remoção.
 */
public class TireMounting {

    private final Long id;
    private final Long vehicleId;
    private final Long tireId;
    private final TirePosition position;
    private final Instant mountedAt;
    private Instant unmountedAt;

    private TireMounting(Long id, Long vehicleId, Long tireId, TirePosition position, Instant mountedAt,
                         Instant unmountedAt) {
        this.id = id;
        this.vehicleId = vehicleId;
        this.tireId = tireId;
        this.position = position;
        this.mountedAt = mountedAt;
        this.unmountedAt = unmountedAt;
    }

    public static TireMounting mount(Long vehicleId, Long tireId, TirePosition position, Instant now) {
        return new TireMounting(null, vehicleId, tireId, position, now, null);
    }

    public static TireMounting restore(Long id, Long vehicleId, Long tireId, TirePosition position,
                                       Instant mountedAt, Instant unmountedAt) {
        return new TireMounting(id, vehicleId, tireId, position, mountedAt, unmountedAt);
    }

    public void unmount(Instant now) {
        if (!isActive()) {
            throw new BusinessRuleException("MOUNTING_ALREADY_CLOSED", "Este vínculo já foi encerrado");
        }
        this.unmountedAt = now;
    }

    public boolean isActive() {
        return unmountedAt == null;
    }

    public Long getId() {
        return id;
    }

    public Long getVehicleId() {
        return vehicleId;
    }

    public Long getTireId() {
        return tireId;
    }

    public TirePosition getPosition() {
        return position;
    }

    public Instant getMountedAt() {
        return mountedAt;
    }

    public Instant getUnmountedAt() {
        return unmountedAt;
    }
}
