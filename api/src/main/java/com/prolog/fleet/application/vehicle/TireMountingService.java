package com.prolog.fleet.application.vehicle;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.shared.ConflictException;
import com.prolog.fleet.domain.shared.NotFoundException;
import com.prolog.fleet.domain.tire.AxleBalance;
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
import java.time.Instant;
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
        Vehicle vehicle = vehicles.findById(vehicleId).orElseThrow(() -> new NotFoundException(NotFoundException.Resource.VEHICLE, vehicleId));
        if (command.positionCode() == null || command.positionCode().isBlank()) {
            throw new BusinessRuleException("FIELD_REQUIRED", "Posição é obrigatória");
        }
        if (command.tireId() == null) {
            throw new BusinessRuleException("FIELD_REQUIRED", "Pneu é obrigatório");
        }
        TirePosition position = vehicle.requirePosition(command.positionCode().trim());
        Tire tire = tires.findById(command.tireId()).orElseThrow(() -> new NotFoundException(NotFoundException.Resource.TIRE, command.tireId()));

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

    /**
     * Desvincula o pneu, levando-o ao destino escolhido. Não pode deixar o eixo mais desbalanceado do que
     * estava (os dois lados precisam ter a mesma quantidade de pneus); nesse caso, use {@link #replace}.
     */
    @Transactional
    public VehicleDetails unmount(Long vehicleId, Long tireId, TireStatus destination) {
        Vehicle vehicle = vehicles.findById(vehicleId).orElseThrow(() -> new NotFoundException(NotFoundException.Resource.VEHICLE, vehicleId));
        TireMounting mounting = requireActiveOnVehicle(vehicleId, tireId);
        List<TirePosition> occupied = mountings.findActiveByVehicle(vehicleId).stream()
                .map(TireMounting::getPosition)
                .toList();
        AxleBalance.requireUnmountKeepsBalance(mounting.getPosition(), occupied);
        Tire tire = tires.findById(tireId).orElseThrow(() -> new NotFoundException(NotFoundException.Resource.TIRE, tireId));

        tire.markUnmounted(destination == null ? TireStatus.AVAILABLE : destination);
        mounting.unmount(clock.instant());
        tires.save(tire);
        mountings.save(mounting);
        return assembler.assemble(vehicle);
    }

    /**
     * Substitui o pneu de uma posição por outro numa única operação: o atual sai (para o destino escolhido)
     * e o novo entra na mesma posição. A contagem de pneus do eixo não muda, então é o caminho para trocar o
     * único pneu de um lado. O novo pneu segue as regras do vínculo (disponível e com a medida do eixo).
     */
    @Transactional
    public VehicleDetails replace(Long vehicleId, Long tireId, Commands.ReplaceTire command) {
        Vehicle vehicle = vehicles.findById(vehicleId).orElseThrow(() -> new NotFoundException(NotFoundException.Resource.VEHICLE, vehicleId));
        if (command.newTireId() == null) {
            throw new BusinessRuleException("FIELD_REQUIRED", "Novo pneu é obrigatório");
        }
        if (command.newTireId().equals(tireId)) {
            throw new BusinessRuleException("SAME_TIRE", "Escolha um pneu diferente do que está aplicado");
        }
        TireMounting current = requireActiveOnVehicle(vehicleId, tireId);
        TirePosition position = current.getPosition();
        Tire removed = tires.findById(tireId).orElseThrow(() -> new NotFoundException(NotFoundException.Resource.TIRE, tireId));
        Tire replacement = tires.findById(command.newTireId())
                .orElseThrow(() -> new NotFoundException(NotFoundException.Resource.TIRE, command.newTireId()));
        if (mountings.findActiveByTire(replacement.getId()).isPresent()) {
            throw new ConflictException("TIRE_ALREADY_MOUNTED", "O pneu já está aplicado em um veículo");
        }

        replacement.markMounted();
        List<Long> axleTireIds = mountings.findActiveByVehicle(vehicleId).stream()
                .filter(m -> m.getPosition().axle() == position.axle() && !m.getTireId().equals(tireId))
                .map(TireMounting::getTireId)
                .toList();
        if (!axleTireIds.isEmpty()) {
            replacement.requireSameDimensionOnAxle(position.axle(), tires.findAllByIds(axleTireIds));
        }
        removed.markUnmounted(command.destination() == null ? TireStatus.AVAILABLE : command.destination());

        Instant now = clock.instant();
        current.unmount(now);
        // O vínculo antigo é encerrado (e gravado) antes do novo: o índice único da posição ativa exige essa ordem.
        mountings.save(current);
        tires.save(removed);
        tires.save(replacement);
        mountings.save(TireMounting.mount(vehicleId, replacement.getId(), position, now));
        return assembler.assemble(vehicle);
    }

    private TireMounting requireActiveOnVehicle(Long vehicleId, Long tireId) {
        return mountings.findActiveByTire(tireId)
                .filter(m -> m.getVehicleId().equals(vehicleId))
                .orElseThrow(() -> new BusinessRuleException("TIRE_NOT_ON_VEHICLE",
                        "O pneu informado não está aplicado neste veículo"));
    }
}
