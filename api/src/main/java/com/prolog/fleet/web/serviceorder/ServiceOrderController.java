package com.prolog.fleet.web.serviceorder;

import com.prolog.fleet.application.serviceorder.AttachmentService;
import com.prolog.fleet.application.serviceorder.ServiceOrderCommands;
import com.prolog.fleet.application.serviceorder.ServiceOrderService;
import com.prolog.fleet.application.serviceorder.ServiceOrderViews;
import com.prolog.fleet.domain.serviceorder.ExecutionType;
import com.prolog.fleet.domain.serviceorder.NewItem;
import com.prolog.fleet.domain.serviceorder.ServiceOrderFilter;
import com.prolog.fleet.domain.serviceorder.ServiceOrderStatus;
import com.prolog.fleet.web.common.FileResponses;
import com.prolog.fleet.web.common.PageParams;
import com.prolog.fleet.web.common.PageResponse;
import com.prolog.fleet.web.serviceorder.ServiceOrderDtos.AttachmentResponse;
import com.prolog.fleet.web.serviceorder.ServiceOrderDtos.ItemRequest;
import com.prolog.fleet.web.serviceorder.ServiceOrderDtos.OpenServiceOrderRequest;
import com.prolog.fleet.web.serviceorder.ServiceOrderDtos.ResolveItemRequest;
import com.prolog.fleet.web.serviceorder.ServiceOrderDtos.ServiceOrderDetailsResponse;
import com.prolog.fleet.web.serviceorder.ServiceOrderDtos.ServiceOrderSummaryResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springdoc.core.annotations.ParameterObject;
import org.springframework.core.io.InputStreamResource;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

import java.util.List;

@RestController
@RequestMapping("/api/v1/service-orders")
@Tag(name = "Ordens de Serviço Avulsas")
public class ServiceOrderController {

    private final ServiceOrderService orders;
    private final AttachmentService attachments;

    public ServiceOrderController(ServiceOrderService orders, AttachmentService attachments) {
        this.orders = orders;
        this.attachments = attachments;
    }

    @PostMapping
    @Operation(summary = "Abre uma OS avulsa para um veículo",
            description = "INTERNAL exige collaboratorId; EXTERNAL exige supplierId. A km informada não pode ser "
                    + "menor que a do veículo e passa a ser a km atual dele.")
    public ResponseEntity<ServiceOrderDetailsResponse> open(@Valid @RequestBody OpenServiceOrderRequest request) {
        List<NewItem> items = request.items().stream()
                .map(i -> new NewItem(i.description(), i.priority())).toList();
        ServiceOrderViews.Details created = orders.open(new ServiceOrderCommands.Open(request.vehicleId(),
                request.odometerKm(), request.executionType(), request.collaboratorId(), request.supplierId(),
                request.description(), items));
        return ResponseEntity.created(ServletUriComponentsBuilder.fromCurrentRequest().path("/{id}")
                        .buildAndExpand(created.order().getId()).toUri())
                .body(ServiceOrderDetailsResponse.from(created));
    }

    @GetMapping
    @Operation(summary = "Lista OS com filtros", description = "Ordenação: openedAt (padrão, desc), status, id")
    public PageResponse<ServiceOrderSummaryResponse> list(@RequestParam(required = false) ServiceOrderStatus status,
                                                          @RequestParam(required = false) Long vehicleId,
                                                          @RequestParam(required = false) ExecutionType executionType,
                                                          @Valid @ParameterObject PageParams page) {
        return PageResponse.of(orders.search(new ServiceOrderFilter(status, vehicleId, executionType), page.toQuery()),
                ServiceOrderSummaryResponse::from);
    }

    @GetMapping("/{id}")
    @Operation(summary = "Detalhe da OS: itens, serviços, produtos, custos e anexos")
    public ServiceOrderDetailsResponse get(@PathVariable Long id) {
        return ServiceOrderDetailsResponse.from(orders.details(id));
    }

    @PostMapping("/{id}/items")
    @ResponseStatus(HttpStatus.CREATED)
    @Operation(summary = "Adiciona um item/problema a uma OS aberta")
    public ServiceOrderDetailsResponse addItem(@PathVariable Long id, @Valid @RequestBody ItemRequest request) {
        return ServiceOrderDetailsResponse.from(orders.addItem(id, new NewItem(request.description(), request.priority())));
    }

    @PostMapping("/{id}/items/{itemId}/resolution")
    @Operation(summary = "Resolve um item (serviços, produtos do estoque e mão de obra)",
            description = "Quando todos os itens ficam resolvidos, a OS é fechada automaticamente.")
    public ServiceOrderDetailsResponse resolveItem(@PathVariable Long id, @PathVariable Long itemId,
                                                   @Valid @RequestBody ResolveItemRequest request) {
        List<ServiceOrderCommands.ServiceInput> services = request.services() == null ? List.of()
                : request.services().stream().map(s -> new ServiceOrderCommands.ServiceInput(s.serviceTypeId(),
                s.description(), s.cost())).toList();
        List<ServiceOrderCommands.ProductInput> products = request.products() == null ? List.of()
                : request.products().stream().map(p -> new ServiceOrderCommands.ProductInput(p.productId(),
                p.quantity())).toList();
        return ServiceOrderDetailsResponse.from(orders.resolveItem(id, itemId,
                new ServiceOrderCommands.ResolveItem(services, products, request.laborCost(), request.notes())));
    }

    @PostMapping(path = "/{id}/attachments", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @ResponseStatus(HttpStatus.CREATED)
    @Operation(summary = "Anexa foto, PDF ou vídeo à OS (opcionalmente a um item). Até 25 MB")
    public AttachmentResponse uploadAttachment(@PathVariable Long id,
                                               @RequestParam(required = false) Long itemId,
                                               @RequestPart("file") MultipartFile file) {
        return AttachmentResponse.from(attachments.upload(id, itemId, FileResponses.toUploaded(file)));
    }

    @GetMapping("/{id}/attachments/{attachmentId}/content")
    @Operation(summary = "Download do anexo")
    public ResponseEntity<InputStreamResource> attachmentContent(@PathVariable Long id,
                                                                 @PathVariable Long attachmentId) {
        return FileResponses.toResponse(attachments.download(id, attachmentId));
    }
}
