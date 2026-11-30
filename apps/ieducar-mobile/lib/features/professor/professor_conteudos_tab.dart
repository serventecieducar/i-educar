import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../shared/ui_kit.dart';

class ProfessorConteudosTab extends ConsumerStatefulWidget {
  const ProfessorConteudosTab({super.key});

  @override
  ConsumerState<ProfessorConteudosTab> createState() => _ProfessorConteudosTabState();
}

class _ProfessorConteudosTabState extends ConsumerState<ProfessorConteudosTab> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _itens = [];
  final _titulo = TextEditingController();
  final _turmaId = TextEditingController(text: '1');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _titulo.dispose();
    _turmaId.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/professor/conteudos');
      setState(() {
        _itens = ((res.data['data'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      });
    } on DioException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _criar() async {
    if (_titulo.text.trim().isEmpty) return;
    try {
      await ref.read(apiClientProvider).post('/professor/conteudos', data: {
        'uuid': const Uuid().v4(),
        'turma_id': int.parse(_turmaId.text.trim()),
        'titulo': _titulo.text.trim(),
        'tipo': 'atividade',
        'data': DateTime.now().toIso8601String().substring(0, 10),
      });
      _titulo.clear();
      await _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Erro')),
        );
      }
    }
  }

  Future<void> _editar(Map<String, dynamic> c) async {
    final id = c['id'] is int ? c['id'] as int : int.tryParse('${c['id']}');
    if (id == null) return;
    final ctrl = TextEditingController(text: c['titulo']?.toString() ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar conteúdo'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Título'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salvar')),
        ],
      ),
    );
    if (ok != true || ctrl.text.trim().isEmpty) {
      ctrl.dispose();
      return;
    }
    try {
      await ref.read(apiClientProvider).post('/professor/conteudos/$id', data: {
        'titulo': ctrl.text.trim(),
      });
      await _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Erro')),
        );
      }
    } finally {
      ctrl.dispose();
    }
  }

  Future<void> _excluir(Map<String, dynamic> c) async {
    final id = c['id'] is int ? c['id'] as int : int.tryParse('${c['id']}');
    if (id == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir conteúdo?'),
        content: Text(c['titulo']?.toString() ?? 'Este item'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiClientProvider).post('/professor/conteudos/$id/excluir');
      await _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Erro')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingPane(label: 'Carregando conteúdos…');
    if (_error != null) return ErrorPane(message: _error!, onRetry: _load);

    return WorkspaceCanvas(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: [
            WorkspaceHeader(
              title: 'Conteúdos',
              subtitle: 'Planejamento e atividades publicadas nas turmas.',
              trailing: KpiChip(
                label: 'Itens',
                value: '${_itens.length}',
                tone: KpiTone.accent,
                icon: Icons.assignment_outlined,
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Nova atividade', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _turmaId,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'ID da turma'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _titulo,
                      decoration: const InputDecoration(labelText: 'Título'),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _criar,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Publicar'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const SectionLabel('Publicados'),
            if (_itens.isEmpty)
              EntityTile(
                leading: IconWell(icon: Icons.inbox_outlined, color: IEducarTheme.inkSoft),
                title: 'Nenhum conteúdo ainda',
                subtitle: 'Publique a primeira atividade acima.',
                trailing: const SizedBox.shrink(),
              )
            else
              ..._itens.map((c) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: EntityTile(
                    leading: const IconWell(
                      icon: Icons.assignment_turned_in_outlined,
                      color: Color(0xFF0F766E),
                    ),
                    title: c['titulo']?.toString() ?? 'Conteúdo',
                    subtitle: '${c['tipo'] ?? 'atividade'} · turma ${c['turma_id'] ?? '—'} · ${c['data'] ?? ''}',
                    onTap: () => _editar(c),
                    trailing: IconButton(
                      tooltip: 'Excluir',
                      onPressed: () => _excluir(c),
                      icon: Icon(Icons.delete_outline, color: IEducarTheme.inkSoft.withValues(alpha: 0.8)),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
