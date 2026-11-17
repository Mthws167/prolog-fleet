package com.prolog.fleet.application.tire;

import com.prolog.fleet.domain.shared.ConflictException;
import com.prolog.fleet.domain.shared.NotFoundException;
import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;
import com.prolog.fleet.domain.tire.Tire;
import com.prolog.fleet.domain.tire.TireDimension;
import com.prolog.fleet.domain.tire.TireFilter;
import com.prolog.fleet.domain.tire.TireMounting;
import com.prolog.fleet.domain.tire.TireMountingRepository;
import com.prolog.fleet.domain.tire.TireRepository;
import com.prolog.fleet.domain.tire.TireStatus;
import com.prolog.fleet.domain.vehicle.Vehicle;
import com.prolog.fleet.domain.vehicle.VehicleRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Clock;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@Service
public class TireService {

    private final TireRepository tires;
    private final TireMountingRepository mountings;
    private final VehicleRepository vehicles;
    private final Clock clock;

    public TireService(TireRepository tires, TireMountingRepository mountings, VehicleRepository vehicles,
                       Clock clock) {
        this.tires = tires;
        this.mountings = mountings;
        this.vehicles = vehicles;
        this.clock = clock;
    }

    public record CreateTire(String fireNumber, String brand, int width, int aspectRatio, BigDecimal rim,
                             BigDecimal acquisitionCost, BigDecimal recommendedPressurePsi,
                             BigDecimal currentPressurePsi) {
    }

    public record UpdateTire(String brand, int width, int aspectRatio, BigDecimal rim, BigDecimal acquisitionCost,
                             BigDecimal recommendedPressurePsi) {
    }

    @Transactional(readOnly = true)
    public PageResult<Tire> search(TireFilter filter, PageQuery page) {
        return tires.search(filter, page);
    }

    @Transactional(readOnly = true)
    public TireDetails details(Long id) {
        return assemble(require(id));
    }

    @Transactional
    public TireDetails create(CreateTire command) {
        String fireNumber = Tire.normalizeFireNumber(command.fireNumber());
        if (tires.existsByFireNumber(fireNumber)) {
            throw new ConflictException("FIRE_NUMBER_ALREADY_EXISTS",
                    "Já existe um pneu com o número de fogo " + fireNumber);
        }
        Tire tire = Tire.register(fireNumber, command.brand(),
                new TireDimension(command.width(), command.aspectRatio(), command.rim()),
                command.acquisitionCost(), command.recommendedPressurePsi(), command.currentPressurePsi(),
                clock.instant());
        return assemble(tires.save(tire));
    }

    @Transactional
    public TireDetails update(Long id, UpdateTire command) {
        Tire tire = require(id);
        tire.updateRegistration(command.brand(),
                new TireDimension(command.width(), command.aspectRatio(), command.rim()),
                command.acquisitionCost(), command.recommendedPressurePsi());
        return assemble(tires.save(tire));
    }

    @Transactional
    public TireDetails registerPressure(Long id, BigDecimal psi) {
        Tire tire = require(id);
        tire.registerPressure(psi, clock.instant());
        return assemble(tires.save(tire));
    }

    @Transactional
    public TireDetails changeStatus(Long id, TireStatus status) {
        Tire tire = require(id);
        tire.changeStatus(status);
        return assemble(tires.save(tire));
    }

    private Tire require(Long id) {
        return tires.findById(id).orElseThrow(() -> new NotFoundException(NotFoundException.Resource.TIRE, id));
    }

    private TireDetails assemble(Tire tire) {
        List<TireMounting> history = mountings.findHistoryByTire(tire.getId());
        Map<Long, String> plates = vehicles.findAllByIds(history.stream().map(TireMounting::getVehicleId)
                        .distinct().toList())
                .stream().collect(Collectors.toMap(Vehicle::getId, v -> v.getPlate().value()));
        List<TireDetails.Mounting> entries = history.stream()
                .map(m -> new TireDetails.Mounting(m.getVehicleId(), plates.get(m.getVehicleId()),
                        m.getPosition().code(), m.getMountedAt(), m.getUnmountedAt()))
                .toList();
        TireDetails.Mounting current = entries.stream().filter(e -> e.unmountedAt() == null).findFirst().orElse(null);
        return new TireDetails(tire, current, entries);
    }
}
