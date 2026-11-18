import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../design_system/widgets.dart';

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) => Center(
        child: EmptyState(
          icon: Icons.explore_off_outlined,
          title: 'Página não encontrada',
          description: 'O endereço acessado não existe.',
          action: FilledButton(onPressed: () => context.go('/'), child: const Text('Ir para o painel')),
        ),
      );
}
