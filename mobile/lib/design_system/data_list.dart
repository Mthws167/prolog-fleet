import 'package:flutter/material.dart';

import 'tokens.dart';

class DataColumn2<T> {
  const DataColumn2({required this.header, required this.cell, this.primary = false, this.alignEnd = false, this.flex = 1});

  final String header;
  final Widget Function(T item) cell;

  /// Coluna principal: vira o título do cartão no celular.
  final bool primary;
  final bool alignEnd;
  final int flex;
}

/// Tabela em telas largas e cartões abaixo de 768 px (mesmo comportamento do DataTable do React).
class DataList<T> extends StatelessWidget {
  const DataList({super.key, required this.items, required this.columns, this.onTap, required this.semanticLabel});

  final List<T> items;
  final List<DataColumn2<T>> columns;
  final ValueChanged<T>? onTap;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.table;
    return Semantics(label: semanticLabel, container: true, child: wide ? _table(context) : _cards(context));
  }

  Widget _table(BuildContext context) {
    Widget cell(DataColumn2<T> c, Widget child) =>
        Expanded(
          flex: c.flex,
          child: Padding(
            padding: EdgeInsets.only(right: c.alignEnd ? AppSpace.s5 : AppSpace.s3),
            child: Align(alignment: c.alignEnd ? Alignment.centerRight : Alignment.centerLeft, child: child),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: AppColors.surfaceMuted,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: AppSpace.s3),
          child: Row(
            children: [
              for (final c in columns)
                cell(c, Text(c.header.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: .6, color: AppColors.textSubtle, fontWeight: FontWeight.w600))),
            ],
          ),
        ),
        for (final item in items) ...[
          InkWell(
            onTap: onTap == null ? null : () => onTap!(item),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: AppSpace.s3),
              child: Row(
                children: [
                  for (final c in columns)
                    cell(c, DefaultTextStyle.merge(style: TextStyle(fontWeight: c.primary ? FontWeight.w600 : null), child: c.cell(item))),
                ],
              ),
            ),
          ),
          const Divider(),
        ],
      ],
    );
  }

  Widget _cards(BuildContext context) {
    final primary = columns.where((c) => c.primary).firstOrNull ?? columns.first;
    return Column(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s3, AppSpace.s3, AppSpace.s3, 0),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap == null ? null : () => onTap!(item),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.s4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DefaultTextStyle.merge(style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16), child: primary.cell(item)),
                      const SizedBox(height: AppSpace.s2),
                      for (final c in columns.where((c) => c != primary))
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpace.s1),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(width: 120, child: Text(c.header, style: const TextStyle(color: AppColors.textSubtle, fontSize: 13))),
                              Expanded(child: c.cell(item)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpace.s3),
      ],
    );
  }
}
