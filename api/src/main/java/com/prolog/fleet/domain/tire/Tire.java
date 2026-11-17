package com.prolog.fleet.domain.tire;

import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.shared.Guard;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.Collection;
import java.util.Set;

/** Pneu rastreado individualmente pelo número de fogo. */
public class Tire {

    static final BigDecimal MAX_PRESSURE_PSI = BigDecimal.valueOf(200);
    private static final Set<TireStatus> UNMOUNT_DESTINATIONS =
            Set.of(TireStatus.AVAILABLE, TireStatus.UNDER_ANALYSIS, TireStatus.DISCARDED);

    private final Long id;
    private final String fireNumber;
    private String brand;
    private TireDimension dimension;
    private BigDecimal acquisitionCost;
    private TireStatus status;
    private BigDecimal recommendedPressurePsi;
    private BigDecimal currentPressurePsi;
    private Instant pressureMeasuredAt;
    private final Instant createdAt;
    private final Long version;

    private Tire(Long id, String fireNumber, String brand, TireDimension dimension, BigDecimal acquisitionCost,
                 TireStatus status, BigDecimal recommendedPressurePsi, BigDecimal currentPressurePsi,
                 Instant pressureMeasuredAt, Instant createdAt, Long version) {
        this.id = id;
        this.fireNumber = fireNumber;
        this.brand = brand;
        this.dimension = dimension;
        this.acquisitionCost = acquisitionCost;
        this.status = status;
        this.recommendedPressurePsi = recommendedPressurePsi;
        this.currentPressurePsi = currentPressurePsi;
        this.pressureMeasuredAt = pressureMeasuredAt;
        this.createdAt = createdAt;
        this.version = version;
    }

    /** Todo pneu novo entra no estoque (disponível). Só fica "em uso" ao ser vinculado a um veículo. */
    public static Tire register(String fireNumber, String brand, TireDimension dimension, BigDecimal acquisitionCost,
                                BigDecimal recommendedPressurePsi, BigDecimal currentPressurePsi, Instant now) {
        Tire tire = new Tire(null, normalizeFireNumber(fireNumber), null, null, null, TireStatus.AVAILABLE,
                null, null, null, now, null);
        tire.applyRegistration(brand, dimension, acquisitionCost, recommendedPressurePsi);
        if (currentPressurePsi != null) {
            tire.registerPressure(currentPressurePsi, now);
        }
        return tire;
    }

    public static Tire restore(Long id, String fireNumber, String brand, TireDimension dimension,
                               BigDecimal acquisitionCost, TireStatus status, BigDecimal recommendedPressurePsi,
                               BigDecimal currentPressurePsi, Instant pressureMeasuredAt, Instant createdAt,
                               Long version) {
        return new Tire(id, fireNumber, brand, dimension, acquisitionCost, status, recommendedPressurePsi,
                currentPressurePsi, pressureMeasuredAt, createdAt, version);
    }

    public static String normalizeFireNumber(String raw) {
        String value = Guard.requireText(raw, "Número de fogo", 20).toUpperCase();
        if (!value.matches("^[A-Z0-9-]+$")) {
            throw new BusinessRuleException("INVALID_FIRE_NUMBER",
                    "Número de fogo aceita apenas letras, números e hífen");
        }
        return value;
    }

    public void updateRegistration(String brand, TireDimension dimension, BigDecimal acquisitionCost,
                                   BigDecimal recommendedPressurePsi) {
        ensureNotDiscarded();
        if (status == TireStatus.IN_USE && dimension != null && !dimension.equals(this.dimension)) {
            throw new BusinessRuleException("TIRE_DIMENSION_LOCKED",
                    "A medida de um pneu em uso não pode ser alterada. Desvincule o pneu do veículo antes de corrigir");
        }
        applyRegistration(brand, dimension, acquisitionCost, recommendedPressurePsi);
    }

    /** Pneus de um mesmo eixo devem ter a mesma medida. */
    public void requireSameDimensionOnAxle(int axle, Collection<Tire> axleTires) {
        axleTires.stream()
                .filter(other -> !other.dimension.equals(dimension))
                .findFirst()
                .ifPresent(other -> {
                    throw new BusinessRuleException("AXLE_DIMENSION_MISMATCH",
                            "O eixo " + axle + " usa pneus " + other.dimension.format() + "; o pneu "
                                    + fireNumber + " é " + dimension.format()
                                    + ". Pneus do mesmo eixo devem ter a mesma medida");
                });
    }

