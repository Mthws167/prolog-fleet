import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/api_client.dart';
import 'api/endpoints.dart';
import 'api/models.dart';
import 'session.dart';

/// Consultas ao servidor com cache por parâmetros (papel do TanStack Query no client React).
/// As telas observam estes providers; depois de uma alteração, os ViewModels invalidam as chaves afetadas.

typedef VehicleQuery = ({String? search, VehicleStatus? status, int? typeId, int page, String? order});
typedef TireQuery = ({String? search, TireStatus? status, int? width, int? aspectRatio, double? rim, int page, String? order, int size});
typedef CatalogQuery = ({String? search, CollaboratorRole? role, int page});
typedef ServiceOrderQuery = ({ServiceOrderStatus? status, ExecutionType? executionType, int? vehicleId, int page, String? order, int size});

final vehicleTypesProvider = FutureProvider<List<VehicleType>>((ref) => ref.watch(apiProvider).vehicleTypes());

final vehiclesProvider = FutureProvider.autoDispose.family<PageResult<VehicleSummary>, VehicleQuery>(
  (ref, q) => ref.watch(apiProvider).vehicles(
        search: q.search,
        status: q.status,
        typeId: q.typeId,
        query: ListQuery(page: q.page, order: q.order),
      ),
);

final vehicleProvider = FutureProvider.autoDispose.family<VehicleDetails, int>((ref, id) => ref.watch(apiProvider).vehicle(id));

final tiresProvider = FutureProvider.autoDispose.family<PageResult<Tire>, TireQuery>(
  (ref, q) => ref.watch(apiProvider).tires(
        search: q.search,
        status: q.status,
        width: q.width,
        aspectRatio: q.aspectRatio,
        rim: q.rim,
        query: ListQuery(page: q.page, order: q.order, size: q.size),
      ),
);

final tireProvider = FutureProvider.autoDispose.family<TireDetails, int>((ref, id) => ref.watch(apiProvider).tire(id));

final productsProvider = FutureProvider.autoDispose.family<PageResult<Product>, CatalogQuery>(
  (ref, q) => ref.watch(apiProvider).products(search: q.search, query: ListQuery(page: q.page)),
);

final suppliersProvider = FutureProvider.autoDispose.family<PageResult<Supplier>, CatalogQuery>(
  (ref, q) => ref.watch(apiProvider).suppliers(search: q.search, query: ListQuery(page: q.page)),
);

final collaboratorsProvider = FutureProvider.autoDispose.family<PageResult<Collaborator>, CatalogQuery>(
  (ref, q) => ref.watch(apiProvider).collaborators(search: q.search, role: q.role, query: ListQuery(page: q.page)),
);

final serviceTypesProvider = FutureProvider<List<ServiceType>>((ref) => ref.watch(apiProvider).serviceTypes());

final serviceOrdersProvider = FutureProvider.autoDispose.family<PageResult<ServiceOrderSummary>, ServiceOrderQuery>(
  (ref, q) => ref.watch(apiProvider).serviceOrders(
        status: q.status,
        executionType: q.executionType,
        vehicleId: q.vehicleId,
        query: ListQuery(page: q.page, order: q.order, size: q.size),
      ),
);

final serviceOrderProvider = FutureProvider.autoDispose.family<ServiceOrderDetails, int>((ref, id) => ref.watch(apiProvider).serviceOrder(id));

/// Política de nova tentativa: só falhas de rede ou do servidor (4xx são definitivos), até 2 vezes.
Duration? retryPolicy(int retryCount, Object error) {
  if (retryCount >= 2 || (error is! DioException && error is! ApiError)) return null;
  final status = ApiError.from(error).status;
  if (status == 0 || status >= 500) return Duration(milliseconds: 300 * (retryCount + 1));
  return null;
}
