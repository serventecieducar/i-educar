import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../shared/ui_kit.dart';

/// Lista processos e permite registrar acompanhamento (escrita família).
class BuscaAtivaScreen extends ConsumerStatefulWidget {
  const BuscaAtivaScreen({super.key, this.processoId});

  final int? processoId;

  @override
  ConsumerState<BuscaAtivaScreen> createState() => _BuscaAtivaScreenState();
}

class _BuscaAtivaScreenState extends ConsumerState<BuscaAtivaScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _processos = [];
  int? _aberto;

  @override
  void initState() {
    super.initState();
    _aberto = widget.processoId;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/familia/busca-ativa/processos');
      final raw = res.data;
      final list = (raw is Map ? (raw['data'] as List?) : raw as List?) ?? [];
      setState(() {
        _processos = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      });
    } on DioException catch (e) {
      setState(() => _error = e.response?.data?.toString() ?? e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _acompanhar(int id) async {
    final canal = TextEditingController(text: 'app');
    final status = TextEditingController(text: 'contato_ok');
    final retorno = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Registrar acompanhamento'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: canal, decoration: const InputDecoration(labelText: 'Canal')),
              const SizedBox(height: 10),
              TextField(controller: status, decoration: const InputDecoration(labelText: 'Status do contato')),
              const SizedBox(height: 10),
              TextField(
                controller: retorno,
                decoration: const InputDecoration(labelText: 'Retorno da família'),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Salvar')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final res = await ref.read(apiClientProvider).post(
        '/familia/busca-ativa/processos/$id/acompanhamento',
        data: {
          'canal': canal.text.trim(),
          'status_contato': status.text.trim(),
          if (retorno.text.trim().isNotEmpty) 'retorno_familia': retorno.text.trim(),
          'registrado_por': 'SGE-ECO',
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.data is Map && res.data['ok'] == true
            ? 'Acompanhamento registrado (#${res.data['id'] ?? id})'
            : '${res.statusCode}: registrado')),
      );
      await _load();
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Erro')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Busca ativa'),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: _loading
          ? const LoadingPane(label: 'Carregando processos…')
          : _error != null
              ? ErrorPane(message: _error!, onRetry: _load)
              : WorkspaceCanvas(
                  child: RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      children: [
                        WorkspaceHeader(
                          title: 'Processos dos filhos',
                          subtitle: 'Consulte e registre retorno familiar (conforme vínculo).',
                        ),
                        if (_processos.isEmpty)
                          const EmptyState(
                            icon: Icons.travel_explore,
                            title: 'Nenhum processo',
                            message: 'Quando houver busca ativa vinculada, aparece aqui.',
                          )
                        else
                          ..._processos.map((p) {
                            final id = p['id'] is int ? p['id'] as int : int.tryParse('${p['id']}') ?? 0;
                            final aberto = _aberto == id;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                child: Column(
                                  children: [
                                    ListTile(
                                      leading: IconWell(
                                        icon: Icons.travel_explore,
                                        color: IEducarTheme.brandBlue,
                                      ),
                                      title: Text(p['titulo']?.toString() ??
                                          p['status']?.toString() ??
                                          'Processo #$id'),
                                      subtitle: Text(
                                        [
                                          if (p['aluno'] != null) 'Aluno: ${p['aluno']}',
                                          if (p['status'] != null) 'Status: ${p['status']}',
                                          if (p['atualizado_em'] != null) '${p['atualizado_em']}',
                                        ].where((s) => s.isNotEmpty).join(' · '),
                                      ),
                                      trailing: Icon(aberto ? Icons.expand_less : Icons.expand_more),
                                      onTap: () => setState(() => _aberto = aberto ? null : id),
                                    ),
                                    if (aberto) ...[
                                      const Divider(height: 1),
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: [
                                            Text(
                                              p.entries
                                                  .where((e) => e.value is! List && e.value is! Map)
                                                  .take(8)
                                                  .map((e) => '${e.key}: ${e.value}')
                                                  .join('\n'),
                                              style: Theme.of(context).textTheme.bodySmall,
                                            ),
                                            const SizedBox(height: 12),
                                            FilledButton.icon(
                                              onPressed: id == 0 ? null : () => _acompanhar(id),
                                              icon: const Icon(Icons.edit_note_rounded),
                                              label: const Text('Registrar acompanhamento'),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ),
    );
  }
}
