package com.prolog.fleet.web.vehicle;

import com.prolog.fleet.domain.tire.TireStatus;
import com.prolog.fleet.application.vehicle.VehicleDetails;
import com.prolog.fleet.domain.vehicle.TirePosition;
import com.prolog.fleet.domain.vehicle.Vehicle;
import com.prolog.fleet.domain.vehicle.VehiclePhoto;
import com.prolog.fleet.domain.vehicle.VehicleStatus;
import com.prolog.fleet.domain.vehicle.VehicleType;
import com.prolog.fleet.web.tire.TireDtos.TireResponse;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;

import java.time.Instant;
import java.util.List;

/** Contratos HTTP de veículos e tipos de veículo. */
public final class VehicleDtos {

    private VehicleDtos() {
    }

    // ---------- Requests ----------

    public record CreateVehicleRequest(
            @Schema(example = "ABC1D23")
            @NotBlank(message = "Placa é obrigatória")
            @Pattern(regexp = "^[A-Za-z]{3}-?[0-9][A-Za-z0-9][0-9]{2}$", message = "Placa inválida. Use ABC1234 ou ABC1D23")
            String plate,
            @NotBlank(message = "Marca é obrigatória") @Size(max = 60) String brand,
            @NotBlank(message = "Modelo é obrigatório") @Size(max = 60) String model,
            @NotNull(message = "Tipo é obrigatório") Long typeId,
            @NotNull(message = "Ano de fabricação é obrigatório") @Min(1950) @Max(2100) Integer manufactureYear,
            @NotNull(message = "Ano modelo é obrigatório") @Min(1950) @Max(2101) Integer modelYear,
            @NotNull(message = "Quilometragem é obrigatória") @PositiveOrZero @Max(9_999_999) Long odometerKm,
            @NotNull(message = "Status é obrigatório") VehicleStatus status) {
    }

    public record UpdateVehicleRequest(
            @NotBlank(message = "Marca é obrigatória") @Size(max = 60) String brand,
            @NotBlank(message = "Modelo é obrigatório") @Size(max = 60) String model,
            @NotNull(message = "Tipo é obrigatório") Long typeId,
            @NotNull(message = "Ano de fabricação é obrigatório") @Min(1950) @Max(2100) Integer manufactureYear,
            @NotNull(message = "Ano modelo é obrigatório") @Min(1950) @Max(2101) Integer modelYear,
            @NotNull(message = "Quilometragem é obrigatória") @PositiveOrZero @Max(9_999_999) Long odometerKm,
            @NotNull(message = "Status é obrigatório") VehicleStatus status) {
    }

    public record MountTireRequest(
            @NotNull(message = "Pneu é obrigatório") Long tireId,
            @Schema(example = "211", description = "Código da posição: eixo + lado (1 esq., 2 dir.) + índice (1 ext., 2 int.)")
            @NotBlank(message = "Posição é obrigatória")
            @Pattern(regexp = "^[1-9][12][1-9]$", message = "Código de posição inválido") String positionCode) {
    }

    public record ReplaceTireRequest(
            @NotNull(message = "Novo pneu é obrigatório") Long newTireId,
            @Schema(description = "Destino do pneu retirado: AVAILABLE (padrão), UNDER_ANALYSIS ou DISCARDED")
            TireStatus destination) {
    }

    // ---------- Responses ----------

    public record PositionResponse(Long id, String code, int axle, String axleType, String side, int index) {

        static PositionResponse from(TirePosition p) {
            return new PositionResponse(p.id(), p.code(), p.axle(), p.axleType().name(), p.side().name(), p.index());
        }
    }

    public record VehicleTypeResponse(Long id, String name, List<PositionResponse> positions) {

        static VehicleTypeResponse from(VehicleType type) {
            return new VehicleTypeResponse(type.id(), type.name(),
                    type.positions().stream().map(PositionResponse::from).toList());
        }
    }

    public record TypeRef(Long id, String name) {
    }

    /** Veículo sem pneus (listagem). */
    public record VehicleSummaryResponse(Long id, String plate, String brand, String model, TypeRef type,
                                         int manufactureYear, int modelYear, long odometerKm, String status,
                                         Instant createdAt) {

        static VehicleSummaryResponse from(Vehicle v) {
            return new VehicleSummaryResponse(v.getId(), v.getPlate().value(), v.getBrand(), v.getModel(),
                    new TypeRef(v.getType().id(), v.getType().name()), v.getManufactureYear(), v.getModelYear(),
                    v.getOdometerKm(), v.getStatus().name(), v.getCreatedAt());
        }
    }

    public record SlotResponse(PositionResponse position, TireResponse tire, Instant mountedAt) {
    }

    public record PhotoResponse(Long id, String fileName, String contentType, long sizeBytes, Instant uploadedAt) {

        static PhotoResponse from(VehiclePhoto p) {
            return new PhotoResponse(p.id(), p.fileName(), p.contentType(), p.sizeBytes(), p.uploadedAt());
        }
    }

    /** Veículo completo com diagrama, pneus aplicados e fotos. */
    public record VehicleDetailsResponse(Long id, String plate, String brand, String model, TypeRef type,
                                         int manufactureYear, int modelYear, long odometerKm, String status,
                                         Instant createdAt, int mountedTires, List<SlotResponse> positions,
                                         List<PhotoResponse> photos) {

        static VehicleDetailsResponse from(VehicleDetails details) {
            Vehicle v = details.vehicle();
            List<SlotResponse> slots = details.positions().stream()
                    .map(s -> new SlotResponse(PositionResponse.from(s.position()),
                            s.tire() == null ? null : TireResponse.from(s.tire()), s.mountedAt()))
                    .toList();
            int mounted = (int) slots.stream().filter(s -> s.tire() != null).count();
            return new VehicleDetailsResponse(v.getId(), v.getPlate().value(), v.getBrand(), v.getModel(),
                    new TypeRef(v.getType().id(), v.getType().name()), v.getManufactureYear(), v.getModelYear(),
                    v.getOdometerKm(), v.getStatus().name(), v.getCreatedAt(), mounted, slots,
                    details.photos().stream().map(PhotoResponse::from).toList());
        }
    }
}
