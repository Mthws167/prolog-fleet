import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api/api_client.dart';
import '../core/labels.dart';
import 'tokens.dart';

/// Componentes do design system (equivalentes aos de web/src/design-system).

class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.back, this.actions = const [], this.trailing});

  final String title;
  final Widget? subtitle;
  final ({String to, String label})? back;
  final List<Widget> actions;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (back != null)
            TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
              onPressed: () => context.go(back!.to),
              icon: const Icon(Icons.arrow_back, size: 16),
              label: Text(back!.label),
            ),
          Wrap(
            spacing: AppSpace.s3,
            runSpacing: AppSpace.s3,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.headlineSmall)),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.s1),
                      child: DefaultTextStyle.merge(style: const TextStyle(color: AppColors.textMuted), child: subtitle!),
                    ),
                ],
              ),
              if (actions.isNotEmpty) Wrap(spacing: AppSpace.s2, runSpacing: AppSpace.s2, children: actions),
            ],
          ),
        ],
      ),
    );
  }
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, this.title, this.subtitle, this.actions, required this.child, this.padded = true});

  final String? title;
  final String? subtitle;
  final Widget? actions;
  final Widget child;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s5, AppSpace.s4, AppSpace.s5, AppSpace.s3),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title!, style: Theme.of(context).textTheme.titleMedium),
                        if (subtitle != null) Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  ?actions,
                ],
              ),
            ),
          if (title != null) const Divider(),
          Padding(padding: padded ? const EdgeInsets.all(AppSpace.s5) : EdgeInsets.zero, child: child),
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.labeled, {super.key});

  final Labeled labeled;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.tone(labeled.tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: c.fg, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(labeled.label, style: TextStyle(color: c.fg, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Lista de pares rótulo/valor em grade responsiva.
class DescriptionList extends StatelessWidget {
  const DescriptionList({super.key, required this.items, this.columns = 3});

  final List<(String, Object)> items;
  final int columns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth < 420 ? 1 : (constraints.maxWidth < 720 ? 2 : columns);
        final width = (constraints.maxWidth - (cols - 1) * AppSpace.s4) / cols;
        return Wrap(
          spacing: AppSpace.s4,
          runSpacing: AppSpace.s4,
          children: [
            for (final (label, value) in items)
              SizedBox(
                width: width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: .6, color: AppColors.textSubtle)),
                    const SizedBox(height: 2),
                    value is Widget ? value : Text('$value', style: const TextStyle(fontSize: 15)),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, required this.icon, this.hint, this.onTap});

  final String label;
  final String value;
  final IconData icon;
  final String? hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(AppRadius.md)),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(color: AppColors.textMuted)),
                    Text(value, style: const TextStyle(fontFamily: headingFont, fontSize: 26, fontWeight: FontWeight.w600)),
                    if (hint != null) Text(hint!, style: const TextStyle(fontSize: 12, color: AppColors.textSubtle)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- Estados ----------

class LoadingState extends StatelessWidget {
  const LoadingState({super.key, this.label = 'Carregando...'});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(AppSpace.s8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [const CircularProgressIndicator(), const SizedBox(height: AppSpace.s3), Text(label)],
        ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, this.description, this.action, this.icon = Icons.inbox_outlined});

  final String title;
  final String? description;
  final Widget? action;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(AppSpace.s8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 28, color: AppColors.primary),
            const SizedBox(height: AppSpace.s2),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            if (description != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s1),
                child: Text(description!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted)),
              ),
            if (action != null) Padding(padding: const EdgeInsets.only(top: AppSpace.s3), child: action),
          ],
        ),
      );
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.warning_amber_rounded, size: 28, color: AppColors.danger),
              const SizedBox(height: AppSpace.s2),
              const Text('Não foi possível carregar', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted)),
              if (onRetry != null)
                Padding(padding: const EdgeInsets.only(top: AppSpace.s3), child: OutlinedButton(onPressed: onRetry, child: const Text('Tentar novamente'))),
            ],
          ),
        ),
      );
}

