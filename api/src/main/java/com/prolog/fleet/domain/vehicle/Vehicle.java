package com.prolog.fleet.domain.vehicle;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.shared.Guard;

import java.time.Instant;
import java.time.ZoneOffset;

/** Unidade da frota identificada pela placa. */
public class Vehicle {

    static final int MIN_YEAR = 1950;

    private final Long id;
    private final Plate plate;
    private String brand;
    private String model;
    private VehicleType type;
    private int manufactureYear;
    private int modelYear;
    private long odometerKm;
    private VehicleStatus status;
    private final Instant createdAt;
    private final Long version;

    private Vehicle(Long id, Plate plate, String brand, String model, VehicleType type, int manufactureYear,
                    int modelYear, long odometerKm, VehicleStatus status, Instant createdAt, Long version) {
        this.id = id;
        this.plate = plate;
        this.brand = brand;
        this.model = model;
        this.type = type;
        this.manufactureYear = manufactureYear;
        this.modelYear = modelYear;
        this.odometerKm = odometerKm;
        this.status = status;
        this.createdAt = createdAt;
        this.version = version;
    }

    public static Vehicle create(Plate plate, String brand, String model, VehicleType type, int manufactureYear,
                                 int modelYear, long odometerKm, VehicleStatus status, Instant now) {
        Vehicle vehicle = new Vehicle(null, Guard.requireNonNull(plate, "Placa"), null, null, null, 0, 0, 0,
                null, now, null);
        vehicle.applyRegistration(brand, model, type, manufactureYear, modelYear, status, now);
        vehicle.odometerKm = validateOdometer(odometerKm);
        return vehicle;
    }

    public static Vehicle restore(Long id, Plate plate, String brand, String model, VehicleType type,
                                  int manufactureYear, int modelYear, long odometerKm, VehicleStatus status,
                                  Instant createdAt, Long version) {
        return new Vehicle(id, plate, brand, model, type, manufactureYear, modelYear, odometerKm, status,
                createdAt, version);
    }

    /**
     * Atualiza o cadastro. O tipo (diagrama) só pode mudar sem pneus aplicados, pois as posições deixariam de existir.
     */
    public void update(String brand, String model, VehicleType type, int manufactureYear, int modelYear,
                       long odometerKm, VehicleStatus status, boolean hasMountedTires, Instant now) {
        Guard.requireNonNull(type, "Tipo");
        if (!type.id().equals(this.type.id()) && hasMountedTires) {
            throw new BusinessRuleException("TYPE_CHANGE_WITH_TIRES",
                    "Não é possível alterar o tipo de um veículo com pneus aplicados");
        }
        applyRegistration(brand, model, type, manufactureYear, modelYear, status, now);
        registerOdometer(odometerKm);
    }

    /** O odômetro é uma leitura acumulada: nunca diminui. */
    public void registerOdometer(long km) {
        validateOdometer(km);
        if (km < this.odometerKm) {
            throw new BusinessRuleException("ODOMETER_DECREASE",
                    "A quilometragem informada (" + km + ") é menor que a atual (" + odometerKm + ")");
        }
        this.odometerKm = km;
    }

    public TirePosition requirePosition(String code) {
        return type.requirePosition(code);
    }

    private void applyRegistration(String brand, String model, VehicleType type, int manufactureYear,
                                   int modelYear, VehicleStatus status, Instant now) {
        this.brand = Guard.requireText(brand, "Marca", 60);
        this.model = Guard.requireText(model, "Modelo", 60);
        this.type = Guard.requireNonNull(type, "Tipo");
        this.status = Guard.requireNonNull(status, "Status");
        validateYears(manufactureYear, modelYear, now.atZone(ZoneOffset.UTC).getYear());
        this.manufactureYear = manufactureYear;
        this.modelYear = modelYear;
    }

    private static void validateYears(int manufactureYear, int modelYear, int currentYear) {
        if (manufactureYear < MIN_YEAR || manufactureYear > currentYear) {
            throw new BusinessRuleException("INVALID_MANUFACTURE_YEAR",
                    "Ano de fabricação deve estar entre " + MIN_YEAR + " e " + currentYear);
        }
        if (modelYear < manufactureYear || modelYear > manufactureYear + 1) {
            throw new BusinessRuleException("INVALID_MODEL_YEAR",
                    "Ano modelo deve ser igual ao ano de fabricação ou o ano seguinte");
        }
    }

    private static long validateOdometer(long km) {
        if (km < 0) {
            throw new BusinessRuleException("NEGATIVE_VALUE", "Quilometragem não pode ser negativa");
        }
        return km;
    }

    public Long getId() {
        return id;
    }

    public Plate getPlate() {
        return plate;
    }

    public String getBrand() {
        return brand;
    }

    public String getModel() {
        return model;
    }

    public VehicleType getType() {
        return type;
    }

    public int getManufactureYear() {
        return manufactureYear;
    }

    public int getModelYear() {
        return modelYear;
    }

    public long getOdometerKm() {
        return odometerKm;
    }

    public VehicleStatus getStatus() {
        return status;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }

    public Long getVersion() {
        return version;
    }
}
