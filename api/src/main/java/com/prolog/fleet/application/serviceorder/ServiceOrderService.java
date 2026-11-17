package com.prolog.fleet.application.serviceorder;

import com.prolog.fleet.domain.catalog.Collaborator;
import com.prolog.fleet.domain.catalog.CollaboratorRepository;
import com.prolog.fleet.domain.catalog.Product;
import com.prolog.fleet.domain.catalog.ProductRepository;
import com.prolog.fleet.domain.catalog.ServiceType;
import com.prolog.fleet.domain.catalog.ServiceTypeRepository;
import com.prolog.fleet.domain.catalog.Supplier;
import com.prolog.fleet.domain.catalog.SupplierRepository;
import com.prolog.fleet.domain.serviceorder.ItemResolution;
import com.prolog.fleet.domain.serviceorder.NewItem;
import com.prolog.fleet.domain.serviceorder.PerformedService;
import com.prolog.fleet.domain.serviceorder.ServiceOrder;
import com.prolog.fleet.domain.serviceorder.ServiceOrderAttachmentRepository;
import com.prolog.fleet.domain.serviceorder.ServiceOrderFilter;
import com.prolog.fleet.domain.serviceorder.ServiceOrderRepository;
import com.prolog.fleet.domain.serviceorder.UsedProduct;
import com.prolog.fleet.domain.shared.BusinessRuleException;
import com.prolog.fleet.domain.shared.NotFoundException;
import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;
import com.prolog.fleet.domain.vehicle.Vehicle;
import com.prolog.fleet.domain.vehicle.VehicleRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.function.Function;
import java.util.stream.Collectors;

/** Casos de uso da Ordem de Serviço Avulsa. */
@Service
public class ServiceOrderService {

    private final ServiceOrderRepository orders;
    private final ServiceOrderAttachmentRepository attachments;
    private final VehicleRepository vehicles;
    private final CollaboratorRepository collaborators;
    private final SupplierRepository suppliers;
    private final ServiceTypeRepository serviceTypes;
    private final ProductRepository products;
    private final Clock clock;

    public ServiceOrderService(ServiceOrderRepository orders, ServiceOrderAttachmentRepository attachments,
                               VehicleRepository vehicles, CollaboratorRepository collaborators,
                               SupplierRepository suppliers, ServiceTypeRepository serviceTypes,
                               ProductRepository products, Clock clock) {
        this.orders = orders;
        this.attachments = attachments;
        this.vehicles = vehicles;
        this.collaborators = collaborators;
        this.suppliers = suppliers;
        this.serviceTypes = serviceTypes;
        this.products = products;
        this.clock = clock;
    }

    /**
     * Abre a OS registrando a quilometragem atual do veículo. Como o odômetro é acumulado, a km informada
     * não pode ser menor que a registrada no veículo, e passa a ser a km atual dele.
     */
    @Transactional
    public ServiceOrderViews.Details open(ServiceOrderCommands.Open command) {
        Vehicle vehicle = vehicles.findById(command.vehicleId())
                .orElseThrow(() -> new NotFoundException(NotFoundException.Resource.VEHICLE, command.vehicleId()));
        if (command.collaboratorId() != null) {
            requireCollaborator(command.collaboratorId());
        }
        if (command.supplierId() != null) {
            requireSupplier(command.supplierId());
        }
        Instant now = clock.instant();
        ServiceOrder order = ServiceOrder.open(vehicle.getId(), command.odometerKm(), command.executionType(),
                command.collaboratorId(), command.supplierId(), command.description(), command.items(), now);
        vehicle.registerOdometer(command.odometerKm());
        vehicles.save(vehicle);
        return details(orders.save(order));
    }

    @Transactional(readOnly = true)
    public PageResult<ServiceOrderViews.Summary> search(ServiceOrderFilter filter, PageQuery page) {
        PageResult<ServiceOrder> result = orders.search(filter, page);
        List<ServiceOrder> content = result.content();
        Map<Long, Vehicle> vehicleById = vehicles.findAllByIds(ids(content, ServiceOrder::getVehicleId)).stream()
                .collect(Collectors.toMap(Vehicle::getId, Function.identity()));
        Map<Long, Collaborator> collaboratorById = collaborators.findAllByIds(ids(content, ServiceOrder::getCollaboratorId))
                .stream().collect(Collectors.toMap(Collaborator::id, Function.identity()));
        Map<Long, Supplier> supplierById = suppliers.findAllByIds(ids(content, ServiceOrder::getSupplierId)).stream()
                .collect(Collectors.toMap(Supplier::id, Function.identity()));
        return result.map(order -> new ServiceOrderViews.Summary(order, vehicleById.get(order.getVehicleId()),
                order.getCollaboratorId() == null ? null : collaboratorById.get(order.getCollaboratorId()),
                order.getSupplierId() == null ? null : supplierById.get(order.getSupplierId())));
    }

