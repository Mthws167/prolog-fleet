import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'models.dart';

/// Remove filtros vazios antes de montar a query string.
Map<String, dynamic> cleanParams(Map<String, Object?> params) =>
    {for (final e in params.entries) if (e.value != null && e.value != '') e.key: e.value is Enum ? (e.value! as Enum).apiName : e.value};

/// Parâmetros de listagem compartilhados (paginação e ordenação no formato `campo,direção`).
class ListQuery {
  const ListQuery({this.page = 0, this.size = 20, this.order});

  final int page;
  final int size;
  final String? order;

  Map<String, Object?> get params {
    final parts = order?.split(',');
    return {'page': page, 'size': size, 'sort': parts?.first, 'direction': parts != null && parts.length > 1 ? parts[1] : null};
  }
}

/// Um método por endpoint da API, como em web/src/api/endpoints.ts.
class FleetApi {
  FleetApi(this._dio);

  final Dio _dio;

  Future<T> _get<T>(String path, T Function(dynamic) parse, [Map<String, Object?> params = const {}]) async =>
      parse((await _dio.get<dynamic>(path, queryParameters: cleanParams(params))).data);

  Future<T> _send<T>(String method, String path, T Function(dynamic) parse, {Object? body, Map<String, Object?> params = const {}}) async =>
      parse((await _dio.request<dynamic>(path, data: body, queryParameters: cleanParams(params), options: Options(method: method))).data);

  Future<Uint8List> _bytes(String path) async =>
      Uint8List.fromList((await _dio.get<List<int>>(path, options: Options(responseType: ResponseType.bytes))).data!);

  static PageResult<T> Function(dynamic) _page<T>(T Function(Json) item) => (d) => PageResult.fromJson(d as Json, item);

  // ---------- Autenticação ----------
  Future<LoginResponse> login(String username, String password) =>
      _send('POST', '/auth/login', (d) => LoginResponse.fromJson(d as Json), body: {'username': username, 'password': password});

  Future<User> me() => _get('/auth/me', (d) => User.fromJson(d as Json));

  // ---------- Veículos ----------
  Future<List<VehicleType>> vehicleTypes() =>
      _get('/vehicle-types', (d) => [for (final t in d as List<dynamic>) VehicleType.fromJson(t as Json)]);

  Future<PageResult<VehicleSummary>> vehicles({String? search, VehicleStatus? status, int? typeId, ListQuery query = const ListQuery()}) =>
      _get('/vehicles', _page(VehicleSummary.fromJson), {'search': search, 'status': status, 'typeId': typeId, ...query.params});

  Future<VehicleDetails> vehicle(int id) => _get('/vehicles/$id', (d) => VehicleDetails.fromJson(d as Json));

  Future<VehicleDetails> createVehicle(VehiclePayload payload) =>
      _send('POST', '/vehicles', (d) => VehicleDetails.fromJson(d as Json), body: payload.toJson());

  Future<VehicleDetails> updateVehicle(int id, VehiclePayload payload) =>
      _send('PUT', '/vehicles/$id', (d) => VehicleDetails.fromJson(d as Json), body: payload.toJson());

  Future<VehicleDetails> mountTire(int vehicleId, int tireId, String positionCode) => _send(
        'POST',
        '/vehicles/$vehicleId/tires',
        (d) => VehicleDetails.fromJson(d as Json),
        body: {'tireId': tireId, 'positionCode': positionCode},
      );

  Future<VehicleDetails> unmountTire(int vehicleId, int tireId, TireStatus destination) => _send(
        'DELETE',
        '/vehicles/$vehicleId/tires/$tireId',
        (d) => VehicleDetails.fromJson(d as Json),
        params: {'destination': destination},
      );

  Future<VehicleDetails> replaceTire(int vehicleId, int tireId, int newTireId, TireStatus destination) => _send(
        'POST',
        '/vehicles/$vehicleId/tires/$tireId/replacement',
        (d) => VehicleDetails.fromJson(d as Json),
        body: {'newTireId': newTireId, 'destination': destination.apiName},
      );

