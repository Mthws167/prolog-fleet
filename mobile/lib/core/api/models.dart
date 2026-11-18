// Contratos da API (espelham os DTOs do back-end e os tipos do client React em web/src/api/types.ts).
// Conversão manual de JSON: poucos modelos, sem geração de código para manter o projeto simples de ler.

typedef Json = Map<String, dynamic>;

T _enum<T extends Enum>(List<T> values, Object? raw) => values.firstWhere((v) => v.apiName == raw);

double _d(Object? v) => (v as num).toDouble();
double? _dn(Object? v) => v == null ? null : (v as num).toDouble();
DateTime _dt(Object? v) => DateTime.parse(v! as String).toLocal();
DateTime? _dtn(Object? v) => v == null ? null : DateTime.parse(v as String).toLocal();
List<T> _list<T>(Object? raw, T Function(Json) f) => [for (final e in (raw as List<dynamic>? ?? const [])) f(e as Json)];

extension ApiEnumName on Enum {
  /// Nome usado pela API (UPPER_SNAKE_CASE).
  String get apiName => name.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]}').toUpperCase();
}

enum VehicleStatus { active, inactive }

enum TireStatus { inUse, available, underAnalysis, discarded }

enum AxleType { front, rear }

enum VehicleSide { left, right }

enum ServiceOrderStatus { open, closed }

enum ExecutionType { internal, external }

enum ItemStatus { pending, resolved }

enum Priority { low, medium, high }

enum MeasurementUnit { unit, liter, kilogram, meter }

enum CollaboratorRole { mechanic, tireTechnician, painter, electrician, other }

class PageResult<T> {
  const PageResult({required this.content, required this.page, required this.size, required this.totalElements, required this.totalPages});

  factory PageResult.fromJson(Json j, T Function(Json) item) => PageResult(
        content: _list(j['content'], item),
        page: j['page'] as int,
        size: j['size'] as int,
        totalElements: j['totalElements'] as int,
        totalPages: j['totalPages'] as int,
      );

  final List<T> content;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
}

class User {
  const User({required this.id, required this.username, required this.name, required this.role});

  factory User.fromJson(Json j) =>
      User(id: j['id'] as int, username: j['username'] as String, name: j['name'] as String, role: j['role'] as String);

  final int id;
  final String username;
  final String name;
  final String role;

  Json toJson() => {'id': id, 'username': username, 'name': name, 'role': role};
}

class LoginResponse {
  const LoginResponse({required this.accessToken, required this.expiresAt, required this.user});

  factory LoginResponse.fromJson(Json j) => LoginResponse(
        accessToken: j['accessToken'] as String,
        expiresAt: _dt(j['expiresAt']),
        user: User.fromJson(j['user'] as Json),
      );

  final String accessToken;
  final DateTime expiresAt;
  final User user;
}

// ---------- Veículos ----------

class TirePosition {
  const TirePosition({required this.id, required this.code, required this.axle, required this.axleType, required this.side, required this.index});

  factory TirePosition.fromJson(Json j) => TirePosition(
        id: j['id'] as int,
        code: j['code'] as String,
        axle: j['axle'] as int,
        axleType: _enum(AxleType.values, j['axleType']),
        side: _enum(VehicleSide.values, j['side']),
        index: j['index'] as int,
      );

  final int id;
  final String code;
  final int axle;
  final AxleType axleType;
  final VehicleSide side;
  final int index;
}

class VehicleType {
  const VehicleType({required this.id, required this.name, required this.positions});

  factory VehicleType.fromJson(Json j) =>
      VehicleType(id: j['id'] as int, name: j['name'] as String, positions: _list(j['positions'], TirePosition.fromJson));

  final int id;
  final String name;
  final List<TirePosition> positions;
}

class TypeRef {
  const TypeRef({required this.id, required this.name});

  factory TypeRef.fromJson(Json j) => TypeRef(id: j['id'] as int, name: j['name'] as String);

  final int id;
  final String name;
}

