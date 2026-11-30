import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../shared/ui_kit.dart';
import 'lancamento_fila.dart';

class TurmaOperacoesScreen extends ConsumerStatefulWidget {
  const TurmaOperacoesScreen({super.key, required this.turmaId, required this.nome});

  final int turmaId;
  final String nome;

  @override
  ConsumerState<TurmaOperacoesScreen> createState() => _TurmaOperacoesScreenState();
}

class _TurmaOperacoesScreenState extends ConsumerState<TurmaOperacoesScreen> {
  final _alunoId = TextEditingController();
  final _nota = TextEditingController(text: '7.5');
  final _componenteId = TextEditingController();
  final _etapa = TextEditingController(text: '1');
  final _conteudoTitulo = TextEditingController();
  bool _presente = true;
  bool _busy = false;

  @override
  void dispose() {
    _alunoId.dispose();
    _nota.dispose();
    _componenteId.dispose();
    _etapa.dispose();
    _conteudoTitulo.dispose();
    super.dispose();
  }

  Future<void> _post(String path, Map<String, dynamic> data, String okMsg) async {
    setState(() => _busy = true);
    try {
      final res = await ref.read(apiClientProvider).post(path, data: data);
      if (!mounted) return;
      final msg = res.data is Map && res.data['message'] != null
          ? '${res.data['message']}'
          : okMsg;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Erro / sem permissão')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _chamada() async {
    final aluno = int.tryParse(_alunoId.text.trim());
    if (aluno == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informe o ID do aluno')));
      return;
    }
    await _lancarDiario(
      '/professor/chamada',
      {
        'uuid': const Uuid().v4(),
        'turma_id': widget.turmaId,
        'data': DateTime.now().toIso8601String().substring(0, 10),
        'lancamentos': [
          {'aluno_id': aluno, 'presente': _presente},
        ],
      },
    );
  }

  Future<void> _notas() async {
    final aluno = int.tryParse(_alunoId.text.trim());
    final comp = int.tryParse(_componenteId.text.trim());
    final nota = double.tryParse(_nota.text.trim().replaceAll(',', '.'));
    if (aluno == null || comp == null || nota == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha aluno, componente e nota')),
      );
      return;
    }
    await _lancarDiario(
      '/professor/notas',
      {
        'uuid': const Uuid().v4(),
        'turma_id': widget.turmaId,
        'componente_id': comp,
        'etapa': _etapa.text.trim(),
        'lancamentos': [
          {'aluno_id': aluno, 'nota': nota},
        ],
      },
    );
  }

  Future<void> _lancarDiario(String path, Map<String, dynamic> data) async {
    setState(() => _busy = true);
    try {
      final res = await ref.read(apiClientProvider).post(path, data: data);
      if (!mounted) return;
      final corpo = res.data is Map ? Map<String, dynamic>.from(res.data as Map) : <String, dynamic>{};
      final msg = corpo['message']?.toString() ??
          (corpo['efetivado'] == true ? 'Efetivado no diário.' : 'Na fila. Entra no diário quando ele responder.');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } on DioException catch (e) {
      if (!mounted) return;
      if (e.response == null) {
        await LancamentoFila.guardar(
          uuid: data['uuid'].toString(),
          path: path,
          data: data,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sem rede. O lançamento fica neste aparelho e entra no diário ao conectar.')),
        );
        return;
      }
      final corpo = e.response?.data;
      final msg = corpo is Map && corpo['message'] != null
          ? corpo['message'].toString()
          : (e.message ?? 'O diário não efetivou o lançamento');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _conteudo() async {
    if (_conteudoTitulo.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informe o título')));
      return;
    }
    await _post(
      '/professor/conteudos',
      {
        'uuid': const Uuid().v4(),
        'turma_id': widget.turmaId,
        'titulo': _conteudoTitulo.text.trim(),
        'tipo': 'atividade',
        'data': DateTime.now().toIso8601String().substring(0, 10),
      },
      'Conteúdo publicado',
    );
    _conteudoTitulo.clear();
  }

  Future<void> _sync() async {
    setState(() => _busy = true);
    try {
      final msg = await LancamentoFila.esvaziar(ref.read(apiClientProvider));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.nome),
        actions: [
          IconButton(
            tooltip: 'Enviar fila ao diário',
            onPressed: _busy ? null : _sync,
            icon: const Icon(Icons.cloud_sync_outlined),
          ),
        ],
      ),
      body: WorkspaceCanvas(
        child: ListView(
          children: [
            WorkspaceHeader(
              title: 'Lançamentos',
              subtitle: 'Turma #${widget.turmaId} · ações conforme lotação do professor.',
              trailing: KpiChip(label: 'Turma', value: '${widget.turmaId}', tone: KpiTone.accent),
            ),
            const SectionLabel('Aluno alvo'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: TextField(
                  controller: _alunoId,
                  decoration: const InputDecoration(
                    labelText: 'ID do aluno',
                    hintText: 'Código do estudante na turma',
                  ),
                  keyboardType: TextInputType.number,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const SectionLabel('Chamada'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Presente'),
                      subtitle: Text(_presente ? 'Registrar presença' : 'Registrar falta'),
                      value: _presente,
                      onChanged: _busy ? null : (v) => setState(() => _presente = v),
                    ),
                    FilledButton.icon(
                      onPressed: _busy ? null : _chamada,
                      icon: const Icon(Icons.fact_check_rounded),
                      label: const Text('Lançar chamada'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const SectionLabel('Notas'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    TextField(
                      controller: _componenteId,
                      decoration: const InputDecoration(labelText: 'Componente curricular (ID)'),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _etapa,
                      decoration: const InputDecoration(labelText: 'Etapa'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _nota,
                      decoration: const InputDecoration(labelText: 'Nota'),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.tonalIcon(
                      onPressed: _busy ? null : _notas,
                      icon: const Icon(Icons.grade_rounded),
                      label: const Text('Lançar nota'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const SectionLabel('Conteúdo / atividade'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    TextField(
                      controller: _conteudoTitulo,
                      decoration: const InputDecoration(labelText: 'Título da atividade'),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _busy ? null : _conteudo,
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F766E)),
                      icon: const Icon(Icons.publish_rounded),
                      label: const Text('Publicar conteúdo'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const EntityTile(
              leading: IconWell(icon: Icons.info_outline, color: IEducarTheme.inkSoft),
              title: 'Permissões',
              subtitle:
                  'Só turmas da sua lotação. Com rede, chamada e nota entram no i-Diário. Sem rede, ficam neste aparelho até o envio.',
              trailing: const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
