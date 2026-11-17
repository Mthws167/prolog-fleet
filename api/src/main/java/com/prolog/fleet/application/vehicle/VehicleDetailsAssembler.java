package com.prolog.fleet.application.vehicle;

import com.prolog.fleet.application.vehicle.VehicleDetails.PositionSlot;
import com.prolog.fleet.domain.tire.Tire;
import com.prolog.fleet.domain.tire.TireMounting;
import com.prolog.fleet.domain.tire.TireMountingRepository;
import com.prolog.fleet.domain.tire.TireRepository;
import com.prolog.fleet.domain.vehicle.Vehicle;
import com.prolog.fleet.domain.vehicle.VehiclePhotoRepository;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

/** Monta a visão completa de um veículo (diagrama + pneus + fotos). */
@Component
public class VehicleDetailsAssembler {

    private final TireMountingRepository mountings;
    private final TireRepository tires;
    private final VehiclePhotoRepository photos;

    public VehicleDetailsAssembler(TireMountingRepository mountings, TireRepository tires,
                                   VehiclePhotoRepository photos) {
        this.mountings = mountings;
        this.tires = tires;
        this.photos = photos;
    }

    public VehicleDetails assemble(Vehicle vehicle) {
        List<TireMounting> active = mountings.findActiveByVehicle(vehicle.getId());
        Map<Long, Tire> tiresById = tires.findAllByIds(active.stream().map(TireMounting::getTireId).toList())
                .stream().collect(Collectors.toMap(Tire::getId, Function.identity()));
        Map<String, TireMounting> byPosition = active.stream()
                .collect(Collectors.toMap(m -> m.getPosition().code(), Function.identity()));

        List<PositionSlot> slots = vehicle.getType().positions().stream()
                .map(position -> {
                    TireMounting mounting = byPosition.get(position.code());
                    return mounting == null
                            ? new PositionSlot(position, null, null)
                            : new PositionSlot(position, tiresById.get(mounting.getTireId()), mounting.getMountedAt());
                })
                .toList();
        return new VehicleDetails(vehicle, slots, photos.findByVehicleId(vehicle.getId()));
    }
}