  Future<VehiclePhoto> uploadPhoto(int vehicleId, Uint8List bytes, String fileName) => _send(
        'POST',
        '/vehicles/$vehicleId/photos',
        (d) => VehiclePhoto.fromJson(d as Json),
        body: FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: fileName)}),
      );

  Future<Uint8List> photoContent(int vehicleId, int photoId) => _bytes('/vehicles/$vehicleId/photos/$photoId/content');

  // ---------- Pneus ----------
  Future<PageResult<Tire>> tires({
    String? search,
    TireStatus? status,
    int? width,
    int? aspectRatio,
    double? rim,
    ListQuery query = const ListQuery(),
  }) =>
      _get('/tires', _page(Tire.fromJson), {
        'search': search,
        'status': status,
        'width': width,
        'aspectRatio': aspectRatio,
        'rim': rim,
        ...query.params,
      });

  Future<TireDetails> tire(int id) => _get('/tires/$id', (d) => TireDetails.fromJson(d as Json));

  Future<TireDetails> createTire(TirePayload payload) => _send('POST', '/tires', (d) => TireDetails.fromJson(d as Json), body: payload.toJson());

  Future<TireDetails> updateTire(int id, TirePayload payload) =>
      _send('PUT', '/tires/$id', (d) => TireDetails.fromJson(d as Json), body: payload.toJson());

  Future<TireDetails> registerPressure(int id, double pressurePsi) =>
      _send('PATCH', '/tires/$id/pressure', (d) => TireDetails.fromJson(d as Json), body: {'pressurePsi': pressurePsi});

  Future<TireDetails> changeTireStatus(int id, TireStatus status) =>
      _send('PATCH', '/tires/$id/status', (d) => TireDetails.fromJson(d as Json), body: {'status': status.apiName});

  // ---------- Cadastros de apoio ----------
  Future<PageResult<Product>> products({String? search, ListQuery query = const ListQuery()}) =>
      _get('/products', _page(Product.fromJson), {'search': search, ...query.params});

  Future<Product> createProduct({required String name, required MeasurementUnit unit, required double unitCost, required double stockQuantity}) =>
      _send('POST', '/products', (d) => Product.fromJson(d as Json),
          body: {'name': name, 'unit': unit.apiName, 'unitCost': unitCost, 'stockQuantity': stockQuantity});

  Future<List<ServiceType>> serviceTypes() =>
      _get('/service-types', (d) => [for (final t in d as List<dynamic>) ServiceType.fromJson(t as Json)]);

  Future<PageResult<Supplier>> suppliers({String? search, ListQuery query = const ListQuery()}) =>
      _get('/suppliers', _page(Supplier.fromJson), {'search': search, ...query.params});

  Future<Supplier> createSupplier({required String name, required String cnpj}) =>
      _send('POST', '/suppliers', (d) => Supplier.fromJson(d as Json), body: {'name': name, 'cnpj': cnpj});

  Future<PageResult<Collaborator>> collaborators({String? search, CollaboratorRole? role, ListQuery query = const ListQuery()}) =>
      _get('/collaborators', _page(Collaborator.fromJson), {'search': search, 'role': role, ...query.params});

  Future<Collaborator> createCollaborator({required String name, required CollaboratorRole role}) =>
      _send('POST', '/collaborators', (d) => Collaborator.fromJson(d as Json), body: {'name': name, 'role': role.apiName});

  // ---------- Ordens de serviço ----------
  Future<PageResult<ServiceOrderSummary>> serviceOrders({
    ServiceOrderStatus? status,
    int? vehicleId,
    ExecutionType? executionType,
    ListQuery query = const ListQuery(),
  }) =>
      _get('/service-orders', _page(ServiceOrderSummary.fromJson),
          {'status': status, 'vehicleId': vehicleId, 'executionType': executionType, ...query.params});

  Future<ServiceOrderDetails> serviceOrder(int id) => _get('/service-orders/$id', (d) => ServiceOrderDetails.fromJson(d as Json));

  Future<ServiceOrderDetails> openServiceOrder({
    required int vehicleId,
    required int odometerKm,
    required ExecutionType executionType,
    int? collaboratorId,
    int? supplierId,
    String? description,
    required List<({String description, Priority priority})> items,
  }) =>
      _send('POST', '/service-orders', (d) => ServiceOrderDetails.fromJson(d as Json), body: {
        'vehicleId': vehicleId,
        'odometerKm': odometerKm,
        'executionType': executionType.apiName,
        'collaboratorId': ?collaboratorId,
        'supplierId': ?supplierId,
        if (description != null && description.isNotEmpty) 'description': description,
        'items': [for (final i in items) {'description': i.description, 'priority': i.priority.apiName}],
      });

  Future<ServiceOrderDetails> addItem(int orderId, {required String description, required Priority priority}) => _send(
        'POST',
        '/service-orders/$orderId/items',
        (d) => ServiceOrderDetails.fromJson(d as Json),
        body: {'description': description, 'priority': priority.apiName},
      );

  Future<ServiceOrderDetails> resolveItem(
    int orderId,
    int itemId, {
    required List<({int serviceTypeId, String? description, double cost})> services,
    required List<({int productId, double quantity})> products,
    required double laborCost,
    String? notes,
  }) =>
      _send('POST', '/service-orders/$orderId/items/$itemId/resolution', (d) => ServiceOrderDetails.fromJson(d as Json), body: {
        'services': [
          for (final s in services)
            {'serviceTypeId': s.serviceTypeId, if (s.description != null && s.description!.isNotEmpty) 'description': s.description, 'cost': s.cost},
        ],
        'products': [for (final p in products) {'productId': p.productId, 'quantity': p.quantity}],
        'laborCost': laborCost,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      });

  Future<Attachment> uploadAttachment(int orderId, Uint8List bytes, String fileName, {int? itemId}) => _send(
        'POST',
        '/service-orders/$orderId/attachments',
        (d) => Attachment.fromJson(d as Json),
        body: FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: fileName)}),
        params: {'itemId': itemId},
      );

  Future<Uint8List> attachmentContent(int orderId, int attachmentId) => _bytes('/service-orders/$orderId/attachments/$attachmentId/content');
}
