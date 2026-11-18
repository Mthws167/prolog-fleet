import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/api/models.dart';
import '../../core/format.dart';
import '../../core/labels.dart';
import '../../core/providers.dart';
import '../../design_system/file_upload.dart';
import '../../design_system/tokens.dart';
import '../../design_system/widgets.dart';
import 'service_order_modals.dart';
import 'service_order_view_model.dart';

class ServiceOrderDetailsScreen extends ConsumerWidget {
  const ServiceOrderDetailsScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(serviceOrderProvider(id));
    return AsyncView(
      value: order,
      onRetry: () => ref.invalidate(serviceOrderProvider(id)),
      notFound: (title: 'Ordem de serviço não encontrada', backTo: '/ordens-servico', backLabel: 'Ver ordens de serviço'),
      builder: (o) => ListView(
        padding: const EdgeInsets.all(AppSpace.s5),
        children: [
          PageHeader(
            back: (to: '/ordens-servico', label: 'Ordens de serviço'),
            title: 'OS #${o.id}',
            subtitle: Wrap(
              spacing: AppSpace.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [Text('${formatPlate(o.vehicle.plate)} · ${executionTypeLabels[o.executionType]}'), StatusBadge(serviceOrderStatusLabels[o.status]!)],
            ),
            actions: [
              if (o.isOpen)
                OutlinedButton.icon(
                  onPressed: () => showAppModal<void>(context, builder: (_) => AddItemSheet(orderId: o.id)),
                  icon: const Icon(Icons.add),
                  label: const Text('Adicionar item'),
                ),
            ],
          ),
          if (!o.isOpen)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s5),
              child: Notice(
                tone: Tone.success,
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline, color: AppColors.success, size: 18),
                    const SizedBox(width: AppSpace.s2),
                    Expanded(child: Text('OS fechada automaticamente em ${formatDateTime(o.closedAt)}: todos os itens foram resolvidos.')),
                  ],
                ),
              ),
            ),
          AppCard(
            title: 'Resumo',
            child: DescriptionList(
              items: [
                (
                  'Veículo',
                  InkWell(
                    onTap: () => context.go('/veiculos/${o.vehicle.id}'),
                    child: Text(
                      '${formatPlate(o.vehicle.plate)} · ${o.vehicle.brand} ${o.vehicle.model}',
                      style: const TextStyle(color: AppColors.primary, decoration: TextDecoration.underline, fontSize: 15),
                    ),
                  ),
                ),
                ('Km na abertura', formatKm(o.openedOdometerKm)),
                ('Execução', executionTypeLabels[o.executionType]!),
                if (o.collaborator != null)
                  ('Responsável', '${o.collaborator!.name} (${collaboratorRoleLabels[o.collaborator!.role]})')
                else
                  ('Fornecedor', '${o.supplier?.name} · ${o.supplier?.cnpj}'),
                ('Aberta em', formatDateTime(o.openedAt)),
                ('Fechada em', o.closedAt == null ? 'Em aberto' : formatDateTime(o.closedAt)),
                if (o.description != null && o.description!.isNotEmpty) ('Descrição', o.description!),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s5),
          AppCard(
            title: 'Custos',
            subtitle: 'Somatório dos itens resolvidos',
            child: Wrap(
              spacing: AppSpace.s3,
              runSpacing: AppSpace.s3,
              children: [
                _CostTile(label: 'Produtos', value: o.costs.products),
                _CostTile(label: 'Serviços', value: o.costs.services),
                _CostTile(label: 'Mão de obra', value: o.costs.labor),
                _CostTile(label: 'Total', value: o.costs.total, total: true),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s5),
          AppCard(
            title: 'Itens / problemas',
            subtitle: '${o.items.where((i) => i.status == ItemStatus.pending).length} pendente(s) de ${o.items.length}',
            child: Column(
              children: [
                for (var i = 0; i < o.items.length; i++)
                  _ItemCard(
                    index: i,
                    item: o.items[i],
                    onResolve: o.isOpen && o.items[i].status == ItemStatus.pending
                        ? () => showAppModal<void>(context, builder: (_) => ResolveItemSheet(key: ValueKey(o.items[i].id), orderId: o.id, item: o.items[i]))
                        : null,
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s5),
          _Attachments(order: o),
        ],
      ),
    );
  }
}

class _CostTile extends StatelessWidget {
  const _CostTile({required this.label, required this.value, this.total = false});

  final String label;
  final double value;
  final bool total;

  @override
  Widget build(BuildContext context) => Container(
        width: 160,
        padding: const EdgeInsets.all(AppSpace.s3),
        decoration: BoxDecoration(
          color: total ? AppColors.blue700 : AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label.toUpperCase(), style: TextStyle(fontSize: 11, letterSpacing: .6, color: total ? AppColors.blue200 : AppColors.textSubtle)),
            Text(formatCurrency(value), style: TextStyle(fontFamily: headingFont, fontSize: 20, color: total ? AppColors.white : AppColors.text)),
          ],
        ),
      );
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.index, required this.item, this.onResolve});

  final int index;
  final ServiceOrderItem item;
  final VoidCallback? onResolve;

  @override
  Widget build(BuildContext context) {
    final resolved = item.status == ItemStatus.resolved;
    final p = priorityLabels[item.priority]!;
    return Semantics(
      container: true,
      label: 'Item ${index + 1}',
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpace.s3),
        padding: const EdgeInsets.all(AppSpace.s4),
        decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${index + 1}. ${item.description}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                      const SizedBox(height: AppSpace.s1),
                      Wrap(
                        spacing: AppSpace.s2,
                        children: [StatusBadge(itemStatusLabels[item.status]!), StatusBadge((label: 'Prioridade ${p.label.toLowerCase()}', tone: p.tone))],
                      ),
                    ],
                  ),
                ),
                if (onResolve != null) FilledButton.icon(onPressed: onResolve, icon: const Icon(Icons.check_circle_outline, size: 16), label: const Text('Resolver')),
              ],
            ),
            if (resolved) ...[
              const SizedBox(height: AppSpace.s3),
              const Text('SERVIÇOS REALIZADOS', style: TextStyle(fontSize: 11, letterSpacing: .6, color: AppColors.textSubtle)),
              if (item.services.isEmpty) const Text('Nenhum serviço', style: TextStyle(color: AppColors.textMuted)),
              for (final s in item.services)
                _Line(label: '${s.serviceTypeName}${s.description != null ? ' — ${s.description}' : ''}', value: formatCurrency(s.cost)),
              const SizedBox(height: AppSpace.s2),
              const Text('PRODUTOS UTILIZADOS', style: TextStyle(fontSize: 11, letterSpacing: .6, color: AppColors.textSubtle)),
              if (item.products.isEmpty) const Text('Nenhum produto', style: TextStyle(color: AppColors.textMuted)),
              for (final pr in item.products) _Line(label: '${formatDecimal(pr.quantity)} × ${pr.productName}', value: formatCurrency(pr.totalCost)),
              if (item.resolutionNotes != null && item.resolutionNotes!.isNotEmpty)
                Padding(padding: const EdgeInsets.only(top: AppSpace.s2), child: Text(item.resolutionNotes!, style: const TextStyle(fontStyle: FontStyle.italic))),
              const SizedBox(height: AppSpace.s2),
              Text(
                'Mão de obra ${formatCurrency(item.costs.labor)} · Total do item ${formatCurrency(item.costs.total)} · Resolvido em ${formatDateTime(item.resolvedAt)}',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(children: [Expanded(child: Text(label)), Text(value)]),
      );
}

