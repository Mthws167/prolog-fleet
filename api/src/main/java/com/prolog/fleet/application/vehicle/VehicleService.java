package com.prolog.fleet.application.vehicle;

import com.prolog.fleet.application.shared.FileContent;
import com.prolog.fleet.application.shared.FileStorage;
import com.prolog.fleet.application.shared.FileTypeDetector;
import com.prolog.fleet.application.shared.UploadLimits;
import com.prolog.fleet.application.shared.UploadedFile;
import com.prolog.fleet.domain.shared.ConflictException;
import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.shared.NotFoundException;
import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;
import com.prolog.fleet.domain.tire.TireMountingRepository;
import com.prolog.fleet.domain.vehicle.Plate;
import com.prolog.fleet.domain.vehicle.Vehicle;
import com.prolog.fleet.domain.vehicle.VehicleFilter;
import com.prolog.fleet.domain.vehicle.VehiclePhoto;
import com.prolog.fleet.domain.vehicle.VehiclePhotoRepository;
import com.prolog.fleet.domain.vehicle.VehicleRepository;
import com.prolog.fleet.domain.vehicle.VehicleType;
import com.prolog.fleet.domain.vehicle.VehicleTypeRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Instant;

@Service
public class VehicleService {

    private final VehicleRepository vehicles;
    private final VehicleTypeRepository types;
    private final TireMountingRepository mountings;
    private final VehiclePhotoRepository photos;
    private final FileStorage storage;
    private final VehicleDetailsAssembler assembler;
    private final UploadLimits limits;
    private final Clock clock;

    public VehicleService(VehicleRepository vehicles, VehicleTypeRepository types, TireMountingRepository mountings,
                          VehiclePhotoRepository photos, FileStorage storage, VehicleDetailsAssembler assembler,
                          UploadLimits limits, Clock clock) {
        this.vehicles = vehicles;
        this.types = types;
        this.mountings = mountings;
        this.photos = photos;
        this.storage = storage;
        this.assembler = assembler;
        this.limits = limits;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public PageResult<Vehicle> search(VehicleFilter filter, PageQuery page) {
        return vehicles.search(filter, page);
    }

    @Transactional(readOnly = true)
    public VehicleDetails details(Long id) {
        return assembler.assemble(require(id));
    }

    @Transactional
    public VehicleDetails create(Commands.CreateVehicle command) {
        Plate plate = new Plate(command.plate());
        if (vehicles.existsByPlate(plate)) {
            throw new ConflictException("PLATE_ALREADY_EXISTS", "Já existe um veículo com a placa " + plate);
        }
        Vehicle vehicle = Vehicle.create(plate, command.brand(), command.model(), requireType(command.typeId()),
                command.manufactureYear(), command.modelYear(), command.odometerKm(), command.status(), now());
        return assembler.assemble(vehicles.save(vehicle));
    }

    @Transactional
    public VehicleDetails update(Long id, Commands.UpdateVehicle command) {
        Vehicle vehicle = require(id);
        boolean hasTires = !mountings.findActiveByVehicle(id).isEmpty();
        vehicle.update(command.brand(), command.model(), requireType(command.typeId()), command.manufactureYear(),
                command.modelYear(), command.odometerKm(), command.status(), hasTires, now());
        return assembler.assemble(vehicles.save(vehicle));
    }

    @Transactional
    public VehiclePhoto addPhoto(Long vehicleId, UploadedFile file) {
        require(vehicleId);
        String contentType = FileTypeDetector.requireAllowed(file, FileTypeDetector.IMAGES, limits.photoMaxBytes());
        String key = storage.store(file.content());
        try {
            return photos.save(new VehiclePhoto(null, vehicleId,
                    FileTypeDetector.sanitizeFileName(file.originalName()), contentType, file.size(), key, now()));
        } catch (RuntimeException e) {
            storage.delete(key);
            throw e;
        }
    }

    @Transactional(readOnly = true)
    public FileContent photoContent(Long vehicleId, Long photoId) {
        VehiclePhoto photo = photos.findByIdAndVehicleId(photoId, vehicleId)
                .orElseThrow(() -> new NotFoundException(NotFoundException.Resource.VEHICLE_PHOTO, photoId));
        return new FileContent(photo.fileName(), photo.contentType(), photo.sizeBytes(),
                storage.open(photo.storageKey()));
    }

    private Vehicle require(Long id) {
        return vehicles.findById(id).orElseThrow(() -> new NotFoundException(NotFoundException.Resource.VEHICLE, id));
    }

    private VehicleType requireType(Long typeId) {
        if (typeId == null) {
            throw new BusinessRuleException("FIELD_REQUIRED", "Tipo é obrigatório");
        }
        return types.findById(typeId).orElseThrow(() -> new NotFoundException(NotFoundException.Resource.VEHICLE_TYPE, typeId));
    }

    private Instant now() {
        return clock.instant();
    }
}