class VehicleSummary {
  const VehicleSummary({
    required this.id,
    required this.plate,
    required this.brand,
    required this.model,
    required this.type,
    required this.manufactureYear,
    required this.modelYear,
    required this.odometerKm,
    required this.status,
    required this.createdAt,
  });

  factory VehicleSummary.fromJson(Json j) => VehicleSummary(
        id: j['id'] as int,
        plate: j['plate'] as String,
        brand: j['brand'] as String,
        model: j['model'] as String,
        type: TypeRef.fromJson(j['type'] as Json),
        manufactureYear: j['manufactureYear'] as int,
        modelYear: j['modelYear'] as int,
        odometerKm: j['odometerKm'] as int,
        status: _enum(VehicleStatus.values, j['status']),
        createdAt: _dt(j['createdAt']),
      );

  final int id;
  final String plate;
  final String brand;
  final String model;
  final TypeRef type;
  final int manufactureYear;
  final int modelYear;
  final int odometerKm;
  final VehicleStatus status;
  final DateTime createdAt;
}

class PositionSlot {
  const PositionSlot({required this.position, required this.tire, required this.mountedAt});

  factory PositionSlot.fromJson(Json j) => PositionSlot(
        position: TirePosition.fromJson(j['position'] as Json),
        tire: j['tire'] == null ? null : Tire.fromJson(j['tire'] as Json),
        mountedAt: _dtn(j['mountedAt']),
      );

  final TirePosition position;
  final Tire? tire;
  final DateTime? mountedAt;
}

class VehiclePhoto {
  const VehiclePhoto({required this.id, required this.fileName, required this.contentType, required this.sizeBytes, required this.uploadedAt});

  factory VehiclePhoto.fromJson(Json j) => VehiclePhoto(
        id: j['id'] as int,
        fileName: j['fileName'] as String,
        contentType: j['contentType'] as String,
        sizeBytes: j['sizeBytes'] as int,
        uploadedAt: _dt(j['uploadedAt']),
      );

  final int id;
  final String fileName;
  final String contentType;
  final int sizeBytes;
  final DateTime uploadedAt;
}

class VehicleDetails extends VehicleSummary {
  const VehicleDetails({
    required super.id,
    required super.plate,
    required super.brand,
    required super.model,
    required super.type,
    required super.manufactureYear,
    required super.modelYear,
    required super.odometerKm,
    required super.status,
    required super.createdAt,
    required this.mountedTires,
    required this.positions,
    required this.photos,
  });

  factory VehicleDetails.fromJson(Json j) {
    final s = VehicleSummary.fromJson(j);
    return VehicleDetails(
      id: s.id,
      plate: s.plate,
      brand: s.brand,
      model: s.model,
      type: s.type,
      manufactureYear: s.manufactureYear,
      modelYear: s.modelYear,
      odometerKm: s.odometerKm,
      status: s.status,
      createdAt: s.createdAt,
      mountedTires: j['mountedTires'] as int,
      positions: _list(j['positions'], PositionSlot.fromJson),
      photos: _list(j['photos'], VehiclePhoto.fromJson),
    );
  }

  final int mountedTires;
  final List<PositionSlot> positions;
  final List<VehiclePhoto> photos;
}

class VehiclePayload {
  const VehiclePayload({
    this.plate,
    required this.brand,
    required this.model,
    required this.typeId,
    required this.manufactureYear,
    required this.modelYear,
    required this.odometerKm,
    required this.status,
  });

  final String? plate;
  final String brand;
  final String model;
  final int typeId;
  final int manufactureYear;
  final int modelYear;
  final int odometerKm;
  final VehicleStatus status;

  Json toJson() => {
        'plate': ?plate,
        'brand': brand,
        'model': model,
        'typeId': typeId,
        'manufactureYear': manufactureYear,
        'modelYear': modelYear,
        'odometerKm': odometerKm,
        'status': status.apiName,
      };
}

// ---------- Pneus ----------

