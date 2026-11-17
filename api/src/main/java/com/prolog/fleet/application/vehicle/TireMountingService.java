package com.prolog.fleet.application.vehicle;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.shared.ConflictException;
import com.prolog.fleet.domain.shared.NotFoundException;
import com.prolog.fleet.domain.tire.Tire;
import com.prolog.fleet.domain.tire.TireMounting;
import com.prolog.fleet.domain.tire.TireMountingRepository;
import com.prolog.fleet.domain.tire.TireRepository;
import com.prolog.fleet.domain.tire.TireStatus;
import com.prolog.fleet.domain.vehicle.TirePosition;
import com.prolog.fleet.domain.vehicle.Vehicle;
import com.prolog.fleet.domain.vehicle.VehicleRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.util.List;

/** Vincula e desvincula pneus em posições do diagrama do veículo. */
@Service
public class TireMountingService {

    private final VehicleRepository vehicles;
    private final TireRepository tires;
    private final TireMountingRepository mountings;
    private final VehicleDetailsAssembler assembler;
    private final Clock clock;

    public TireMountingService(VehicleRepository vehicles, TireRepository tires, TireMountingRepository mountings,
                               VehicleDetailsAssembler assembler, Clock clock) {
        this.vehicles = vehicles;
        this.tires = tires;
        this.mountings = mountings;
        this.assembler = assembler;
        this.clock = clock;
    }

    /**
     * Regras: a posição deve existir no diagrama do tipo do veículo; a posição deve estar livre
     * (um veículo não pode ter dois pneus na mesma posição); o pneu deve estar disponível;
     * pneus do mesmo eixo devem ter a mesma medida.
     */
    @Transactional
    public VehicleDetails mount(Long vehicleId, Commands.MountTire command) {
        Vehicle vehicle = vehicles.findById(vehicleId).orElseThrow(() -> new NotFoundException("Veículo", vehicleId));
        if (command.positionCode() == null || command.positionCode().isBlank()) {
            throw new BusinessRuleException("FIELD_REQUIRED", "Posição é obrigatória");
        }
        if (command.tireId() == null) {
            throw new BusinessRuleException("FIELD_REQUIRED", "Pneu é obrigatório");
        }
        TirePosition position = vehicle.requirePosition(command.positionCode().trim());
        Tire tire = tires.findById(command.tireId()).orElseThrow(() -> new NotFoundException("Pneu", command.tireId()));

        if (mountings.existsActiveAtPosition(vehicleId, position.id())) {
            throw new ConflictException("POSITION_OCCUPIED",
                    "A posição " + position.code() + " já possui um pneu aplicado");
        }
        if (mountings.findActiveByTire(tire.getId()).isPresent()) {
            throw new ConflictException("TIRE_ALREADY_MOUNTED", "O pneu já está aplicado em um veículo");
        }
        tire.markMounted();
        List<Long> axleTireIds = mountings.findActiveByVehicle(vehicleId).stream()
                .filter(m -> m.getPosition().axle() == position.axle())
                .map(TireMounting::getTireId)
                .toList();
        if (!axleTireIds.isEmpty()) {
            tire.requireSameDimensionOnAxle(position.axle(), tires.findAllByIds(axleTireIds));
        }
        tires.save(tire);
        mountings.save(TireMounting.mount(vehicleId, tire.getId(), position, clock.instant()));
        return assembler.assemble(vehicle);
    }

    @Transactional
    public VehicleDetails unmount(Long vehicleId, Long tireId, TireStatus destination) {
        Vehicle vehicle = vehicles.findById(vehicleId).orElseThrow(() -> new NotFoundException("Veículo", vehicleId));
        TireMounting mounting = mountings.findActiveByTire(tireId)
                .filter(m -> m.getVehicleId().equals(vehicleId))
                .orElseThrow(() -> new BusinessRuleException("TIRE_NOT_ON_VEHICLE",
                        "O pneu informado não está aplicado neste veículo"));
        Tire tire = tires.findById(tireId).orElseThrow(() -> new NotFoundException("Pneu", tireId));

        tire.markUnmounted(destination == null ? TireStatus.AVAILABLE : destination);
        mounting.unmount(clock.instant());
        tires.save(tire);
        mountings.save(mounting);
        return assembler.assemble(vehicle);
    }
}