/// Estados de carregando/erro/vazio/não encontrado de qualquer consulta (equivale ao QueryState do React).
/// Em 404, a tela de um registro mostra "não encontrado" com link de volta, sem "Tentar novamente".
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.onRetry, required this.builder, this.notFound, this.isEmpty, this.empty});

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;
  final ({String title, String backTo, String backLabel})? notFound;
  final bool Function(T data)? isEmpty;
  final Widget? empty;

  @override
  Widget build(BuildContext context) {
    return value.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => const Center(child: LoadingState()),
      error: (error, _) {
        final apiError = ApiError.from(error);
        if (apiError.isNotFound) {
          if (notFound == null) return Center(child: ErrorState(message: apiError.message));
          return Center(
            child: EmptyState(
              title: notFound!.title,
              description: apiError.message,
              action: OutlinedButton(onPressed: () => context.go(notFound!.backTo), child: Text(notFound!.backLabel)),
            ),
          );
        }
        return Center(child: ErrorState(message: apiError.message, onRetry: onRetry));
      },
      data: (data) => (isEmpty?.call(data) ?? false) && empty != null ? empty! : builder(data),
    );
  }
}

// ---------- Paginação ----------

class PaginationBar extends StatelessWidget {
  const PaginationBar({super.key, required this.page, required this.totalPages, required this.totalElements, required this.onChange});

  final int page;
  final int totalPages;
  final int totalElements;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    final pages = totalPages == 0 ? 1 : totalPages;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: AppSpace.s3),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpace.s3,
        runSpacing: AppSpace.s2,
        children: [
          Text('$totalElements registro(s) · página ${page + 1} de $pages', style: const TextStyle(color: AppColors.textMuted)),
          Wrap(
            spacing: AppSpace.s2,
            children: [
              OutlinedButton(onPressed: page > 0 ? () => onChange(page - 1) : null, child: const Text('‹ Anterior')),
              OutlinedButton(onPressed: page + 1 < pages ? () => onChange(page + 1) : null, child: const Text('Próxima ›')),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------- Campos ----------

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.initialValue,
    this.validator,
    this.required = false,
    this.hint,
    this.helper,
    this.suffix,
    this.number = false,
    this.decimal = false,
    this.enabled = true,
    this.obscure = false,
    this.maxLines = 1,
    this.onChanged,
    this.autofocus = false,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.serverError,
    this.onSubmitted,
    this.autofillHints,
    this.prefixIcon,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? Function(String?)? validator;
  final bool required;
  final String? hint;
  final String? helper;
  final String? suffix;
  final bool number;
  final bool decimal;
  final bool enabled;
  final bool obscure;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;

  /// Erro de campo devolvido pela API (400) para este campo.
  final String? serverError;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;
  final Widget? prefixIcon;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      initialValue: controller == null ? initialValue : null,
      enabled: enabled,
      obscureText: obscure,
      maxLines: maxLines,
      autofocus: autofocus,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      autofillHints: autofillHints,
      textCapitalization: textCapitalization,
      keyboardType: number ? TextInputType.numberWithOptions(decimal: decimal) : (maxLines > 1 ? TextInputType.multiline : null),
      inputFormatters: inputFormatters,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (v) => validator?.call(v),
      forceErrorText: serverError,
      decoration: InputDecoration(
        labelText: required ? '$label *' : label,
        hintText: hint,
        helperText: helper,
        helperMaxLines: 2,
        errorMaxLines: 2,
        suffixText: suffix,
        prefixIcon: prefixIcon,
      ),
    );
  }
}

class AppSelectField<T> extends StatelessWidget {
  const AppSelectField({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.placeholder,
    this.required = false,
    this.validator,
    this.helper,
    this.enabled = true,
  });

  final String label;
  final List<(T, String)> options;
  final T? value;
  final ValueChanged<T?> onChanged;

