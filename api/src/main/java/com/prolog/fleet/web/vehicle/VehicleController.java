package com.prolog.fleet.web.vehicle;

import com.prolog.fleet.application.vehicle.Commands;
import com.prolog.fleet.application.vehicle.TireMountingService;
import com.prolog.fleet.application.vehicle.VehicleDetails;
import com.prolog.fleet.application.vehicle.VehicleService;
import com.prolog.fleet.application.vehicle.VehicleTypeService;
import com.prolog.fleet.domain.tire.TireStatus;
import com.prolog.fleet.domain.vehicle.VehicleFilter;
import com.prolog.fleet.domain.vehicle.VehicleStatus;
import com.prolog.fleet.web.common.FileResponses;
import com.prolog.fleet.web.common.PageParams;
import com.prolog.fleet.web.common.PageResponse;
import com.prolog.fleet.web.vehicle.VehicleDtos.CreateVehicleRequest;
import com.prolog.fleet.web.vehicle.VehicleDtos.MountTireRequest;
import com.prolog.fleet.web.vehicle.VehicleDtos.ReplaceTireRequest;
import com.prolog.fleet.web.vehicle.VehicleDtos.PhotoResponse;
import com.prolog.fleet.web.vehicle.VehicleDtos.UpdateVehicleRequest;
import com.prolog.fleet.web.vehicle.VehicleDtos.VehicleDetailsResponse;
import com.prolog.fleet.web.vehicle.VehicleDtos.VehicleSummaryResponse;
import com.prolog.fleet.web.vehicle.VehicleDtos.VehicleTypeResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Size;
import org.springdoc.core.annotations.ParameterObject;
import org.springframework.core.io.InputStreamResource;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

import java.net.URI;
import java.util.List;

@RestController
@RequestMapping("/api/v1")
@Tag(name = "Veículos")
public class VehicleController {

    private final VehicleService vehicles;
    private final VehicleTypeService types;
    private final TireMountingService mounting;

    public VehicleController(VehicleService vehicles, VehicleTypeService types, TireMountingService mounting) {
        this.vehicles = vehicles;
        this.types = types;
        this.mounting = mounting;
    }

    @GetMapping("/vehicle-types")
    @Operation(summary = "Lista os tipos de veículo com o diagrama de posições de pneus")
    public List<VehicleTypeResponse> listTypes() {
        return types.list().stream().map(VehicleTypeResponse::from).toList();
    }

    @GetMapping("/vehicles")
    @Operation(summary = "Lista veículos (sem os pneus aplicados)",
            description = "Ordenação: plate, brand, model, odometerKm, createdAt, status")
    public PageResponse<VehicleSummaryResponse> list(
            @Parameter(description = "Busca por placa, marca ou modelo") @RequestParam(required = false) @Size(max = 60) String search,
            @RequestParam(required = false) VehicleStatus status,
            @RequestParam(required = false) Long typeId,
            @Valid @ParameterObject PageParams page) {
        return PageResponse.of(vehicles.search(new VehicleFilter(search, status, typeId), page.toQuery()),
                VehicleSummaryResponse::from);
    }

    @GetMapping("/vehicles/{id}")
    @Operation(summary = "Consulta um veículo com os pneus aplicados e suas posições")
    public VehicleDetailsResponse get(@PathVariable Long id) {
        return VehicleDetailsResponse.from(vehicles.details(id));
    }

    @PostMapping("/vehicles")
    @Operation(summary = "Insere um veículo")
    public ResponseEntity<VehicleDetailsResponse> create(@Valid @RequestBody CreateVehicleRequest request) {
        VehicleDetails created = vehicles.create(new Commands.CreateVehicle(request.plate(), request.brand(),
                request.model(), request.typeId(), request.manufactureYear(), request.modelYear(),
                request.odometerKm(), request.status()));
        URI location = ServletUriComponentsBuilder.fromCurrentRequest().path("/{id}")
                .buildAndExpand(created.vehicle().getId()).toUri();
        return ResponseEntity.created(location).body(VehicleDetailsResponse.from(created));
    }

    @PutMapping("/vehicles/{id}")
    @Operation(summary = "Atualiza o cadastro (km não pode diminuir; tipo só muda sem pneus aplicados)")
    public VehicleDetailsResponse update(@PathVariable Long id, @Valid @RequestBody UpdateVehicleRequest request) {
        return VehicleDetailsResponse.from(vehicles.update(id, new Commands.UpdateVehicle(request.brand(),
                request.model(), request.typeId(), request.manufactureYear(), request.modelYear(),
                request.odometerKm(), request.status())));
    }

    @PostMapping("/vehicles/{id}/tires")
    @ResponseStatus(HttpStatus.CREATED)
    @Operation(summary = "Vincula um pneu disponível a uma posição livre do diagrama do veículo")
    public VehicleDetailsResponse mountTire(@PathVariable Long id, @Valid @RequestBody MountTireRequest request) {
        return VehicleDetailsResponse.from(mounting.mount(id,
                new Commands.MountTire(request.tireId(), request.positionCode())));
    }

    @DeleteMapping("/vehicles/{id}/tires/{tireId}")
    @Operation(summary = "Desvincula um pneu do veículo",
            description = "destination define a nova situação do pneu: AVAILABLE (padrão), UNDER_ANALYSIS ou DISCARDED")
    public VehicleDetailsResponse unmountTire(@PathVariable Long id, @PathVariable Long tireId,
                                              @RequestParam(required = false) TireStatus destination) {
        return VehicleDetailsResponse.from(mounting.unmount(id, tireId, destination));
    }

    @PostMapping("/vehicles/{id}/tires/{tireId}/replacement")
    @Operation(summary = "Substitui o pneu de uma posição por outro numa única operação",
            description = "O pneu atual sai para o destino informado e o novo (disponível, com a medida do eixo) entra "
                    + "na mesma posição. É o caminho para trocar o único pneu de um lado do eixo, que não pode ser "
                    + "desvinculado sozinho (os dois lados precisam ter a mesma quantidade de pneus).")
    public VehicleDetailsResponse replaceTire(@PathVariable Long id, @PathVariable Long tireId,
                                              @Valid @RequestBody ReplaceTireRequest request) {
        return VehicleDetailsResponse.from(mounting.replace(id, tireId,
                new Commands.ReplaceTire(request.newTireId(), request.destination())));
    }

    @PostMapping(path = "/vehicles/{id}/photos", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @ResponseStatus(HttpStatus.CREATED)
    @Operation(summary = "Envia uma foto de registro (JPEG, PNG ou WEBP, até 5 MB)")
    public PhotoResponse uploadPhoto(@PathVariable Long id, @RequestPart("file") MultipartFile file) {
        return PhotoResponse.from(vehicles.addPhoto(id, FileResponses.toUploaded(file)));
    }

    @GetMapping("/vehicles/{id}/photos/{photoId}/content")
    @Operation(summary = "Conteúdo da foto")
    public ResponseEntity<InputStreamResource> photoContent(@PathVariable Long id, @PathVariable Long photoId) {
        return FileResponses.toResponse(vehicles.photoContent(id, photoId));
    }
}
