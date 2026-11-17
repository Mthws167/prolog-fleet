package com.prolog.fleet.web.tire;

import com.prolog.fleet.application.tire.TireDetails;
import com.prolog.fleet.domain.tire.Tire;
import com.prolog.fleet.domain.tire.TireDimension;
import com.prolog.fleet.domain.tire.TireStatus;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

/** Contratos HTTP de pneus. */
public final class TireDtos {

    private TireDtos() {
    }

    // ---------- Requests ----------

    public record CreateTireRequest(
            @Schema(example = "PN0041")
            @NotBlank(message = "Número de fogo é obrigatório") @Size(max = 20)
            @Pattern(regexp = "^[A-Za-z0-9-]+$", message = "Número de fogo aceita apenas letras, números e hífen")
            String fireNumber,
            @NotBlank(message = "Marca é obrigatória") @Size(max = 60) String brand,
            @Schema(example = "295") @NotNull(message = "Largura é obrigatória") @Min(100) @Max(500) Integer width,
            @Schema(example = "80") @NotNull(message = "Altura é obrigatória") @Min(20) @Max(120) Integer aspectRatio,
            @Schema(example = "22.5") @NotNull(message = "Aro é obrigatório") @DecimalMin("10") @DecimalMax("30")
            @Digits(integer = 2, fraction = 1) BigDecimal rim,
            @NotNull(message = "Custo de aquisição é obrigatório") @DecimalMin("0") @Digits(integer = 10, fraction = 2)
            BigDecimal acquisitionCost,
            @NotNull(message = "Pressão recomendada é obrigatória") @DecimalMin(value = "0", inclusive = false)
            @DecimalMax("200") @Digits(integer = 3, fraction = 1) BigDecimal recommendedPressurePsi,
            @DecimalMin("0") @DecimalMax("200") @Digits(integer = 3, fraction = 1) BigDecimal currentPressurePsi) {
    }

    public record UpdateTireRequest(
            @NotBlank(message = "Marca é obrigatória") @Size(max = 60) String brand,
            @NotNull @Min(100) @Max(500) Integer width,
            @NotNull @Min(20) @Max(120) Integer aspectRatio,
            @NotNull @DecimalMin("10") @DecimalMax("30") @Digits(integer = 2, fraction = 1) BigDecimal rim,
            @NotNull @DecimalMin("0") @Digits(integer = 10, fraction = 2) BigDecimal acquisitionCost,
            @NotNull @DecimalMin(value = "0", inclusive = false) @DecimalMax("200") @Digits(integer = 3, fraction = 1)
            BigDecimal recommendedPressurePsi) {
    }

    public record PressureRequest(
            @NotNull(message = "Pressão é obrigatória") @DecimalMin("0") @DecimalMax("200")
            @Digits(integer = 3, fraction = 1) BigDecimal pressurePsi) {
    }

    public record StatusRequest(@NotNull(message = "Status é obrigatório") TireStatus status) {
    }

    // ---------- Responses ----------

    public record DimensionResponse(int width, int aspectRatio, BigDecimal rim, String label) {

        static DimensionResponse from(TireDimension d) {
            return new DimensionResponse(d.width(), d.aspectRatio(), d.rim(), d.format());
        }
    }

    public record TireResponse(Long id, String fireNumber, String brand, DimensionResponse dimension,
                               BigDecimal acquisitionCost, String status, BigDecimal recommendedPressurePsi,
                               BigDecimal currentPressurePsi, Instant pressureMeasuredAt, Instant createdAt) {

        public static TireResponse from(Tire t) {
            return new TireResponse(t.getId(), t.getFireNumber(), t.getBrand(), DimensionResponse.from(t.getDimension()),
                    t.getAcquisitionCost(), t.getStatus().name(), t.getRecommendedPressurePsi(),
                    t.getCurrentPressurePsi(), t.getPressureMeasuredAt(), t.getCreatedAt());
        }
    }

    public record MountingResponse(Long vehicleId, String vehiclePlate, String positionCode, Instant mountedAt,
                                   Instant unmountedAt) {

        static MountingResponse from(TireDetails.Mounting m) {
            return m == null ? null : new MountingResponse(m.vehicleId(), m.vehiclePlate(), m.positionCode(),
                    m.mountedAt(), m.unmountedAt());
        }
    }

    public record TireDetailsResponse(TireResponse tire, MountingResponse currentMounting,
                                      List<MountingResponse> history) {

        static TireDetailsResponse from(TireDetails details) {
            return new TireDetailsResponse(TireResponse.from(details.tire()),
                    MountingResponse.from(details.currentMounting()),
                    details.history().stream().map(MountingResponse::from).toList());
        }
    }
}