    /** Vincular exige pneu disponível em estoque. */
    public void markMounted() {
        if (status != TireStatus.AVAILABLE) {
            throw new BusinessRuleException("TIRE_NOT_AVAILABLE",
                    "Somente pneus disponíveis podem ser vinculados. Situação atual: " + status);
        }
        status = TireStatus.IN_USE;
    }

    /** Ao desvincular, o pneu volta ao estoque, vai para análise ou é descartado. */
    public void markUnmounted(TireStatus destination) {
        if (status != TireStatus.IN_USE) {
            throw new BusinessRuleException("TIRE_NOT_IN_USE", "O pneu não está em uso");
        }
        if (destination == null || !UNMOUNT_DESTINATIONS.contains(destination)) {
            throw new BusinessRuleException("INVALID_DESTINATION",
                    "Destino inválido ao desvincular. Use AVAILABLE, UNDER_ANALYSIS ou DISCARDED");
        }
        status = destination;
    }

    /**
     * Movimentação manual fora de um veículo. "Em uso" só é alcançado/abandonado pelo vínculo;
     * "descartado" é estado final.
     */
    public void changeStatus(TireStatus target) {
        Guard.requireNonNull(target, "Status");
        if (status == TireStatus.IN_USE || target == TireStatus.IN_USE) {
            throw new BusinessRuleException("STATUS_REQUIRES_MOUNTING",
                    "A situação \"em uso\" só muda ao vincular ou desvincular o pneu de um veículo");
        }
        ensureNotDiscarded();
        if (status == target) {
            throw new BusinessRuleException("STATUS_UNCHANGED", "O pneu já está nessa situação");
        }
        status = target;
    }

    public void registerPressure(BigDecimal psi, Instant measuredAt) {
        ensureNotDiscarded();
        Guard.requireNonNegative(psi, "Pressão");
        if (psi.compareTo(MAX_PRESSURE_PSI) > 0) {
            throw new BusinessRuleException("INVALID_PRESSURE", "Pressão deve estar entre 0 e 200 PSI");
        }
        this.currentPressurePsi = psi;
        this.pressureMeasuredAt = Guard.requireNonNull(measuredAt, "Data da medição");
    }

    private void applyRegistration(String brand, TireDimension dimension, BigDecimal acquisitionCost,
                                   BigDecimal recommendedPressurePsi) {
        this.brand = Guard.requireText(brand, "Marca", 60);
        this.dimension = Guard.requireNonNull(dimension, "Dimensão");
        this.acquisitionCost = Guard.requireNonNegative(acquisitionCost, "Custo de aquisição");
        Guard.requirePositive(recommendedPressurePsi, "Pressão recomendada");
        if (recommendedPressurePsi.compareTo(MAX_PRESSURE_PSI) > 0) {
            throw new BusinessRuleException("INVALID_PRESSURE", "Pressão recomendada deve ser no máximo 200 PSI");
        }
        this.recommendedPressurePsi = recommendedPressurePsi;
    }

    private void ensureNotDiscarded() {
        if (status == TireStatus.DISCARDED) {
            throw new BusinessRuleException("TIRE_DISCARDED", "Pneu descartado não pode ser alterado");
        }
    }

    public Long getId() {
        return id;
    }

    public String getFireNumber() {
        return fireNumber;
    }

    public String getBrand() {
        return brand;
    }

    public TireDimension getDimension() {
        return dimension;
    }

    public BigDecimal getAcquisitionCost() {
        return acquisitionCost;
    }

    public TireStatus getStatus() {
        return status;
    }

    public BigDecimal getRecommendedPressurePsi() {
        return recommendedPressurePsi;
    }

    public BigDecimal getCurrentPressurePsi() {
        return currentPressurePsi;
    }

    public Instant getPressureMeasuredAt() {
        return pressureMeasuredAt;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }

    public Long getVersion() {
        return version;
    }
}
