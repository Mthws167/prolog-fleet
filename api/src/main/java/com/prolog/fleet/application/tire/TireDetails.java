package com.prolog.fleet.application.tire;

import com.prolog.fleet.domain.tire.Tire;

import java.time.Instant;
import java.util.List;

/** Pneu com vínculo atual (se houver) e histórico de aplicações. */
public record TireDetails(Tire tire, Mounting currentMounting, List<Mounting> history) {

    public record Mounting(Long vehicleId, String vehiclePlate, String positionCode, Instant mountedAt,
                           Instant unmountedAt) {
    }
}
