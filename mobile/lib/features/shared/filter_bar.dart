import 'dart:async';

import 'package:flutter/material.dart';

import '../../design_system/tokens.dart';

/// Filtros lado a lado em telas largas e empilhados no celular.
class FilterBar extends StatelessWidget {
  const FilterBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 900 ? children.length.clamp(1, 4) : (c.maxWidth >= 520 ? 2 : 1);
        final w = (c.maxWidth - (cols - 1) * AppSpace.s3) / cols;
        return Wrap(
          spacing: AppSpace.s3,
          runSpacing: AppSpace.s3,
          children: [for (final child in children) SizedBox(width: w, child: child)],
        );
      },
    );
  }
}

/// Grade de campos de formulário (2 colunas em telas largas).
class FormGrid extends StatelessWidget {
  const FormGrid({super.key, required this.children, this.full = const {}});

  final List<Widget> children;

  /// Índices dos campos que ocupam a linha inteira.
  final Set<int> full;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final two = c.maxWidth >= 560;
        final half = two ? (c.maxWidth - AppSpace.s4) / 2 : c.maxWidth;
        return Wrap(
          spacing: AppSpace.s4,
          runSpacing: AppSpace.s4,
          children: [
            for (var i = 0; i < children.length; i++) SizedBox(width: full.contains(i) ? c.maxWidth : half, child: children[i]),
          ],
        );
      },
    );
  }
}

/// Campo de busca com debounce de 300 ms (como o useDebouncedValue do React).
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.label, required this.hint, required this.onChanged, this.initial});

  final String label;
  final String hint;
  final String? initial;
  final ValueChanged<String> onChanged;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final _controller = TextEditingController(text: widget.initial);
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _controller,
        decoration: InputDecoration(labelText: widget.label, hintText: widget.hint, prefixIcon: const Icon(Icons.search)),
        onChanged: (v) {
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 300), () => widget.onChanged(v.trim()));
        },
      );
}
