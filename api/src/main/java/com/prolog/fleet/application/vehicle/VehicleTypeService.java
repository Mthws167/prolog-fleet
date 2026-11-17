package com.prolog.fleet.application.vehicle;

import com.prolog.fleet.domain.vehicle.VehicleType;
import com.prolog.fleet.domain.vehicle.VehicleTypeRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class VehicleTypeService {

    private final VehicleTypeRepository types;

    public VehicleTypeService(VehicleTypeRepository types) {
        this.types = types;
    }

    @Transactional(readOnly = true)
    public List<VehicleType> list() {
        return types.findAll();
    }
}
