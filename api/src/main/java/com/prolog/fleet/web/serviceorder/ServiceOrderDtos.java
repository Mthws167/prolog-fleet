package com.prolog.fleet.web.serviceorder;

import com.prolog.fleet.application.serviceorder.ServiceOrderViews;
import com.prolog.fleet.domain.catalog.Collaborator;
import com.prolog.fleet.domain.catalog.Supplier;
import com.prolog.fleet.domain.serviceorder.CostSummary;
import com.prolog.fleet.domain.serviceorder.ExecutionType;
import com.prolog.fleet.domain.serviceorder.Priority;
import com.prolog.fleet.domain.serviceorder.ServiceOrder;
import com.prolog.fleet.domain.serviceorder.ServiceOrderAttachment;
import com.prolog.fleet.domain.serviceorder.ServiceOrderItem;
import com.prolog.fleet.domain.vehicle.Vehicle;
import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

/** Contratos HTTP da Ordem de Serviço Avulsa. */
public final class ServiceOrderDtos {

    private ServiceOrderDtos() {
    }

    // ---------- Requests ----------

    public record ItemRequest(
            @NotBlank(message = "Descrição do item é obrigatória") @Size(max = 500) String description,
            @NotNull(message = "Prioridade é obrigatória") Priority priority) {
    }

    public record OpenServiceOrderRequest(
            @NotNull(message = "Veículo é obrigatório") Long vehicleId,
            @NotNull(message = "Quilometragem é obrigatória") @PositiveOrZero @Max(9_999_999) Long odometerKm,
            @NotNull(message = "Tipo de execução é obrigatório") ExecutionType executionType,
            Long collaboratorId,
            Long supplierId,
            @Size(max = 1000) String description,
            @NotEmpty(message = "Informe pelo menos um item") @Size(max = 50) List<@Valid @NotNull ItemRequest> items) {
    }

    public record ServiceRequest(
            @NotNull(message = "Tipo de serviço é obrigatório") Long serviceTypeId,
            @Size(max = 255) String description,
            @NotNull(message = "Custo do serviço é obrigatório") @DecimalMin("0") @Digits(integer = 10, fraction = 2)
            BigDecimal cost) {
    }

    public record ProductUsageRequest(
            @NotNull(message = "Produto é obrigatório") Long productId,
            @NotNull(message = "Quantidade é obrigatória") @DecimalMin(value = "0", inclusive = false)
            @Digits(integer = 9, fraction = 3) BigDecimal quantity) {
    }

    public record ResolveItemRequest(
            @Size(max = 20) List<@Valid @NotNull ServiceRequest> services,
            @Size(max = 20) List<@Valid @NotNull ProductUsageRequest> products,
            @NotNull(message = "Custo de mão de obra é obrigatório") @DecimalMin("0") @Digits(integer = 10, fraction = 2)
            BigDecimal laborCost,
            @Size(max = 1000) String notes) {
    }

    // ---------- Responses ----------

    public record CostResponse(BigDecimal products, BigDecimal services, BigDecimal labor, BigDecimal total) {

        static CostResponse from(CostSummary c) {
            return new CostResponse(c.products(), c.services(), c.labor(), c.total());
        }
    }

    public record VehicleRef(Long id, String plate, String brand, String model, String type) {

        static VehicleRef from(Vehicle v) {
            return v == null ? null
                    : new VehicleRef(v.getId(), v.getPlate().value(), v.getBrand(), v.getModel(), v.getType().name());
        }
    }

    public record CollaboratorRef(Long id, String name, String role) {

        static CollaboratorRef from(Collaborator c) {
            return c == null ? null : new CollaboratorRef(c.id(), c.name(), c.role().name());
        }
    }

    public record SupplierRef(Long id, String name, String cnpj) {

        static SupplierRef from(Supplier s) {
            return s == null ? null : new SupplierRef(s.id(), s.name(), s.cnpj().formatted());
        }
    }

    public record PerformedServiceResponse(Long id, Long serviceTypeId, String serviceTypeName, String description,
                                           BigDecimal cost) {
    }

    public record UsedProductResponse(Long id, Long productId, String productName, BigDecimal quantity,
                                      BigDecimal unitCost, BigDecimal totalCost) {
    }

    public record ItemResponse(Long id, String description, String priority, String status, BigDecimal laborCost,
                               String resolutionNotes, Instant createdAt, Instant resolvedAt,
                               List<PerformedServiceResponse> services, List<UsedProductResponse> products,
                               CostResponse costs) {

        static ItemResponse from(ServiceOrderItem i) {
            return new ItemResponse(i.getId(), i.getDescription(), i.getPriority().name(), i.getStatus().name(),
                    i.getLaborCost(), i.getResolutionNotes(), i.getCreatedAt(), i.getResolvedAt(),
                    i.getServices().stream().map(s -> new PerformedServiceResponse(s.id(), s.serviceTypeId(),
                            s.serviceTypeName(), s.description(), s.cost())).toList(),
                    i.getProducts().stream().map(p -> new UsedProductResponse(p.id(), p.productId(), p.productName(),
                            p.quantity(), p.unitCost(), p.totalCost())).toList(),
                    CostResponse.from(i.costs()));
        }
    }

    public record AttachmentResponse(Long id, Long itemId, String fileName, String contentType, long sizeBytes,
                                     Instant uploadedAt) {

        static AttachmentResponse from(ServiceOrderAttachment a) {
            return new AttachmentResponse(a.id(), a.itemId(), a.fileName(), a.contentType(), a.sizeBytes(),
                    a.uploadedAt());
        }
    }

    public record ServiceOrderSummaryResponse(Long id, String status, String executionType, VehicleRef vehicle,
                                              CollaboratorRef collaborator, SupplierRef supplier,
                                              long openedOdometerKm, Instant openedAt, Instant closedAt,
                                              int itemsTotal, int itemsPending, CostResponse costs) {

        static ServiceOrderSummaryResponse from(ServiceOrderViews.Summary view) {
            ServiceOrder o = view.order();
            int pending = (int) o.getItems().stream().filter(i -> !i.isResolved()).count();
            return new ServiceOrderSummaryResponse(o.getId(), o.getStatus().name(), o.getExecutionType().name(),
                    VehicleRef.from(view.vehicle()), CollaboratorRef.from(view.collaborator()),
                    SupplierRef.from(view.supplier()), o.getOpenedOdometerKm(), o.getOpenedAt(), o.getClosedAt(),
                    o.getItems().size(), pending, CostResponse.from(o.costs()));
        }
    }

    public record ServiceOrderDetailsResponse(Long id, String status, String executionType, String description,
                                              VehicleRef vehicle, CollaboratorRef collaborator, SupplierRef supplier,
                                              long openedOdometerKm, Instant openedAt, Instant closedAt,
                                              List<ItemResponse> items, CostResponse costs,
                                              List<AttachmentResponse> attachments) {

        static ServiceOrderDetailsResponse from(ServiceOrderViews.Details view) {
            ServiceOrder o = view.order();
            return new ServiceOrderDetailsResponse(o.getId(), o.getStatus().name(), o.getExecutionType().name(),
                    o.getDescription(), VehicleRef.from(view.vehicle()), CollaboratorRef.from(view.collaborator()),
                    SupplierRef.from(view.supplier()), o.getOpenedOdometerKm(), o.getOpenedAt(), o.getClosedAt(),
                    o.getItems().stream().map(ItemResponse::from).toList(), CostResponse.from(o.costs()),
                    view.attachments().stream().map(AttachmentResponse::from).toList());
        }
    }
}