  /// Opção vazia ("Todos", "Selecione"...); quando presente, `null` é uma escolha válida.
  final String? placeholder;
  final bool required;
  final String? Function(T?)? validator;
  final String? helper;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    // O valor pode chegar antes das opções (ex.: tipo do veículo carregado antes da lista de tipos):
    // enquanto a opção não existe, o campo fica vazio; quando ela chega, a chave muda e o campo mostra o valor.
    final hasValue = value != null && options.any((o) => o.$1 == value);
    return DropdownButtonFormField<T?>(
      key: ValueKey('$label-$value-$hasValue'),
      initialValue: hasValue ? value : null,
      isExpanded: true,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: validator,
      onChanged: enabled ? onChanged : null,
      decoration: InputDecoration(labelText: required ? '$label *' : label, helperText: helper, helperMaxLines: 2),
      items: [
        if (placeholder != null) DropdownMenuItem<T?>(value: null, child: Text(placeholder!, style: const TextStyle(color: AppColors.textMuted))),
        for (final (v, l) in options) DropdownMenuItem<T?>(value: v, child: Text(l, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

/// Aviso em destaque (ex.: desvínculo bloqueado pela regra do eixo).
class Notice extends StatelessWidget {
  const Notice({super.key, required this.child, this.tone = Tone.warning});

  final Widget child;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.tone(tone);
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpace.s3),
        decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(AppRadius.md), border: Border.all(color: c.fg.withValues(alpha: .5))),
        child: DefaultTextStyle.merge(style: TextStyle(color: tone == Tone.warning ? AppColors.orange800 : c.fg), child: child),
      ),
    );
  }
}

// ---------- Feedback ----------

void showToast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(error ? Icons.error_outline : Icons.check_circle_outline, color: AppColors.white),
            const SizedBox(width: AppSpace.s2),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: error ? AppColors.danger : AppColors.green700,
      ),
    );
}

/// Modal responsivo: diálogo em telas largas e "bottom sheet" no celular (como o Modal do React).
/// Só um fica aberto por vez, porque ambos são rotas modais do Navigator.
Future<T?> showAppModal<T>(BuildContext context, {required WidgetBuilder builder}) {
  final narrow = MediaQuery.sizeOf(context).width < Breakpoints.sheet;
  if (narrow) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
      builder: (context) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom), child: builder(context)),
    );
  }
  return showDialog<T>(
    context: context,
    builder: (context) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: builder(context)),
    ),
  );
}

/// Estrutura padrão do conteúdo de um modal: título, descrição, corpo rolável e rodapé de ações.
class ModalScaffold extends StatelessWidget {
  const ModalScaffold({super.key, required this.title, this.description, required this.child, required this.actions, this.busy = false});

  final String title;
  final String? description;
  final Widget child;
  final List<Widget> actions;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !busy,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s5, AppSpace.s5, AppSpace.s5, AppSpace.s2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
                if (description != null) Text(description!, style: const TextStyle(color: AppColors.textMuted)),
              ],
            ),
          ),
          Flexible(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(AppSpace.s5, AppSpace.s2, AppSpace.s5, AppSpace.s4), child: child)),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(AppSpace.s4),
            child: Wrap(alignment: WrapAlignment.end, spacing: AppSpace.s2, runSpacing: AppSpace.s2, children: actions),
          ),
        ],
      ),
    );
  }
}

/// Botão com estado de carregando.
class BusyButton extends StatelessWidget {
  const BusyButton({super.key, required this.label, required this.onPressed, this.busy = false, this.danger = false, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final bool danger;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final child = busy
        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white))
        : Text(label);
    final style = danger ? FilledButton.styleFrom(backgroundColor: AppColors.danger) : null;
    if (icon != null && !busy) {
      return FilledButton.icon(style: style, onPressed: busy ? null : onPressed, icon: Icon(icon, size: 18), label: child);
    }
    return FilledButton(style: style, onPressed: busy ? null : onPressed, child: child);
  }
}