    @Transactional(readOnly = true)
    public ServiceOrderViews.Details details(Long id) {
        return details(require(id));
    }

    @Transactional
    public ServiceOrderViews.Details addItem(Long id, NewItem item) {
        ServiceOrder order = requireForUpdate(id);
        order.addItem(item, clock.instant());
        return details(orders.save(order));
    }

    /**
     * Resolve um item: registra serviços e produtos (com baixa no estoque e custo unitário congelado)
     * e a mão de obra. Se todos os itens ficarem resolvidos, a OS fecha automaticamente.
     * A OS é bloqueada durante a transação: resoluções simultâneas da mesma OS rodam em sequência,
     * então a segunda enxerga o que a primeira gravou (fecha a OS ou recusa o item já resolvido).
     */
    @Transactional
    public ServiceOrderViews.Details resolveItem(Long id, Long itemId, ServiceOrderCommands.ResolveItem command) {
        ServiceOrder order = requireForUpdate(id);
        if (!order.isOpen()) {
            throw new BusinessRuleException("SERVICE_ORDER_CLOSED", "A OS está fechada e não pode ser alterada");
        }
        order.findItem(itemId);

        Map<Long, ServiceType> typeById = serviceTypes.findAllByIds(command.services().stream()
                        .map(ServiceOrderCommands.ServiceInput::serviceTypeId).filter(Objects::nonNull).distinct().toList())
                .stream().collect(Collectors.toMap(ServiceType::id, Function.identity()));
        List<PerformedService> services = command.services().stream()
                .map(input -> {
                    ServiceType type = typeById.get(input.serviceTypeId());
                    if (type == null) {
                        throw new NotFoundException(NotFoundException.Resource.SERVICE_TYPE, input.serviceTypeId());
                    }
                    return PerformedService.of(type.id(), type.name(), input.description(), input.cost());
                })
                .toList();

        Map<Long, Product> productById = products.findAllByIds(command.products().stream()
                        .map(ServiceOrderCommands.ProductInput::productId).filter(Objects::nonNull).distinct().toList())
                .stream().collect(Collectors.toMap(Product::getId, Function.identity()));
        List<UsedProduct> used = command.products().stream()
                .map(input -> {
                    Product product = productById.get(input.productId());
                    if (product == null) {
                        throw new NotFoundException(NotFoundException.Resource.PRODUCT, input.productId());
                    }
                    product.consume(input.quantity());
                    return UsedProduct.of(product.getId(), product.getName(), input.quantity(), product.getUnitCost());
                })
                .toList();
        productById.values().forEach(products::save);

        order.resolveItem(itemId, new ItemResolution(services, used, command.laborCost(), command.notes()),
                clock.instant());
        return details(orders.save(order));
    }

    ServiceOrder require(Long id) {
        return orders.findById(id).orElseThrow(() -> new NotFoundException(NotFoundException.Resource.SERVICE_ORDER, id));
    }

    private ServiceOrder requireForUpdate(Long id) {
        return orders.findByIdForUpdate(id).orElseThrow(() -> new NotFoundException(NotFoundException.Resource.SERVICE_ORDER, id));
    }

    private ServiceOrderViews.Details details(ServiceOrder order) {
        Vehicle vehicle = vehicles.findById(order.getVehicleId())
                .orElseThrow(() -> new NotFoundException(NotFoundException.Resource.VEHICLE, order.getVehicleId()));
        Collaborator collaborator = order.getCollaboratorId() == null ? null : requireCollaborator(order.getCollaboratorId());
        Supplier supplier = order.getSupplierId() == null ? null : requireSupplier(order.getSupplierId());
        return new ServiceOrderViews.Details(order, vehicle, collaborator, supplier,
                attachments.findByServiceOrderId(order.getId()));
    }

    private Collaborator requireCollaborator(Long id) {
        return collaborators.findById(id).orElseThrow(() -> new NotFoundException(NotFoundException.Resource.COLLABORATOR, id));
    }

    private Supplier requireSupplier(Long id) {
        return suppliers.findById(id).orElseThrow(() -> new NotFoundException(NotFoundException.Resource.SUPPLIER, id));
    }

    private static List<Long> ids(List<ServiceOrder> orders, Function<ServiceOrder, Long> getter) {
        return orders.stream().map(getter).filter(Objects::nonNull).distinct().toList();
    }
}
