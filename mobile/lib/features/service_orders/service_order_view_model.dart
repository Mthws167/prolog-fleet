import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models.dart';
import '../../core/providers.dart';
import '../../core/session.dart';

/// ViewModel das ações de OS: chama a API e invalida as consultas afetadas
/// (abrir OS muda a km do veículo; resolver item baixa o estoque dos produtos).
final serviceOrderViewModelProvider = Provider<ServiceOrderViewModel>(ServiceOrderViewModel.new);

class ServiceOrderViewModel {
  ServiceOrderViewModel(this._ref);

  final Ref _ref;

  Future<ServiceOrderDetails> open({
    required int vehicleId,
    required int odometerKm,
    required ExecutionType executionType,
    int? collaboratorId,
    int? supplierId,
    String? description,
    required List<({String description, Priority priority})> items,
  }) async {
    final order = await _ref.read(apiProvider).openServiceOrder(
          vehicleId: vehicleId,
          odometerKm: odometerKm,
          executionType: executionType,
          collaboratorId: collaboratorId,
          supplierId: supplierId,
          description: description,
          items: items,
        );
    _ref.invalidate(serviceOrdersProvider);
    _ref.invalidate(vehiclesProvider);
    _ref.invalidate(vehicleProvider(vehicleId));
    return order;
  }

  Future<ServiceOrderDetails> addItem(int orderId, String description, Priority priority) =>
      _after(orderId, _ref.read(apiProvider).addItem(orderId, description: description, priority: priority));

  Future<ServiceOrderDetails> resolveItem(
    int orderId,
    int itemId, {
    required List<({int serviceTypeId, String? description, double cost})> services,
    required List<({int productId, double quantity})> products,
    required double laborCost,
    String? notes,
  }) async {
    final updated = await _after(
      orderId,
      _ref.read(apiProvider).resolveItem(orderId, itemId, services: services, products: products, laborCost: laborCost, notes: notes),
    );
    _ref.invalidate(productsProvider);
    return updated;
  }

  Future<Attachment> upload(int orderId, Uint8List bytes, String fileName, {int? itemId}) async {
    final attachment = await _ref.read(apiProvider).uploadAttachment(orderId, bytes, fileName, itemId: itemId);
    _ref.invalidate(serviceOrderProvider(orderId));
    return attachment;
  }

  Future<Uint8List> download(int orderId, int attachmentId) => _ref.read(apiProvider).attachmentContent(orderId, attachmentId);

  Future<ServiceOrderDetails> _after(int orderId, Future<ServiceOrderDetails> call) async {
    final updated = await call;
    _ref.invalidate(serviceOrderProvider(orderId));
    _ref.invalidate(serviceOrdersProvider);
    return updated;
  }
}
