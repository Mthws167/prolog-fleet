import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/models.dart';
import '../../core/providers.dart';
import '../../core/session.dart';

/// ViewModel das ações de pneu: chama a API e invalida as consultas afetadas.
final tireViewModelProvider = Provider<TireViewModel>(TireViewModel.new);

class TireViewModel {
  TireViewModel(this._ref);

  final Ref _ref;

  Future<TireDetails> save({int? id, required TirePayload payload}) async {
    final api = _ref.read(apiProvider);
    final saved = id == null ? await api.createTire(payload) : await api.updateTire(id, payload);
    _refresh(saved.tire.id);
    return saved;
  }

  Future<TireDetails> registerPressure(int id, double psi) async {
    final updated = await _ref.read(apiProvider).registerPressure(id, psi);
    _refresh(id);
    // A pressão aparece no diagrama do veículo onde o pneu está aplicado.
    _ref.invalidate(vehicleProvider);
    return updated;
  }

  Future<TireDetails> changeStatus(int id, TireStatus status) async {
    final updated = await _ref.read(apiProvider).changeTireStatus(id, status);
    _refresh(id);
    return updated;
  }

  void _refresh(int id) {
    _ref.invalidate(tiresProvider);
    _ref.invalidate(tireProvider(id));
  }
}
