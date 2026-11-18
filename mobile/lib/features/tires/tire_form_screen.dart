import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/models.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/validation.dart';
import '../../design_system/tokens.dart';
import '../../design_system/widgets.dart';
import '../shared/filter_bar.dart';
import '../shared/form_errors.dart';
import 'tire_view_model.dart';

class TireFormScreen extends ConsumerWidget {
  const TireFormScreen({super.key, this.id});

  final int? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tire = id == null ? null : ref.watch(tireProvider(id!));
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s5),
      children: [
        PageHeader(
          title: id == null ? 'Novo pneu' : 'Editar pneu',
          subtitle: Text(id == null ? 'Todo pneu novo entra no estoque como disponível' : (tire?.value?.tire.fireNumber ?? '')),
          back: id == null ? (to: '/pneus', label: 'Pneus') : (to: '/pneus/$id', label: 'Voltar ao pneu'),
        ),
        if (tire == null)
          const _TireForm()
        else
          AsyncView(
            value: tire,
            onRetry: () => ref.invalidate(tireProvider(id!)),
            notFound: (title: 'Pneu não encontrado', backTo: '/pneus', backLabel: 'Ver pneus'),
            builder: (d) => _TireForm(key: ValueKey(d.tire.id), details: d),
          ),
      ],
    );
  }
}

class _TireForm extends ConsumerStatefulWidget {
  const _TireForm({super.key, this.details});

  final TireDetails? details;

  @override
  ConsumerState<_TireForm> createState() => _TireFormState();
}

