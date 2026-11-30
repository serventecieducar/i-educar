import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';

class FamiliaMaisTab extends ConsumerStatefulWidget {
  const FamiliaMaisTab({super.key});

  @override
  ConsumerState<FamiliaMaisTab> createState() => _FamiliaMaisTabState();
}

class _FamiliaMaisTabState extends ConsumerState<FamiliaMaisTab> {
  final _modulos = const [
    ('Cardápio', '/familia/cardapio', Icons.restaurant),
    ('Fila / pré-matrícula', '/familia/fila', Icons.queue),
    ('Transporte', '/familia/transporte', Icons.directions_bus),
    ('Atendimentos', '/familia/atendimentos', Icons.support_agent),
    ('Biblioteca', '/familia/biblioteca', Icons.menu_book),
    ('Busca ativa', '/familia/busca-ativa/processos', Icons.travel_explore),
  ];

  Future<void> _open(String title, String path) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final res = await ref.read(apiClientProvider).get(path);
      if (!mounted) return;
      Navigator.pop(context);
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          builder: (_, ctrl) => Padding(
            padding: const EdgeInsets.all(16),
            child: ListView(
              controller: ctrl,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                SelectableText(res.data.toString()),
              ],
            ),
          ),
        ),
      );
    } on DioException catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Erro')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Módulos', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        ..._modulos.map((m) => Card(
              child: ListTile(
                leading: Icon(m.$3),
                title: Text(m.$1),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(m.$1, m.$2),
              ),
            )),
      ],
    );
  }
}
