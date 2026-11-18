import 'dart:async';

import 'package:flutter/material.dart';

import '../core/api/api_client.dart';
import '../core/api/models.dart';
import 'tokens.dart';
import 'widgets.dart';

/// Campo de seleção com busca no servidor (equivale ao Combobox do React, ADR-019): abre uma lista
/// que busca com debounce de 300 ms e 20 resultados por página, usando o filtro `search` da API.
class SearchPickerField<T> extends FormField<T> {
  SearchPickerField({
    super.key,
    required String label,
    required Future<PageResult<T>> Function(String search) fetch,
    required String Function(T item) itemLabel,
    String Function(T item)? itemSubtitle,
    super.initialValue,
    ValueChanged<T?>? onChanged,
    bool required = false,
    String? requiredMessage,
    String? helper,
    String placeholder = 'Toque para buscar',
    super.enabled = true,
  }) : super(
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (v) => required && v == null ? (requiredMessage ?? 'Campo obrigatório') : null,
          builder: (state) {
            Future<void> open() async {
              final picked = await showAppModal<T>(
                state.context,
                builder: (context) => _SearchList<T>(title: label, fetch: fetch, itemLabel: itemLabel, itemSubtitle: itemSubtitle),
              );
              if (picked != null) {
                state.didChange(picked);
                onChanged?.call(picked);
              }
            }

            final value = state.value;
            return Semantics(
              button: true,
              label: label,
              child: InkWell(
                onTap: enabled ? open : null,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: InputDecorator(
                  isEmpty: value == null,
                  decoration: InputDecoration(
                    labelText: required ? '$label *' : label,
                    helperText: helper,
                    errorText: state.errorText,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: value != null && enabled
                        ? IconButton(
                            tooltip: 'Limpar $label',
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              state.didChange(null);
                              onChanged?.call(null);
                            },
                          )
                        : const Icon(Icons.expand_more),
                  ),
                  child: Text(value == null ? placeholder : itemLabel(value), style: TextStyle(color: value == null ? AppColors.textSubtle : AppColors.text)),
                ),
              ),
            );
          },
        );
}

class _SearchList<T> extends StatefulWidget {
  const _SearchList({required this.title, required this.fetch, required this.itemLabel, this.itemSubtitle});

  final String title;
  final Future<PageResult<T>> Function(String search) fetch;
  final String Function(T item) itemLabel;
  final String Function(T item)? itemSubtitle;

  @override
  State<_SearchList<T>> createState() => _SearchListState<T>();
}

class _SearchListState<T> extends State<_SearchList<T>> {
  Timer? _debounce;
  Future<PageResult<T>>? _future;

  @override
  void initState() {
    super.initState();
    _future = widget.fetch('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _search(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => setState(() {
          _future = widget.fetch(text.trim());
        }));
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .7,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s4, AppSpace.s4, AppSpace.s4, AppSpace.s2),
            child: TextField(
              autofocus: true,
              onChanged: _search,
              decoration: InputDecoration(labelText: 'Buscar ${widget.title.toLowerCase()}', prefixIcon: const Icon(Icons.search)),
            ),
          ),
          Expanded(
            child: FutureBuilder<PageResult<T>>(
              future: _future,
              builder: (context, snapshot) {
                // Com o teclado aberto sobra pouca altura: os estados rolam em vez de estourar o espaço.
                Widget state(Widget child) => SingleChildScrollView(child: Center(child: child));
                if (snapshot.connectionState != ConnectionState.done) return state(const LoadingState(label: 'Buscando...'));
                if (snapshot.hasError) return state(ErrorState(message: ApiError.from(snapshot.error!).message));
                final items = snapshot.data!.content;
                if (items.isEmpty) return state(const EmptyState(title: 'Nenhum resultado', description: 'Tente outro termo de busca.'));
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, i) => ListTile(
                    title: Text(widget.itemLabel(items[i])),
                    subtitle: widget.itemSubtitle == null ? null : Text(widget.itemSubtitle!(items[i])),
                    onTap: () => Navigator.of(context).pop(items[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
