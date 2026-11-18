import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// API em memória para os testes de widget (papel do MSW no client React): as telas rodam como se
/// houvesse uma API real, com as mesmas regras que os testes precisam observar.
class FakeApi implements HttpClientAdapter {
  FakeApi() {
    reset();
  }

  late List<Map<String, dynamic>> tires;
  late List<Map<String, dynamic>> vehicles;
  late List<Map<String, dynamic>> orders;
  final List<String> calls = [];

  /// Atrasos artificiais por caminho (ex.: tipos de veículo chegando depois do veículo).
  final Map<String, Duration> delays = {};

  static const dim295 = {'width': 295, 'aspectRatio': 80, 'rim': 22.5, 'label': '295/80 R22.5'};
  static const dim275 = {'width': 275, 'aspectRatio': 80, 'rim': 22.5, 'label': '275/80 R22.5'};

  static List<Map<String, dynamic>> truckPositions() => [
        _pos(1, '111', 1, 'FRONT', 'LEFT', 1),
        _pos(2, '121', 1, 'FRONT', 'RIGHT', 1),
        _pos(3, '211', 2, 'REAR', 'LEFT', 1),
        _pos(4, '212', 2, 'REAR', 'LEFT', 2),
        _pos(5, '221', 2, 'REAR', 'RIGHT', 1),
        _pos(6, '222', 2, 'REAR', 'RIGHT', 2),
      ];

  static Map<String, dynamic> _pos(int id, String code, int axle, String axleType, String side, int index) =>
      {'id': id, 'code': code, 'axle': axle, 'axleType': axleType, 'side': side, 'index': index};

  static Map<String, dynamic> tire(int id, String fire, {String status = 'AVAILABLE', Map<String, Object> dimension = dim295}) => {
        'id': id,
        'fireNumber': fire,
        'brand': 'Michelin',
        'dimension': dimension,
        'acquisitionCost': 2890.0,
        'status': status,
        'recommendedPressurePsi': 110.0,
        'currentPressurePsi': status == 'IN_USE' ? 108.0 : null,
        'pressureMeasuredAt': null,
        'createdAt': '2026-11-01T10:00:00Z',
      };

  void reset() {
    tires = [tire(10, 'PN0001', status: 'IN_USE'), tire(11, 'PN0002'), tire(12, 'PN0003'), tire(13, 'PN0004', dimension: dim275)];
    vehicles = [
      {
        'id': 1,
        'plate': 'ABC1D23',
        'brand': 'Volkswagen',
        'model': 'VW 13.190',
        'type': {'id': 1, 'name': 'Toco'},
        'manufactureYear': 2022,
        'modelYear': 2023,
        'odometerKm': 120000,
        'status': 'ACTIVE',
        'createdAt': '2026-10-01T10:00:00Z',
        'mountedTires': 1,
        'photos': <Object>[],
        'positions': [
          for (final p in truckPositions())
            {'position': p, 'tire': p['code'] == '111' ? tires[0] : null, 'mountedAt': p['code'] == '111' ? '2026-10-02T10:00:00Z' : null},
        ],
      },
    ];
    orders = [
      {
        'id': 7,
        'status': 'OPEN',
        'executionType': 'INTERNAL',
        'description': null,
        'vehicle': {'id': 1, 'plate': 'ABC1D23', 'brand': 'Volkswagen', 'model': 'VW 13.190', 'type': 'Toco'},
        'collaborator': {'id': 1, 'name': 'Carlos Mendes', 'role': 'MECHANIC'},
        'supplier': null,
        'openedOdometerKm': 120000,
        'openedAt': '2026-11-10T10:00:00Z',
        'closedAt': null,
        'items': [_item(70, 'Farol queimado'), _item(71, 'Freio chiando')],
        'costs': _costs(0, 0, 0),
        'attachments': <Object>[],
      },
    ];
    calls.clear();
    delays.clear();
  }

  static Map<String, dynamic> _costs(double products, double services, double labor) =>
      {'products': products, 'services': services, 'labor': labor, 'total': products + services + labor};

  static Map<String, dynamic> _item(int id, String description) => {
        'id': id,
        'description': description,
        'priority': 'MEDIUM',
        'status': 'PENDING',
        'laborCost': 0,
        'resolutionNotes': null,
        'createdAt': '2026-11-10T10:00:00Z',
        'resolvedAt': null,
        'services': <Object>[],
        'products': <Object>[],
        'costs': _costs(0, 0, 0),
      };

