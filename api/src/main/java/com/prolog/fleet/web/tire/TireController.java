package com.prolog.fleet.web.tire;

import com.prolog.fleet.application.tire.TireDetails;
import com.prolog.fleet.application.tire.TireService;
import com.prolog.fleet.domain.tire.TireFilter;
import com.prolog.fleet.domain.tire.TireStatus;
import com.prolog.fleet.web.common.PageParams;
import com.prolog.fleet.web.common.PageResponse;
import com.prolog.fleet.web.tire.TireDtos.CreateTireRequest;
import com.prolog.fleet.web.tire.TireDtos.PressureRequest;
import com.prolog.fleet.web.tire.TireDtos.StatusRequest;
import com.prolog.fleet.web.tire.TireDtos.TireDetailsResponse;
import com.prolog.fleet.web.tire.TireDtos.TireResponse;
import com.prolog.fleet.web.tire.TireDtos.UpdateTireRequest;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Size;
import org.springdoc.core.annotations.ParameterObject;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

import java.math.BigDecimal;

@RestController
@RequestMapping("/api/v1/tires")
@Tag(name = "Pneus")
public class TireController {

    private final TireService tires;

    public TireController(TireService tires) {
        this.tires = tires;
    }

    @GetMapping
    @Operation(summary = "Lista pneus", description = "Ordenação: fireNumber, brand, status, acquisitionCost, createdAt")
    public PageResponse<TireResponse> list(
            @Parameter(description = "Busca por número de fogo ou marca") @RequestParam(required = false) @Size(max = 60) String search,
            @RequestParam(required = false) TireStatus status,
            @Parameter(description = "Largura (mm)") @RequestParam(required = false) Integer width,
            @Parameter(description = "Altura (% da largura)") @RequestParam(required = false) Integer aspectRatio,
            @Parameter(description = "Aro (polegadas)") @RequestParam(required = false) BigDecimal rim,
            @Valid @ParameterObject PageParams page) {
        return PageResponse.of(tires.search(new TireFilter(search, status, width, aspectRatio, rim), page.toQuery()),
                TireResponse::from);
    }

    @GetMapping("/{id}")
    @Operation(summary = "Consulta um pneu com vínculo atual e histórico de aplicações")
    public TireDetailsResponse get(@PathVariable Long id) {
        return TireDetailsResponse.from(tires.details(id));
    }

    @PostMapping
    @Operation(summary = "Insere um pneu (entra no estoque como disponível)")
    public ResponseEntity<TireDetailsResponse> create(@Valid @RequestBody CreateTireRequest request) {
        TireDetails created = tires.create(new TireService.CreateTire(request.fireNumber(), request.brand(),
                request.width(), request.aspectRatio(), request.rim(), request.acquisitionCost(),
                request.recommendedPressurePsi(), request.currentPressurePsi()));
        return ResponseEntity.created(ServletUriComponentsBuilder.fromCurrentRequest().path("/{id}")
                        .buildAndExpand(created.tire().getId()).toUri())
                .body(TireDetailsResponse.from(created));
    }

    @PutMapping("/{id}")
    @Operation(summary = "Atualiza o cadastro do pneu (número de fogo é imutável)")
    public TireDetailsResponse update(@PathVariable Long id, @Valid @RequestBody UpdateTireRequest request) {
        return TireDetailsResponse.from(tires.update(id, new TireService.UpdateTire(request.brand(), request.width(),
                request.aspectRatio(), request.rim(), request.acquisitionCost(), request.recommendedPressurePsi())));
    }

    @PatchMapping("/{id}/pressure")
    @Operation(summary = "Registra uma medição de pressão (PSI)")
    public TireDetailsResponse registerPressure(@PathVariable Long id, @Valid @RequestBody PressureRequest request) {
        return TireDetailsResponse.from(tires.registerPressure(id, request.pressurePsi()));
    }

    @PatchMapping("/{id}/status")
    @Operation(summary = "Movimenta o pneu fora do veículo: AVAILABLE, UNDER_ANALYSIS ou DISCARDED")
    public TireDetailsResponse changeStatus(@PathVariable Long id, @Valid @RequestBody StatusRequest request) {
        return TireDetailsResponse.from(tires.changeStatus(id, request.status()));
    }
}
