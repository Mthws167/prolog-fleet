import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/api/models.dart';
import '../../core/format.dart';
import '../../core/labels.dart';
import '../../core/providers.dart';
import '../../design_system/data_list.dart';
import '../../design_system/file_upload.dart';
import '../../design_system/tokens.dart';
import '../../design_system/widgets.dart';
import 'tire_diagram.dart';
import 'tire_modals.dart';
import 'vehicle_view_model.dart';

class VehicleDetailsScreen extends ConsumerWidget {
  const VehicleDetailsScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicle = ref.watch(vehicleProvider(id));
    return AsyncView(
      value: vehicle,
      onRetry: () => ref.invalidate(vehicleProvider(id)),
      notFound: (title: 'Veículo não encontrado', backTo: '/veiculos', backLabel: 'Ver veículos'),
      builder: (v) => RefreshIndicator(
        onRefresh: () => ref.refresh(vehicleProvider(id).future),
        child: ListView(
          padding: const EdgeInsets.all(AppSpace.s5),
          children: [
            PageHeader(
              back: (to: '/veiculos', label: 'Veículos'),
              title: formatPlate(v.plate),
              subtitle: Wrap(
                spacing: AppSpace.s2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [Text('${v.brand} ${v.model}'), StatusBadge(vehicleStatusLabels[v.status]!)],
              ),
              actions: [
                OutlinedButton.icon(onPressed: () => context.go('/veiculos/${v.id}/editar'), icon: const Icon(Icons.edit_outlined), label: const Text('Editar')),
                FilledButton.icon(onPressed: () => context.go('/ordens-servico/nova?vehicleId=${v.id}'), icon: const Icon(Icons.build_outlined), label: const Text('Abrir OS')),
              ],
            ),
            AppCard(
              title: 'Dados do veículo',
              child: DescriptionList(
                items: [
                  ('Tipo', v.type.name),
                  ('Marca', v.brand),
                  ('Modelo', v.model),
                  ('Ano fabricação/modelo', '${v.manufactureYear}/${v.modelYear}'),
                  ('Quilometragem', formatKm(v.odometerKm)),
                  ('Pneus aplicados', '${v.mountedTires} de ${v.positions.length}'),
                  ('Cadastrado em', formatDate(v.createdAt)),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s5),
            AppCard(
              title: 'Diagrama de pneus',
              subtitle: 'Toque em uma posição livre para vincular ou em um pneu para ver detalhes, substituir ou desvincular',
              child: TireDiagram(
                slots: v.positions,
                onSelect: (slot) => showAppModal<void>(
                  context,
                  builder: (_) => slot.tire == null ? MountTireSheet(vehicle: v, slot: slot) : MountedTireSheet(vehicle: v, slot: slot),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s5),
            _PhotoGallery(vehicle: v),
            const SizedBox(height: AppSpace.s5),
            _RecentOrders(vehicleId: v.id),
          ],
        ),
      ),
    );
  }
}

class _PhotoGallery extends ConsumerStatefulWidget {
  const _PhotoGallery({required this.vehicle});

  final VehicleDetails vehicle;

  @override
  ConsumerState<_PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends ConsumerState<_PhotoGallery> {
  bool _busy = false;

  Future<void> _upload() async {
    void reject(String message) => showToast(context, message, error: true);
    final file = await pickFile(ref.read(fileGatewayProvider), extensions: const ['jpg', 'jpeg', 'png', 'webp'], maxSizeMb: 5, onReject: reject);
    if (file == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(vehicleViewModelProvider).uploadPhoto(widget.vehicle.id, file.bytes, file.name);
      if (mounted) showToast(context, 'Foto enviada.');
    } catch (e) {
      if (mounted) showToast(context, ApiError.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.vehicle.photos;
    return AppCard(
      title: 'Fotos de registro',
      subtitle: '${photos.length} foto(s)',
      child: Wrap(
        spacing: AppSpace.s3,
        runSpacing: AppSpace.s3,
        children: [
          for (final p in photos) _Thumb(vehicleId: widget.vehicle.id, photo: p),
          SizedBox(width: 150, height: 120, child: UploadButton(label: 'Adicionar foto', hint: 'JPG, PNG ou WEBP até 5 MB', busy: _busy, onPressed: _upload)),
        ],
      ),
    );
  }
}

class _Thumb extends ConsumerWidget {
  const _Thumb({required this.vehicleId, required this.photo});

  final int vehicleId;
  final VehiclePhoto photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(vehiclePhotoProvider((vehicleId: vehicleId, photoId: photo.id)));
    return Semantics(
      button: true,
      label: 'Ampliar foto ${photo.fileName}',
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: bytes.value == null
            ? null
            : () => showDialog<void>(
                  context: context,
                  builder: (context) => Dialog(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(child: InteractiveViewer(child: Image.memory(bytes.value!))),
                        Padding(padding: const EdgeInsets.all(AppSpace.s3), child: Text('${photo.fileName} · ${formatDateTime(photo.uploadedAt)}')),
                      ],
                    ),
                  ),
                ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            width: 150,
            height: 120,
            color: AppColors.surfaceMuted,
            child: bytes.when(
              data: (b) => Image.memory(b, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined)),
              loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
              error: (_, _) => const Icon(Icons.broken_image_outlined),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentOrders extends ConsumerWidget {
  const _RecentOrders({required this.vehicleId});

  final int vehicleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = (status: null, executionType: null, vehicleId: vehicleId, page: 0, order: 'openedAt,desc', size: 5);
    final orders = ref.watch(serviceOrdersProvider(query));
    return AppCard(
      title: 'Ordens de serviço',
      subtitle: 'Mais recentes deste veículo',
      padded: false,
      actions: TextButton(onPressed: () => context.go('/ordens-servico?vehicleId=$vehicleId'), child: const Text('Ver todas')),
      child: AsyncView(
        value: orders,
        onRetry: () => ref.invalidate(serviceOrdersProvider(query)),
        isEmpty: (p) => p.content.isEmpty,
        empty: EmptyState(
          title: 'Nenhuma OS para este veículo',
          action: OutlinedButton(onPressed: () => context.go('/ordens-servico/nova?vehicleId=$vehicleId'), child: const Text('Abrir OS')),
        ),
        builder: (page) => DataList<ServiceOrderSummary>(
          semanticLabel: 'Ordens de serviço do veículo',
          items: page.content,
          onTap: (o) => context.go('/ordens-servico/${o.id}'),
          columns: [
            DataColumn2(header: 'OS', primary: true, cell: (o) => Text('#${o.id}')),
            DataColumn2(header: 'Abertura', cell: (o) => Text(formatDate(o.openedAt))),
            DataColumn2(header: 'Execução', cell: (o) => Text(executionTypeLabels[o.executionType]!)),
            DataColumn2(header: 'Km na abertura', alignEnd: true, cell: (o) => Text(formatKm(o.openedOdometerKm))),
            DataColumn2(header: 'Custo', alignEnd: true, cell: (o) => Text(formatCurrency(o.costs.total))),
            DataColumn2(header: 'Status', cell: (o) => StatusBadge(serviceOrderStatusLabels[o.status]!)),
          ],
        ),
      ),
    );
  }
}