class TireDimension {
  const TireDimension({required this.width, required this.aspectRatio, required this.rim, required this.label});

  factory TireDimension.fromJson(Json j) =>
      TireDimension(width: j['width'] as int, aspectRatio: j['aspectRatio'] as int, rim: _d(j['rim']), label: j['label'] as String);

  final int width;
  final int aspectRatio;
  final double rim;
  final String label;
}

class Tire {
  const Tire({
    required this.id,
    required this.fireNumber,
    required this.brand,
    required this.dimension,
    required this.acquisitionCost,
    required this.status,
    required this.recommendedPressurePsi,
    required this.currentPressurePsi,
    required this.pressureMeasuredAt,
    required this.createdAt,
  });

  factory Tire.fromJson(Json j) => Tire(
        id: j['id'] as int,
        fireNumber: j['fireNumber'] as String,
        brand: j['brand'] as String,
        dimension: TireDimension.fromJson(j['dimension'] as Json),
        acquisitionCost: _d(j['acquisitionCost']),
        status: _enum(TireStatus.values, j['status']),
        recommendedPressurePsi: _d(j['recommendedPressurePsi']),
        currentPressurePsi: _dn(j['currentPressurePsi']),
        pressureMeasuredAt: _dtn(j['pressureMeasuredAt']),
        createdAt: _dt(j['createdAt']),
      );

  final int id;
  final String fireNumber;
  final String brand;
  final TireDimension dimension;
  final double acquisitionCost;
  final TireStatus status;
  final double recommendedPressurePsi;
  final double? currentPressurePsi;
  final DateTime? pressureMeasuredAt;
  final DateTime createdAt;
}

class TireMounting {
  const TireMounting({required this.vehicleId, required this.vehiclePlate, required this.positionCode, required this.mountedAt, required this.unmountedAt});

  factory TireMounting.fromJson(Json j) => TireMounting(
        vehicleId: j['vehicleId'] as int,
        vehiclePlate: j['vehiclePlate'] as String,
        positionCode: j['positionCode'] as String,
        mountedAt: _dt(j['mountedAt']),
        unmountedAt: _dtn(j['unmountedAt']),
      );

  final int vehicleId;
  final String vehiclePlate;
  final String positionCode;
  final DateTime mountedAt;
  final DateTime? unmountedAt;
}

class TireDetails {
  const TireDetails({required this.tire, required this.currentMounting, required this.history});

  factory TireDetails.fromJson(Json j) => TireDetails(
        tire: Tire.fromJson(j['tire'] as Json),
        currentMounting: j['currentMounting'] == null ? null : TireMounting.fromJson(j['currentMounting'] as Json),
        history: _list(j['history'], TireMounting.fromJson),
      );

  final Tire tire;
  final TireMounting? currentMounting;
  final List<TireMounting> history;
}

class TirePayload {
  const TirePayload({
    this.fireNumber,
    required this.brand,
    required this.width,
    required this.aspectRatio,
    required this.rim,
    required this.acquisitionCost,
    required this.recommendedPressurePsi,
    this.currentPressurePsi,
  });

  final String? fireNumber;
  final String brand;
  final int width;
  final int aspectRatio;
  final double rim;
  final double acquisitionCost;
  final double recommendedPressurePsi;
  final double? currentPressurePsi;

  Json toJson() => {
        'fireNumber': ?fireNumber,
        'brand': brand,
        'width': width,
        'aspectRatio': aspectRatio,
        'rim': rim,
        'acquisitionCost': acquisitionCost,
        'recommendedPressurePsi': recommendedPressurePsi,
        'currentPressurePsi': ?currentPressurePsi,
      };
}

// ---------- Cadastros de apoio ----------

class Product {
  const Product({required this.id, required this.name, required this.unit, required this.unitCost, required this.stockQuantity});

  factory Product.fromJson(Json j) => Product(
        id: j['id'] as int,
        name: j['name'] as String,
        unit: _enum(MeasurementUnit.values, j['unit']),
        unitCost: _d(j['unitCost']),
        stockQuantity: _d(j['stockQuantity']),
      );

