package com.prolog.fleet.web.catalog;

import com.prolog.fleet.application.catalog.CatalogService;
import com.prolog.fleet.domain.catalog.Collaborator;
import com.prolog.fleet.domain.catalog.CollaboratorRole;
import com.prolog.fleet.domain.catalog.MeasurementUnit;
import com.prolog.fleet.domain.catalog.Product;
import com.prolog.fleet.domain.catalog.ServiceType;
import com.prolog.fleet.domain.catalog.Supplier;
import com.prolog.fleet.web.common.PageParams;
import com.prolog.fleet.web.common.PageResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import org.springdoc.core.annotations.ParameterObject;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.math.BigDecimal;
import java.util.List;

/** Cadastros de apoio à Ordem de Serviço. */
@RestController
@RequestMapping("/api/v1")
@Tag(name = "Cadastros de apoio à OS")
public class CatalogController {

    private final CatalogService catalog;

    public CatalogController(CatalogService catalog) {
        this.catalog = catalog;
    }

    // ---------- Produtos ----------

    public record CreateProductRequest(
            @NotBlank(message = "Nome é obrigatório") @Size(max = 100) String name,
            @NotNull(message = "Unidade é obrigatória") MeasurementUnit unit,
            @NotNull(message = "Custo unitário é obrigatório") @DecimalMin("0") @Digits(integer = 10, fraction = 2)
            BigDecimal unitCost,
            @NotNull(message = "Quantidade em estoque é obrigatória") @DecimalMin("0") @Digits(integer = 9, fraction = 3)
            BigDecimal stockQuantity) {
    }

    public record ProductResponse(Long id, String name, String unit, BigDecimal unitCost, BigDecimal stockQuantity) {

        static ProductResponse from(Product p) {
            return new ProductResponse(p.getId(), p.getName(), p.getUnit().name(), p.getUnitCost(), p.getStockQuantity());
        }
    }

    @GetMapping("/products")
    @Operation(summary = "Lista produtos do estoque")
    public PageResponse<ProductResponse> listProducts(@RequestParam(required = false) @Size(max = 60) String search,
                                                      @Valid @ParameterObject PageParams page) {
        return PageResponse.of(catalog.searchProducts(search, page.toQuery()), ProductResponse::from);
    }

    @PostMapping("/products")
    @ResponseStatus(HttpStatus.CREATED)
    @Operation(summary = "Cadastra um produto no estoque")
    public ProductResponse createProduct(@Valid @RequestBody CreateProductRequest request) {
        return ProductResponse.from(catalog.createProduct(request.name(), request.unit(), request.unitCost(),
                request.stockQuantity()));
    }

    // ---------- Tipos de serviço ----------

    public record ServiceTypeResponse(Long id, String name) {

        static ServiceTypeResponse from(ServiceType t) {
            return new ServiceTypeResponse(t.id(), t.name());
        }
    }

    @GetMapping("/service-types")
    @Operation(summary = "Lista o catálogo de tipos de serviço")
    public List<ServiceTypeResponse> listServiceTypes() {
        return catalog.listServiceTypes().stream().map(ServiceTypeResponse::from).toList();
    }

    // ---------- Fornecedores ----------

    public record CreateSupplierRequest(
            @NotBlank(message = "Nome é obrigatório") @Size(max = 120) String name,
            @Schema(example = "11.222.333/0001-81")
            @NotBlank(message = "CNPJ é obrigatório")
            @Pattern(regexp = "^\\d{2}\\.?\\d{3}\\.?\\d{3}/?\\d{4}-?\\d{2}$", message = "CNPJ em formato inválido")
            String cnpj) {
    }

    public record SupplierResponse(Long id, String name, String cnpj) {

        static SupplierResponse from(Supplier s) {
            return new SupplierResponse(s.id(), s.name(), s.cnpj().formatted());
        }
    }

    @GetMapping("/suppliers")
    @Operation(summary = "Lista fornecedores (busca por nome ou CNPJ)")
    public PageResponse<SupplierResponse> listSuppliers(@RequestParam(required = false) @Size(max = 60) String search,
                                                        @Valid @ParameterObject PageParams page) {
        return PageResponse.of(catalog.searchSuppliers(search, page.toQuery()), SupplierResponse::from);
    }

    @PostMapping("/suppliers")
    @ResponseStatus(HttpStatus.CREATED)
    @Operation(summary = "Cadastra um fornecedor (CNPJ validado)")
    public SupplierResponse createSupplier(@Valid @RequestBody CreateSupplierRequest request) {
        return SupplierResponse.from(catalog.createSupplier(request.name(), request.cnpj()));
    }

    // ---------- Colaboradores ----------

    public record CreateCollaboratorRequest(
            @NotBlank(message = "Nome é obrigatório") @Size(max = 120) String name,
            @NotNull(message = "Função é obrigatória") CollaboratorRole role) {
    }

    public record CollaboratorResponse(Long id, String name, String role) {

        static CollaboratorResponse from(Collaborator c) {
            return new CollaboratorResponse(c.id(), c.name(), c.role().name());
        }
    }

    @GetMapping("/collaborators")
    @Operation(summary = "Lista colaboradores (responsáveis por OS internas)")
    public PageResponse<CollaboratorResponse> listCollaborators(
            @RequestParam(required = false) @Size(max = 60) String search,
            @RequestParam(required = false) CollaboratorRole role,
            @Valid @ParameterObject PageParams page) {
        return PageResponse.of(catalog.searchCollaborators(search, role, page.toQuery()), CollaboratorResponse::from);
    }

    @PostMapping("/collaborators")
    @ResponseStatus(HttpStatus.CREATED)
    @Operation(summary = "Cadastra um colaborador")
    public CollaboratorResponse createCollaborator(@Valid @RequestBody CreateCollaboratorRequest request) {
        return CollaboratorResponse.from(catalog.createCollaborator(request.name(), request.role()));
    }
}
