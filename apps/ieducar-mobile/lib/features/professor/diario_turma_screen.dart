import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../shared/ui_kit.dart';
import 'turma_operacoes_screen.dart';

/// Diário da turma: avaliações da etapa, notas, conteúdo ministrado e parecer.
class DiarioTurmaScreen extends ConsumerStatefulWidget {
  const DiarioTurmaScreen({super.key, required this.turmaId, required this.nome});

  final int turmaId;
  final String nome;

  @override
  ConsumerState<DiarioTurmaScreen> createState() => _DiarioTurmaScreenState();
}

class _DiarioTurmaScreenState extends ConsumerState<DiarioTurmaScreen> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  Map<String, dynamic> _diario = {};
  String? _componente;
  String? _etapa;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/professor/diario', query: {
        'turma_id': widget.turmaId,
        if (_componente != null) 'componente_id': _componente,
        if (_etapa != null) 'etapa': _etapa,
      });
      final data = Map<String, dynamic>.from(res.data as Map);
      if (data['ok'] != true) {
        setState(() => _error = data['message']?.toString() ?? 'Diário indisponível');
        return;
      }
      setState(() {
        _diario = data;
        _componente ??= data['componente_id']?.toString();
        _etapa ??= data['etapa']?.toString();
      });
    } on DioException catch (e) {
      final corpo = e.response?.data;
      setState(() => _error = corpo is Map ? (corpo['message']?.toString() ?? e.message) : e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> _lista(String chave) {
    final raw = _diario[chave];
    if (raw is! List) return const [];
    return [for (final item in raw) if (item is Map) Map<String, dynamic>.from(item)];
  }

  Future<void> _post(String path, Map<String, dynamic> data) async {
    setState(() => _busy = true);
    try {
      final res = await ref.read(apiClientProvider).post(path, data: {
        'turma_id': widget.turmaId,
        'componente_id': _componente,
        'etapa': _etapa,
        ...data,
      });
      if (!mounted) return;
      final corpo = res.data is Map ? Map<String, dynamic>.from(res.data as Map) : <String, dynamic>{};
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(corpo['message']?.toString() ?? 'Registrado no diário')),
      );
      await _carregar();
    } on DioException catch (e) {
      if (!mounted) return;
      final corpo = e.response?.data;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(corpo is Map ? (corpo['message']?.toString() ?? 'Não foi possível gravar') : (e.message ?? 'Erro'))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _criarAvaliacao() async {
    final instrumentos = _lista('instrumentos').where((item) => item['disponivel'] == true).toList();
    final descricao = TextEditingController();
    final pontos = TextEditingController();
    final data = TextEditingController(text: DateTime.now().toIso8601String().substring(0, 10));
    String? instrumento = instrumentos.isNotEmpty ? instrumentos.first['id']?.toString() : null;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Nova avaliação'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Restam ${_diario['pontos_restantes']} de ${_diario['pontos_etapa']} pontos nesta etapa.'),
                if (instrumentos.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: instrumento,
                    decoration: const InputDecoration(labelText: 'Instrumento'),
                    items: [
                      for (final item in instrumentos)
                        DropdownMenuItem(
                          value: item['id'].toString(),
                          child: Text('${item['nome']} · ${item['pontos_restantes']} pts'),
                        ),
                    ],
                    onChanged: (v) => setLocal(() => instrumento = v),
                  ),
                TextField(controller: descricao, decoration: const InputDecoration(labelText: 'Descrição')),
                if (_diario['exige_peso'] == true)
                  TextField(
                    controller: pontos,
                    decoration: const InputDecoration(labelText: 'Pontos'),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                TextField(controller: data, decoration: const InputDecoration(labelText: 'Data')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Criar')),
          ],
        ),
      ),
    );
    final payload = {
      'descricao': descricao.text.trim(),
      'data': data.text.trim(),
      if (pontos.text.trim().isNotEmpty) 'pontos': num.tryParse(pontos.text.trim().replaceAll(',', '.')),
      if (instrumento != null) 'instrumento_id': int.tryParse(instrumento!),
    };
    descricao.dispose();
    pontos.dispose();
    data.dispose();
    if (ok == true) await _post('/professor/diario/avaliacoes', payload);
  }

  Future<void> _lancarNotas(Map<String, dynamic> avaliacao) async {
    final notas = {
      for (final item in (avaliacao['notas'] as List? ?? []))
        if (item is Map) item['aluno_id']?.toString(): item['nota']?.toString() ?? '',
    };
    final controles = {
      for (final aluno in _lista('alunos'))
        aluno['id'].toString(): TextEditingController(text: notas[aluno['id'].toString()] ?? ''),
    };
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(avaliacao['nome']?.toString() ?? 'Notas'),
        content: SizedBox(
          width: 420,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final aluno in _lista('alunos'))
                TextField(
                  controller: controles[aluno['id'].toString()],
                  decoration: InputDecoration(labelText: aluno['nome']?.toString() ?? 'Aluno'),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Lançar')),
        ],
      ),
    );
    final lancamentos = [
      for (final aluno in _lista('alunos'))
        if ((controles[aluno['id'].toString()]?.text.trim().isNotEmpty ?? false))
          {
            'aluno_id': aluno['id'],
            'nota': num.tryParse(controles[aluno['id'].toString()]!.text.trim().replaceAll(',', '.')),
          },
    ];
    for (final controle in controles.values) {
      controle.dispose();
    }
    if (ok == true && lancamentos.isNotEmpty) {
      await _post('/professor/diario/notas', {
        'avaliacao_id': avaliacao['id'],
        'lancamentos': lancamentos,
      });
    }
  }

  Future<void> _conteudo() async {
    final texto = TextEditingController();
    final atividades = TextEditingController();
    final data = TextEditingController(text: DateTime.now().toIso8601String().substring(0, 10));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Conteúdo ministrado'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: data, decoration: const InputDecoration(labelText: 'Data')),
            TextField(controller: texto, decoration: const InputDecoration(labelText: 'Conteúdo'), maxLines: 3),
            if (_diario['exige_atividades'] == true)
              TextField(controller: atividades, decoration: const InputDecoration(labelText: 'Registro das atividades'), maxLines: 2),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Registrar')),
        ],
      ),
    );
    final payload = {
      'data': data.text.trim(),
      'conteudo': texto.text.trim(),
      if (atividades.text.trim().isNotEmpty) 'atividades': atividades.text.trim(),
    };
    texto.dispose();
    atividades.dispose();
    data.dispose();
    if (ok == true && payload['conteudo']!.isNotEmpty) {
      await _post('/professor/diario/conteudos', payload);
    }
  }

  Future<void> _parecer() async {
    final atuais = {
      for (final item in _lista('pareceres')) item['aluno_id']?.toString(): item['texto']?.toString() ?? '',
    };
    final controles = {
      for (final aluno in _lista('alunos'))
        aluno['id'].toString(): TextEditingController(text: atuais[aluno['id'].toString()] ?? ''),
    };
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Relatório descritivo'),
        content: SizedBox(
          width: 420,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final aluno in _lista('alunos'))
                TextField(
                  controller: controles[aluno['id'].toString()],
                  decoration: InputDecoration(labelText: aluno['nome']?.toString() ?? 'Aluno'),
                  maxLines: 2,
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salvar')),
        ],
      ),
    );
    final lancamentos = [
      for (final aluno in _lista('alunos'))
        {'aluno_id': aluno['id'], 'texto': controles[aluno['id'].toString()]?.text.trim() ?? ''},
    ];
    for (final controle in controles.values) {
      controle.dispose();
    }
    if (ok == true) await _post('/professor/diario/pareceres', {'lancamentos': lancamentos});
  }

  @override
  Widget build(BuildContext context) {
    final parecer = _diario['parecer'] is Map ? Map<String, dynamic>.from(_diario['parecer'] as Map) : <String, dynamic>{};
    final componentes = _lista('componentes');
    final etapas = _lista('etapas');
    final componenteAtual = componentes.any((item) => item['id'].toString() == _componente) ? _componente : null;
    final etapaAtual = etapas.any((item) => item['numero'].toString() == _etapa) ? _etapa : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.nome),
        actions: [
          IconButton(onPressed: _loading ? null : _carregar, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _loading
          ? const LoadingPane(label: 'Carregando diário…')
          : _error != null
              ? ErrorPane(message: _error!, onRetry: _carregar)
              : WorkspaceCanvas(
                  child: ListView(
                    children: [
                      WorkspaceHeader(
                        title: 'Diário da etapa',
                        subtitle:
                            'Pontos usados ${_diario['pontos_usados']} de ${_diario['pontos_etapa']}. Restam ${_diario['pontos_restantes']}.',
                      ),
                      DropdownButtonFormField<String>(
                        key: ValueKey('comp-$componenteAtual'),
                        initialValue: componenteAtual,
                        decoration: const InputDecoration(labelText: 'Componente'),
                        items: [
                          for (final item in componentes)
                            DropdownMenuItem(value: item['id'].toString(), child: Text(item['nome']?.toString() ?? 'Componente')),
                        ],
                        onChanged: _busy
                            ? null
                            : (v) {
                                setState(() => _componente = v);
                                _carregar();
                              },
                      ),
                      DropdownButtonFormField<String>(
                        key: ValueKey('etapa-$etapaAtual'),
                        initialValue: etapaAtual,
                        decoration: const InputDecoration(labelText: 'Etapa'),
                        items: [
                          for (final item in etapas)
                            DropdownMenuItem(value: item['numero'].toString(), child: Text('Etapa ${item['numero']}')),
                        ],
                        onChanged: _busy
                            ? null
                            : (v) {
                                setState(() => _etapa = v);
                                _carregar();
                              },
                      ),
                      const SizedBox(height: 12),
                      const SectionLabel('Avaliações'),
                      if (_diario['pode_criar_avaliacao'] == true)
                        FilledButton.icon(
                          onPressed: _busy ? null : _criarAvaliacao,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Criar avaliação'),
                        ),
                      ..._lista('avaliacoes').map((avaliacao) => Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: EntityTile(
                              leading: const IconWell(icon: Icons.grading_rounded),
                              title: avaliacao['nome']?.toString() ?? 'Avaliação',
                              subtitle: '${avaliacao['data'] ?? ''} · ${avaliacao['pontos'] ?? '—'} pontos',
                              onTap: _busy ? null : () => _lancarNotas(avaliacao),
                            ),
                          )),
                      const SizedBox(height: 16),
                      const SectionLabel('Conteúdo ministrado'),
                      FilledButton.tonalIcon(
                        onPressed: _busy ? null : _conteudo,
                        icon: const Icon(Icons.menu_book_rounded),
                        label: const Text('Registrar conteúdo'),
                      ),
                      ..._lista('conteudos').map((item) => Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: EntityTile(
                              leading: const IconWell(icon: Icons.notes_rounded),
                              title: item['conteudo']?.toString() ?? 'Conteúdo',
                              subtitle: item['data']?.toString() ?? '',
                              trailing: const SizedBox.shrink(),
                            ),
                          )),
                      if (parecer['permitido'] == true) ...[
                        const SizedBox(height: 16),
                        const SectionLabel('Relatório descritivo'),
                        FilledButton.tonalIcon(
                          onPressed: _busy ? null : _parecer,
                          icon: const Icon(Icons.description_rounded),
                          label: const Text('Lançar relatório'),
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => TurmaOperacoesScreen(turmaId: widget.turmaId, nome: widget.nome),
                          ));
                        },
                        icon: const Icon(Icons.fact_check_outlined),
                        label: const Text('Chamada do dia'),
                      ),
                    ],
                  ),
                ),
    );
  }
}