  final int id;
  final String name;
  final MeasurementUnit unit;
  final double unitCost;
  final double stockQuantity;
}

class ServiceType {
  const ServiceType({required this.id, required this.name});

  factory ServiceType.fromJson(Json j) => ServiceType(id: j['id'] as int, name: j['name'] as String);

  final int id;
  final String name;
}

class Supplier {
  const Supplier({required this.id, required this.name, required this.cnpj});

  factory Supplier.fromJson(Json j) => Supplier(id: j['id'] as int, name: j['name'] as String, cnpj: j['cnpj'] as String);

  final int id;
  final String name;
  final String cnpj;
}

class Collaborator {
  const Collaborator({required this.id, required this.name, required this.role});

  factory Collaborator.fromJson(Json j) =>
      Collaborator(id: j['id'] as int, name: j['name'] as String, role: _enum(CollaboratorRole.values, j['role']));

  final int id;
  final String name;
  final CollaboratorRole role;
}

// ---------- Ordens de serviço ----------

class Costs {
  const Costs({required this.products, required this.services, required this.labor, required this.total});

  factory Costs.fromJson(Json j) =>
      Costs(products: _d(j['products']), services: _d(j['services']), labor: _d(j['labor']), total: _d(j['total']));

  final double products;
  final double services;
  final double labor;
  final double total;
}

class VehicleRef {
  const VehicleRef({required this.id, required this.plate, required this.brand, required this.model, required this.type});

  factory VehicleRef.fromJson(Json j) => VehicleRef(
        id: j['id'] as int,
        plate: j['plate'] as String,
        brand: j['brand'] as String,
        model: j['model'] as String,
        type: j['type'] as String,
      );

  final int id;
  final String plate;
  final String brand;
  final String model;
  final String type;
}

class PerformedService {
  const PerformedService({required this.id, required this.serviceTypeName, required this.description, required this.cost});

  factory PerformedService.fromJson(Json j) => PerformedService(
        id: j['id'] as int,
        serviceTypeName: j['serviceTypeName'] as String,
        description: j['description'] as String?,
        cost: _d(j['cost']),
      );

  final int id;
  final String serviceTypeName;
  final String? description;
  final double cost;
}

class UsedProduct {
  const UsedProduct({required this.id, required this.productName, required this.quantity, required this.unitCost, required this.totalCost});

  factory UsedProduct.fromJson(Json j) => UsedProduct(
        id: j['id'] as int,
        productName: j['productName'] as String,
        quantity: _d(j['quantity']),
        unitCost: _d(j['unitCost']),
        totalCost: _d(j['totalCost']),
      );

  final int id;
  final String productName;
  final double quantity;
  final double unitCost;
  final double totalCost;
}

class ServiceOrderItem {
  const ServiceOrderItem({
    required this.id,
    required this.description,
    required this.priority,
    required this.status,
    required this.laborCost,
    required this.resolutionNotes,
    required this.resolvedAt,
    required this.services,
    required this.products,
    required this.costs,
  });

  factory ServiceOrderItem.fromJson(Json j) => ServiceOrderItem(
        id: j['id'] as int,
        description: j['description'] as String,
        priority: _enum(Priority.values, j['priority']),
        status: _enum(ItemStatus.values, j['status']),
        laborCost: _d(j['laborCost']),
        resolutionNotes: j['resolutionNotes'] as String?,
        resolvedAt: _dtn(j['resolvedAt']),
        services: _list(j['services'], PerformedService.fromJson),
        products: _list(j['products'], UsedProduct.fromJson),
        costs: Costs.fromJson(j['costs'] as Json),
      );

  final int id;
  final String description;
  final Priority priority;
  final ItemStatus status;
  final double laborCost;
  final String? resolutionNotes;
  final DateTime? resolvedAt;
  final List<PerformedService> services;
  final List<UsedProduct> products;
  final Costs costs;
}

