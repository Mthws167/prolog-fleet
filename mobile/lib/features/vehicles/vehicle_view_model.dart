import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models.dart';
import '../../core/providers.dart';
import '../../core/session.dart';

/// ViewModel das ações de veículo: chama a API e invalida as consultas afetadas
/// (o equivalente às mutações + invalidateQueries do client React).
final vehicleViewModelProvider = Provider<VehicleViewModel>(VehicleViewModel.new);

class VehicleViewModel {
  VehicleViewModel(this._ref);

  final Ref _ref;

  Future<VehicleDetails> save({int? id, required VehiclePayload payload}) async {
    final api = _ref.read(apiProvider);
    final saved = id == null ? await api.createVehicle(payload) : await api.updateVehicle(id, payload);
    _ref.invalidate(vehiclesProvider);
    _ref.invalidate(vehicleProvider(saved.id));
    return saved;
  }

  Future<VehicleDetails> mount(int vehicleId, int tireId, String positionCode) =>
      _afterDiagramChange(vehicleId, _ref.read(apiProvider).mountTire(vehicleId, tireId, positionCode));

  Future<VehicleDetails> unmount(int vehicleId, int tireId, TireStatus destination) =>
      _afterDiagramChange(vehicleId, _ref.read(apiProvider).unmountTire(vehicleId, tireId, destination));

  Future<VehicleDetails> replace(int vehicleId, int tireId, int newTireId, TireStatus destination) =>
      _afterDiagramChange(vehicleId, _ref.read(apiProvider).replaceTire(vehicleId, tireId, newTireId, destination));

  Future<VehiclePhoto> uploadPhoto(int vehicleId, Uint8List bytes, String fileName) async {
    final photo = await _ref.read(apiProvider).uploadPhoto(vehicleId, bytes, fileName);
    _ref.invalidate(vehicleProvider(vehicleId));
    return photo;
  }

  Future<VehicleDetails> _afterDiagramChange(int vehicleId, Future<VehicleDetails> call) async {
    final updated = await call;
    _ref.invalidate(vehicleProvider(vehicleId));
    _ref.invalidate(tiresProvider);
    _ref.invalidate(tireProvider);
    return updated;
  }
}

/// Fotos do veículo são protegidas por token: baixadas pela API e mostradas da memória.
final vehiclePhotoProvider = FutureProvider.autoDispose.family<Uint8List, ({int vehicleId, int photoId})>(
  (ref, p) => ref.watch(apiProvider).photoContent(p.vehicleId, p.photoId),
);