class _TireFormState extends ConsumerState<_TireForm> {
  final _form = GlobalKey<FormState>();
  late final Tire? _tire = widget.details?.tire;
  late final _fireNumber = TextEditingController(text: _tire?.fireNumber);
  late final _brand = TextEditingController(text: _tire?.brand);
  late final _width = TextEditingController(text: _tire?.dimension.width.toString());
  late final _aspect = TextEditingController(text: _tire?.dimension.aspectRatio.toString());
  late final _rim = TextEditingController(text: _tire == null ? null : formatDecimal(_tire.dimension.rim));
  late final _cost = TextEditingController(text: _tire?.acquisitionCost.toStringAsFixed(2).replaceAll('.', ','));
  late final _recommended = TextEditingController(text: _tire == null ? null : formatDecimal(_tire.recommendedPressurePsi));
  final _current = TextEditingController();
  Map<String, String> _serverErrors = const {};
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_fireNumber, _brand, _width, _aspect, _rim, _cost, _recommended, _current]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _serverErrors = const {});
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final saved = await ref.read(tireViewModelProvider).save(
            id: _tire?.id,
            payload: TirePayload(
              fireNumber: _tire == null ? _fireNumber.text.trim().toUpperCase() : null,
              brand: _brand.text.trim(),
              width: parseNumber(_width.text)!.toInt(),
              aspectRatio: parseNumber(_aspect.text)!.toInt(),
              rim: parseNumber(_rim.text)!.toDouble(),
              acquisitionCost: parseNumber(_cost.text)!.toDouble(),
              recommendedPressurePsi: parseNumber(_recommended.text)!.toDouble(),
              currentPressurePsi: _tire == null ? parseNumber(_current.text)?.toDouble() : null,
            ),
          );
      if (!mounted) return;
      showToast(context, _tire == null ? 'Pneu cadastrado.' : 'Pneu atualizado.');
      context.go('/pneus/${saved.tire.id}');
    } catch (e) {
      if (mounted) setState(() => _serverErrors = handleApiError(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = _tire != null;
    // A medida de um pneu em uso fica travada (protege a regra da medida por eixo, P12).
    final dimensionLocked = _tire?.status == TireStatus.inUse;
    final lockHint = dimensionLocked ? 'Pneu em uso: desvincule ou substitua para alterar a medida' : null;
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return AppCard(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FormGrid(
              children: [
                AppTextField(
                  label: 'Número de fogo',
                  required: true,
                  controller: _fireNumber,
                  enabled: !editing,
                  textCapitalization: TextCapitalization.characters,
                  helper: editing ? 'Identificador físico gravado no pneu (não pode ser alterado)' : null,
                  hint: 'PN0041',
                  serverError: _serverErrors['fireNumber'],
                  validator: editing
                      ? null
                      : (v) {
                          final t = (v ?? '').trim();
                          if (t.isEmpty) return 'Informe o número de fogo';
                          if (t.length > 20) return 'Máximo de 20 caracteres';
                          return fireNumberRegex.hasMatch(t) ? null : 'Use apenas letras, números e hífen';
                        },
                ),
                AppTextField(label: 'Marca', required: true, controller: _brand, serverError: _serverErrors['brand'], validator: requiredText('Informe a marca', max: 60)),
                AppTextField(
                  label: 'Largura',
                  required: true,
                  number: true,
                  suffix: 'mm',
                  controller: _width,
                  enabled: !dimensionLocked,
                  helper: lockHint,
                  inputFormatters: digits,
                  serverError: _serverErrors['width'],
                  validator: numberField(integer: true, integerMessage: 'Use números inteiros', min: 100, minMessage: 'Mínimo 100 mm', max: 500, maxMessage: 'Máximo 500 mm'),
                ),
                AppTextField(
                  label: 'Altura (perfil)',
                  required: true,
                  number: true,
                  suffix: '%',
                  controller: _aspect,
                  enabled: !dimensionLocked,
                  inputFormatters: digits,
                  serverError: _serverErrors['aspectRatio'],
                  validator: numberField(integer: true, integerMessage: 'Use números inteiros', min: 20, minMessage: 'Mínimo 20', max: 120, maxMessage: 'Máximo 120'),
                ),
                AppTextField(
                  label: 'Aro',
                  required: true,
                  number: true,
                  decimal: true,
                  suffix: 'pol.',
                  controller: _rim,
                  enabled: !dimensionLocked,
                  serverError: _serverErrors['rim'],
                  validator: numberField(min: 10, minMessage: 'Mínimo 10"', max: 30, maxMessage: 'Máximo 30"', decimals: 1, decimalsMessage: 'Use no máximo uma casa decimal'),
                ),
                AppTextField(
                  label: 'Custo de aquisição',
                  required: true,
                  number: true,
                  decimal: true,
                  suffix: r'R$',
                  controller: _cost,
                  serverError: _serverErrors['acquisitionCost'],
                  validator: numberField(min: 0, minMessage: 'Não pode ser negativo', decimals: 2, decimalsMessage: 'Use no máximo duas casas decimais'),
                ),
                AppTextField(
                  label: 'Pressão recomendada',
                  required: true,
                  number: true,
                  decimal: true,
                  suffix: 'PSI',
                  controller: _recommended,
                  serverError: _serverErrors['recommendedPressurePsi'],
                  validator: numberField(
                    greaterThan: 0,
                    greaterThanMessage: 'Deve ser maior que zero',
                    max: 200,
                    maxMessage: 'Máximo 200 PSI',
                    decimals: 1,
                    decimalsMessage: 'Use no máximo uma casa decimal',
                  ),
                ),
                if (!editing)
                  AppTextField(
                    label: 'Pressão atual (opcional)',
                    helper: 'Registra a primeira medição',
                    number: true,
                    decimal: true,
                    suffix: 'PSI',
                    controller: _current,
                    serverError: _serverErrors['currentPressurePsi'],
                    validator: numberField(required: false, min: 0, minMessage: 'Mínimo 0', max: 200, maxMessage: 'Máximo 200 PSI'),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.s5),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpace.s2,
              children: [
                OutlinedButton(onPressed: _busy ? null : () => context.go(editing ? '/pneus/${_tire.id}' : '/pneus'), child: const Text('Cancelar')),
                BusyButton(label: editing ? 'Salvar alterações' : 'Cadastrar pneu', busy: _busy, onPressed: _submit),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