class Attachment {
  const Attachment({required this.id, required this.itemId, required this.fileName, required this.contentType, required this.sizeBytes, required this.uploadedAt});

  factory Attachment.fromJson(Json j) => Attachment(
        id: j['id'] as int,
        itemId: j['itemId'] as int?,
        fileName: j['fileName'] as String,
        contentType: j['contentType'] as String,
        sizeBytes: j['sizeBytes'] as int,
        uploadedAt: _dt(j['uploadedAt']),
      );

  final int id;
  final int? itemId;
  final String fileName;
  final String contentType;
  final int sizeBytes;
  final DateTime uploadedAt;
}

class ServiceOrderSummary {
  const ServiceOrderSummary({
    required this.id,
    required this.status,
    required this.executionType,
    required this.vehicle,
    required this.collaborator,
    required this.supplier,
    required this.openedOdometerKm,
    required this.openedAt,
    required this.closedAt,
    required this.itemsTotal,
    required this.itemsPending,
    required this.costs,
  });

  factory ServiceOrderSummary.fromJson(Json j) => ServiceOrderSummary(
        id: j['id'] as int,
        status: _enum(ServiceOrderStatus.values, j['status']),
        executionType: _enum(ExecutionType.values, j['executionType']),
        vehicle: VehicleRef.fromJson(j['vehicle'] as Json),
        collaborator: j['collaborator'] == null ? null : Collaborator.fromJson(j['collaborator'] as Json),
        supplier: j['supplier'] == null ? null : Supplier.fromJson(j['supplier'] as Json),
        openedOdometerKm: j['openedOdometerKm'] as int,
        openedAt: _dt(j['openedAt']),
        closedAt: _dtn(j['closedAt']),
        itemsTotal: j['itemsTotal'] as int,
        itemsPending: j['itemsPending'] as int,
        costs: Costs.fromJson(j['costs'] as Json),
      );

  final int id;
  final ServiceOrderStatus status;
  final ExecutionType executionType;
  final VehicleRef vehicle;
  final Collaborator? collaborator;
  final Supplier? supplier;
  final int openedOdometerKm;
  final DateTime openedAt;
  final DateTime? closedAt;
  final int itemsTotal;
  final int itemsPending;
  final Costs costs;
}

class ServiceOrderDetails {
  const ServiceOrderDetails({
    required this.id,
    required this.status,
    required this.executionType,
    required this.description,
    required this.vehicle,
    required this.collaborator,
    required this.supplier,
    required this.openedOdometerKm,
    required this.openedAt,
    required this.closedAt,
    required this.items,
    required this.costs,
    required this.attachments,
  });

  factory ServiceOrderDetails.fromJson(Json j) => ServiceOrderDetails(
        id: j['id'] as int,
        status: _enum(ServiceOrderStatus.values, j['status']),
        executionType: _enum(ExecutionType.values, j['executionType']),
        description: j['description'] as String?,
        vehicle: VehicleRef.fromJson(j['vehicle'] as Json),
        collaborator: j['collaborator'] == null ? null : Collaborator.fromJson(j['collaborator'] as Json),
        supplier: j['supplier'] == null ? null : Supplier.fromJson(j['supplier'] as Json),
        openedOdometerKm: j['openedOdometerKm'] as int,
        openedAt: _dt(j['openedAt']),
        closedAt: _dtn(j['closedAt']),
        items: _list(j['items'], ServiceOrderItem.fromJson),
        costs: Costs.fromJson(j['costs'] as Json),
        attachments: _list(j['attachments'], Attachment.fromJson),
      );

  final int id;
  final ServiceOrderStatus status;
  final ExecutionType executionType;
  final String? description;
  final VehicleRef vehicle;
  final Collaborator? collaborator;
  final Supplier? supplier;
  final int openedOdometerKm;
  final DateTime openedAt;
  final DateTime? closedAt;
  final List<ServiceOrderItem> items;
  final Costs costs;
  final List<Attachment> attachments;

  bool get isOpen => status == ServiceOrderStatus.open;
}
