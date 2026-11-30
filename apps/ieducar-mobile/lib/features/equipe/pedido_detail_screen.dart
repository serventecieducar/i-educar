import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../shared/ui_kit.dart';

/// Detalhe operacional de pedido almox: consultar, assinar etapa, ver QR.
class PedidoDetailScreen extends ConsumerStatefulWidget {
  const PedidoDetailScreen({super.key, required this.pedidoId});

  final int pedidoId;

  @override
  ConsumerState<PedidoDetailScreen> createState() => _PedidoDetailScreenState();
}

class _PedidoDetailScreenState extends ConsumerState<PedidoDetailScreen> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  Map<String, dynamic>? _pedido;
  String _etapa = 'conferencia';
  final _obs = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _obs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/equipe/almox/pedidos/${widget.pedidoId}');
      final data = res.data;
      setState(() {
        _pedido = data is Map && data['data'] is Map
            ? Map<String, dynamic>.from(data['data'] as Map)
            : Map<String, dynamic>.from(data as Map);
      });
    } on DioException catch (e) {
      setState(() => _error = e.response?.data?.toString() ?? e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _assinar() async {
    setState(() => _busy = true);
    try {
      final res = await ref.read(apiClientProvider).post(
        '/equipe/almox/pedidos/${widget.pedidoId}/assinar',
        data: {
          'etapa': _etapa,
          if (_obs.text.trim().isNotEmpty) 'observacao': _obs.text.trim(),
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.data is Map && res.data['message'] != null
            ? '${res.data['message']}'
            : 'Etapa $_etapa assinada')),
      );
      await _load();
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Sem permissão ou erro')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _acao(String path, String okLabel) async {
    setState(() => _busy = true);
    try {
      final res = await ref.read(apiClientProvider).post(
        '/equipe/almox/pedidos/${widget.pedidoId}/$path',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.data is Map && res.data['message'] != null
            ? '${res.data['message']}'
            : okLabel)),
      );
      await _load();
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Erro')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verQr() async {
    setState(() => _busy = true);
    try {
      final res = await ref.read(apiClientProvider).get('/equipe/almox/pedidos/${widget.pedidoId}/qr');
      if (!mounted) return;
      final data = Map<String, dynamic>.from(res.data as Map);
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WorkspaceHeader(
                title: 'QR da remessa',
                subtitle: 'Use o token na confirmação de recebimento.',
              ),
              EntityTile(
                leading: const IconWell(icon: Icons.qr_code_2_rounded),
                title: data['token']?.toString() ?? data['payload']?.toString() ?? 'QR gerado',
                subtitle: data['message']?.toString() ?? data.toString(),
                trailing: const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Erro QR')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Pedido #${widget.pedidoId}'),
        actions: [
          IconButton(onPressed: _busy ? null : _verQr, icon: const Icon(Icons.qr_code_rounded), tooltip: 'QR'),
          IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _loading
          ? const LoadingPane(label: 'Carregando pedido…')
          : _error != null
              ? ErrorPane(message: _error!, onRetry: _load)
              : WorkspaceCanvas(
                  child: ListView(
                    children: [
                      WorkspaceHeader(
                        title: 'Operação do pedido',
                        subtitle: 'Fluxo operacional: fechar, separar, trânsito e assinaturas.',
                      ),
                      EntityTile(
                        leading: const IconWell(icon: Icons.local_shipping_outlined, color: Color(0xFF3D4F6F)),
                        title: _pedido?['status']?.toString() ?? 'Pedido',
                        subtitle: _pedido?.entries
                                .where((e) => e.value is! Map && e.value is! List)
                                .take(6)
                                .map((e) => '${e.key}: ${e.value}')
                                .join('\n') ??
                            '—',
                        trailing: const SizedBox.shrink(),
                      ),
                      const SizedBox(height: 16),
                      const SectionLabel('Ações rápidas'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: _busy ? null : () => _acao('fechar', 'Pedido fechado'),
                            icon: const Icon(Icons.lock_outline),
                            label: const Text('Fechar'),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: _busy ? null : () => _acao('separado', 'Marcado separado'),
                            icon: const Icon(Icons.inventory_2_outlined),
                            label: const Text('Separado'),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: _busy ? null : () => _acao('em-transito', 'Em trânsito'),
                            icon: const Icon(Icons.local_shipping_outlined),
                            label: const Text('Em trânsito'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const SectionLabel('Assinar etapa'),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              DropdownButtonFormField<String>(
                                value: _etapa,
                                decoration: const InputDecoration(labelText: 'Etapa'),
                                items: const [
                                  DropdownMenuItem(value: 'separacao', child: Text('Separação')),
                                  DropdownMenuItem(value: 'aceite', child: Text('Aceite')),
                                  DropdownMenuItem(value: 'entrega', child: Text('Entrega')),
                                  DropdownMenuItem(value: 'conferencia', child: Text('Conferência')),
                                ],
                                onChanged: _busy ? null : (v) => setState(() => _etapa = v ?? 'conferencia'),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _obs,
                                decoration: const InputDecoration(labelText: 'Observação (opcional)'),
                                maxLines: 2,
                              ),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: _busy ? null : _assinar,
                                icon: const Icon(Icons.draw_rounded),
                                label: const Text('Assinar etapa'),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Se a API retornar 403, seu usuário não tem permissão nessa etapa.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