  static const product = {'id': 5, 'name': 'Lâmpada H7', 'unit': 'UNIT', 'unitCost': 35.5, 'stockQuantity': 3.0};

  Map<String, dynamic> _page(List<Object?> items) =>
      {'content': items, 'page': 0, 'size': 20, 'totalElements': items.length, 'totalPages': items.isEmpty ? 0 : 1};

  ResponseBody _json(Object? body, [int status = 200]) =>
      ResponseBody.fromString(jsonEncode(body), status, headers: {Headers.contentTypeHeader: [Headers.jsonContentType]});

  ResponseBody _problem(int status, String code, String detail) => _json({'status': status, 'code': code, 'detail': detail}, status);

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final path = options.uri.path.replaceFirst('/api/v1', '');
    final q = options.uri.queryParameters;
    final method = options.method;
    calls.add('$method $path');
    final delay = delays[path];
    if (delay != null) await Future<void>.delayed(delay);
    final body = options.data is Map ? (options.data as Map).cast<String, dynamic>() : const <String, dynamic>{};
    final authorized = options.headers['Authorization'] == 'Bearer token-123';
    if (path != '/auth/login' && !authorized) return _problem(401, 'UNAUTHORIZED', 'Token ausente');

    Map<String, dynamic>? vehicleById(String id) => vehicles.where((v) => v['id'] == int.parse(id)).firstOrNull;
    final segments = path.split('/').where((s) => s.isNotEmpty).toList();