class _Attachments extends ConsumerStatefulWidget {
  const _Attachments({required this.order});

  final ServiceOrderDetails order;

  @override
  ConsumerState<_Attachments> createState() => _AttachmentsState();
}

class _AttachmentsState extends ConsumerState<_Attachments> {
  int? _itemId;
  bool _busy = false;

  String _itemLabel(int? itemId) {
    final index = widget.order.items.indexWhere((i) => i.id == itemId);
    return index >= 0 ? 'Item ${index + 1}' : 'OS';
  }

  Future<void> _upload() async {
    void reject(String message) => showToast(context, message, error: true);
    final file = await pickFile(ref.read(fileGatewayProvider), extensions: const ['jpg', 'jpeg', 'png', 'webp', 'pdf', 'mp4', 'mov'], maxSizeMb: 25, onReject: reject);
    if (file == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(serviceOrderViewModelProvider).upload(widget.order.id, file.bytes, file.name, itemId: _itemId);
      if (mounted) showToast(context, 'Anexo enviado.');
    } catch (e) {
      if (mounted) showToast(context, ApiError.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download(Attachment a) async {
    try {
      final bytes = await ref.read(serviceOrderViewModelProvider).download(widget.order.id, a.id);
      await ref.read(fileGatewayProvider).save(bytes, a.fileName);
      if (mounted) showToast(context, 'Arquivo ${a.fileName} salvo.');
    } catch (e) {
      if (mounted) showToast(context, ApiError.from(e).message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    return AppCard(
      title: 'Anexos',
      subtitle: 'Fotos, PDFs e vídeos que comprovam ou detalham o serviço',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (o.attachments.isEmpty)
            const Padding(padding: EdgeInsets.only(bottom: AppSpace.s3), child: Text('Nenhum anexo enviado.', style: TextStyle(color: AppColors.textMuted))),
          for (final a in o.attachments)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(a.contentType.startsWith('image') ? Icons.image_outlined : (a.contentType.contains('pdf') ? Icons.picture_as_pdf_outlined : Icons.movie_outlined)),
              title: Text(a.fileName),
              subtitle: Text('${_itemLabel(a.itemId)} · ${formatBytes(a.sizeBytes)} · ${formatDateTime(a.uploadedAt)}'),
              trailing: TextButton.icon(onPressed: () => _download(a), icon: const Icon(Icons.download), label: const Text('Baixar')),
            ),
          const SizedBox(height: AppSpace.s3),
          AppSelectField<int>(
            label: 'Vincular anexo a',
            placeholder: 'OS inteira',
            value: _itemId,
            options: [for (var i = 0; i < o.items.length; i++) (o.items[i].id, 'Item ${i + 1}: ${o.items[i].description}')],
            onChanged: (v) => setState(() => _itemId = v),
          ),
          const SizedBox(height: AppSpace.s3),
          UploadButton(label: 'Enviar anexo', hint: 'JPG, PNG, WEBP, PDF, MP4 ou MOV até 25 MB', busy: _busy, onPressed: _upload),
        ],
      ),
    );
  }
}
