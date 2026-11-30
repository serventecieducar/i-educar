import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../shared/ui_kit.dart';

/// Empréstimos da biblioteca: listar, emprestar e devolver.
class BibliotecaOpsScreen extends ConsumerStatefulWidget {
  const BibliotecaOpsScreen({super.key, this.emprestimoId});

  final int? emprestimoId;

  @override
  ConsumerState<BibliotecaOpsScreen> createState() => _BibliotecaOpsScreenState();
}

class _BibliotecaOpsScreenState extends ConsumerState<BibliotecaOpsScreen> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  List<Map<String, dynamic>> _itens = [];
  List<Map<String, dynamic>> _acervo = [];
  String? _obraId;
  final _leitor = TextEditingController();
  final _dias = TextEditingController(text: '7');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _leitor.dispose();
    _dias.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.get('/equipe/biblioteca/emprestimos');
      final acervo = await api.get('/equipe/biblioteca/acervo');
      final raw = res.data;
      final list = raw is Map && raw['data'] is List
          ? raw['data'] as List
          : (raw is List ? raw : const []);
      final obras = acervo.data is Map && acervo.data['data'] is List
          ? acervo.data['data'] as List
          : const [];
      setState(() {
        _itens = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _acervo = obras.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        if (_obraId != null && !_acervo.any((o) => o['id'].toString() == _obraId)) {
          _obraId = null;
        }
      });
    } on DioException catch (e) {
      setState(() => _error = e.response?.data?.toString() ?? e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _emprestar() async {
    final obra = int.tryParse(_obraId ?? '');
    if (obra == null || obra < 1 || _leitor.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escolha uma obra do acervo e informe o leitor')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final res = await ref.read(apiClientProvider).post(
        '/equipe/biblioteca/emprestimos',
        data: {
          'obra_id': obra,
          'leitor': _leitor.text.trim(),
          'dias': int.tryParse(_dias.text.trim()) ?? 7,
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.data is Map && res.data['message'] != null
            ? '${res.data['message']}'
            : 'Empréstimo registrado')),
      );
      _obraId = null;
      _leitor.clear();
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

  Future<void> _devolver(int id) async {
    setState(() => _busy = true);
    try {
      final res = await ref.read(apiClientProvider).post('/equipe/biblioteca/emprestimos/$id/devolver');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.data is Map && res.data['message'] != null
            ? '${res.data['message']}'
            : 'Devolução registrada')),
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

  bool _aberto(Map<String, dynamic> e) {
    final d = e['devolvido_em'] ?? (e['payload'] is Map ? (e['payload'] as Map)['devolvido_em'] : null);
    return d == null || '$d'.isEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Biblioteca'),
        actions: [
          IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _loading
          ? const LoadingPane(label: 'Carregando empréstimos…')
          : _error != null
              ? ErrorPane(message: _error!, onRetry: _load)
              : WorkspaceCanvas(
                  child: RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      children: [
                        WorkspaceHeader(
                          title: 'Empréstimos',
                          subtitle: 'Registre saída e devolução de obras do acervo.',
                          trailing: KpiChip(
                            label: 'Itens',
                            value: '${_itens.length}',
                            tone: KpiTone.accent,
                            icon: Icons.menu_book_outlined,
                          ),
                        ),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text('Novo empréstimo', style: Theme.of(context).textTheme.titleMedium),
                                const SizedBox(height: 12),
                                DropdownButtonFormField<String>(
                                  key: ValueKey('obra-$_obraId'),
                                  initialValue: _acervo.any((o) => o['id'].toString() == _obraId) ? _obraId : null,
                                  decoration: const InputDecoration(labelText: 'Obra do acervo'),
                                  items: [
                                    for (final obra in _acervo)
                                      DropdownMenuItem(
                                        value: obra['id'].toString(),
                                        child: Text(
                                          '${obra['titulo'] ?? 'Obra'} · ${obra['disponiveis'] ?? 0} disp.',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  onChanged: _busy ? null : (v) => setState(() => _obraId = v),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _leitor,
                                  decoration: const InputDecoration(labelText: 'Leitor'),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _dias,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(labelText: 'Dias'),
                                ),
                                const SizedBox(height: 12),
                                FilledButton.icon(
                                  onPressed: _busy ? null : _emprestar,
                                  icon: const Icon(Icons.outbound_rounded),
                                  label: const Text('Emprestar'),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const SectionLabel('Registros'),
                        if (_itens.isEmpty)
                          const EntityTile(
                            leading: IconWell(icon: Icons.inbox_outlined, color: IEducarTheme.inkSoft),
                            title: 'Nenhum empréstimo',
                            subtitle: 'Registre o primeiro acima.',
                            trailing: const SizedBox.shrink(),
                          )
                        else
                          ..._itens.map((e) {
                            final id = e['id'] is int ? e['id'] as int : int.tryParse('${e['id']}');
                            final aberto = _aberto(e);
                            final highlight = widget.emprestimoId != null && widget.emprestimoId == id;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: EntityTile(
                                leading: IconWell(
                                  icon: aberto ? Icons.menu_book_rounded : Icons.check_circle_outline,
                                  color: highlight
                                      ? IEducarTheme.brandBlue
                                      : (aberto ? const Color(0xFF0F766E) : IEducarTheme.inkSoft),
                                ),
                                title: e['titulo']?.toString() ?? e['obra']?.toString() ?? 'Empréstimo',
                                subtitle: [
                                  if (e['leitor'] != null) 'Leitor: ${e['leitor']}',
                                  if (e['emprestado_em'] != null) 'Em: ${e['emprestado_em']}',
                                  if (e['devolucao_prevista'] != null) 'Previsto: ${e['devolucao_prevista']}',
                                  if (!aberto) 'Devolvido: ${e['devolvido_em']}',
                                ].where((s) => s.isNotEmpty).join(' · '),
                                badge: id != null ? '#$id' : null,
                                trailing: aberto && id != null
                                    ? TextButton(
                                        onPressed: _busy ? null : () => _devolver(id),
                                        child: const Text('Devolver'),
                                      )
                                    : const SizedBox.shrink(),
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