    switch ((method, segments)) {
      case ('POST', ['auth', 'login']):
        if (body['username'] == 'admin' && body['password'] == 'Senha@123') {
          return _json({
            'accessToken': 'token-123',
            'tokenType': 'Bearer',
            'expiresAt': DateTime.now().add(const Duration(hours: 8)).toUtc().toIso8601String(),
            'user': {'id': 1, 'username': 'admin', 'name': 'Administrador', 'role': 'ADMIN'},
          });
        }
        return _problem(401, 'INVALID_CREDENTIALS', 'Usuário ou senha inválidos');
      case ('GET', ['vehicle-types']):
        return _json([
          {'id': 1, 'name': 'Toco', 'positions': truckPositions()},
          {'id': 2, 'name': 'Van', 'positions': truckPositions().sublist(0, 2)},
        ]);
      case ('GET', ['vehicles']):
        final search = q['search']?.toLowerCase();
        final status = q['status'];
        return _json(_page([
          for (final v in vehicles)
            if ((search == null || '${v['plate']} ${v['brand']} ${v['model']}'.toLowerCase().contains(search)) && (status == null || v['status'] == status)) v,
        ]));
      case ('GET', ['vehicles', final id]):
        final v = vehicleById(id);
        return v == null ? _problem(404, 'VEHICLE_NOT_FOUND', 'Veículo $id não encontrado') : _json(v);
      case ('PUT', ['vehicles', final id]):
        final v = vehicleById(id)!..addAll(body);
        return _json(v);
      case ('POST', ['vehicles', final id, 'tires']):
        final v = vehicleById(id)!;
        final slot = (v['positions'] as List).cast<Map<String, dynamic>>().firstWhere((s) => (s['position'] as Map)['code'] == body['positionCode']);
        if (slot['tire'] != null) return _problem(409, 'POSITION_OCCUPIED', 'A posição já possui um pneu aplicado');
        final t = tires.firstWhere((t) => t['id'] == body['tireId'])..['status'] = 'IN_USE';
        slot['tire'] = t;
        slot['mountedAt'] = DateTime.now().toUtc().toIso8601String();
        v['mountedTires'] = (v['mountedTires'] as int) + 1;
        return _json(v, 201);
      case ('DELETE', ['vehicles', final id, 'tires', final tireId]):
        final v = vehicleById(id)!;
        final slots = (v['positions'] as List).cast<Map<String, dynamic>>();
        final slot = slots.firstWhere((s) => (s['tire'] as Map?)?['id'] == int.parse(tireId));
        final pos = slot['position'] as Map;
        final onAxle = slots.where((s) => s['tire'] != null && (s['position'] as Map)['axle'] == pos['axle']);
        final left = onAxle.where((s) => (s['position'] as Map)['side'] == 'LEFT').length;
        final right = onAxle.length - left;
        final after = pos['side'] == 'LEFT' ? (left - 1 - right).abs() : (left - (right - 1)).abs();
        if (after > (left - right).abs()) return _problem(422, 'AXLE_UNBALANCED', 'Os dois lados do eixo precisam ter a mesma quantidade de pneus');
        (slot['tire'] as Map)['status'] = q['destination'] ?? 'AVAILABLE';
        slot['tire'] = null;
        slot['mountedAt'] = null;
        v['mountedTires'] = (v['mountedTires'] as int) - 1;
        return _json(v);
      case ('POST', ['vehicles', final id, 'tires', final tireId, 'replacement']):
        final v = vehicleById(id)!;
        final slot = (v['positions'] as List).cast<Map<String, dynamic>>().firstWhere((s) => (s['tire'] as Map?)?['id'] == int.parse(tireId));
        (slot['tire'] as Map)['status'] = body['destination'] ?? 'AVAILABLE';
        final replacement = tires.firstWhere((t) => t['id'] == body['newTireId'])..['status'] = 'IN_USE';
        slot['tire'] = replacement;
        return _json(v);
      case ('GET', ['tires']):
        final search = q['search']?.toLowerCase() ?? '';
        return _json(_page([
          for (final t in tires)
            if ((q['status'] == null || t['status'] == q['status']) &&
                (q['width'] == null || (t['dimension'] as Map)['width'] == int.parse(q['width']!)) &&
                (t['fireNumber'] as String).toLowerCase().contains(search))
              t,
        ]));
      case ('GET', ['tires', final id]):
        final t = tires.where((t) => t['id'] == int.parse(id)).firstOrNull;
        return t == null ? _problem(404, 'TIRE_NOT_FOUND', 'Pneu $id não encontrado') : _json({'tire': t, 'currentMounting': null, 'history': <Object>[]});
      case ('GET', ['service-orders']):
        return _json(_page([for (final o in orders) if (q['status'] == null || o['status'] == q['status']) _summary(o)]));
      case ('GET', ['service-orders', final id]):
        final o = orders.where((o) => o['id'] == int.parse(id)).firstOrNull;
        return o == null ? _problem(404, 'SERVICE_ORDER_NOT_FOUND', 'Ordem de serviço $id não encontrada') : _json(o);
      case ('POST', ['service-orders', final id, 'items', final itemId, 'resolution']):
        final o = orders.firstWhere((o) => o['id'] == int.parse(id));
        final item = (o['items'] as List).cast<Map<String, dynamic>>().firstWhere((i) => i['id'] == int.parse(itemId));
        final labor = (body['laborCost'] as num).toDouble();
        final products = [
          for (final p in (body['products'] as List).cast<Map<String, dynamic>>())
            {'id': 1, 'productId': p['productId'], 'productName': product['name'], 'quantity': p['quantity'], 'unitCost': 35.5, 'totalCost': (p['quantity'] as num) * 35.5},
        ];
        final productCost = products.fold<double>(0, (s, p) => s + (p['totalCost'] as num));
        item
          ..['status'] = 'RESOLVED'
          ..['laborCost'] = labor
          ..['resolvedAt'] = DateTime.now().toUtc().toIso8601String()
          ..['products'] = products
          ..['costs'] = _costs(productCost, 0, labor);
        final items = (o['items'] as List).cast<Map<String, dynamic>>();
        if (items.every((i) => i['status'] == 'RESOLVED')) {
          o['status'] = 'CLOSED';
          o['closedAt'] = DateTime.now().toUtc().toIso8601String();
        }
        double sum(String k) => items.fold<double>(0, (s, i) => s + ((i['costs'] as Map)[k] as num));
        o['costs'] = _costs(sum('products'), sum('services'), sum('labor'));
        return _json(o);
      case ('GET', ['service-types']):
        return _json([
          {'id': 1, 'name': 'Troca de óleo'},
        ]);
      case ('GET', ['products']):
        return _json(_page([product]));
      case ('GET', ['suppliers']):
        return _json(_page(<Object>[]));
      case ('POST', ['suppliers']):
        return _json({'id': 9, 'name': body['name'], 'cnpj': body['cnpj']}, 201);
      case ('GET', ['collaborators']):
        return _json(_page([
          {'id': 1, 'name': 'Carlos Mendes', 'role': 'MECHANIC'},
        ]));
    }
    return _problem(404, 'NOT_FOUND', 'Rota não simulada: $method $path');
  }

  Map<String, dynamic> _summary(Map<String, dynamic> o) {
    final items = (o['items'] as List).cast<Map<String, dynamic>>();
    return {
      ...o,
      'itemsTotal': items.length,
      'itemsPending': items.where((i) => i['status'] == 'PENDING').length,
    }..remove('items');
  }

  @override
  void close({bool force = false}) {}
}
