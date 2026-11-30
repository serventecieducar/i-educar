import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/api_client.dart';

class TurmaOperacoesScreen extends ConsumerStatefulWidget {
  const TurmaOperacoesScreen({super.key, required this.turmaId, required this.nome});

  final int turmaId;
  final String nome;

  @override
  ConsumerState<TurmaOperacoesScreen> createState() => _TurmaOperacoesScreenState();
}

class _TurmaOperacoesScreenState extends ConsumerState<TurmaOperacoesScreen> {
  final _alunoId = TextEditingController(text: '1');
  final _nota = TextEditingController(text: '7.5');
  final _componenteId = TextEditingController(text: '1');
  final _etapa = TextEditingController(text: '1');
  bool _presente = true;
  bool _busy = false;

  @override
  void dispose() {
    _alunoId.dispose();
    _nota.dispose();
    _componenteId.dispose();
    _etapa.dispose();
    super.dispose();
  }

  Future<void> _chamada() async {
    setState(() => _busy = true);
    try {
      final res = await ref.read(apiClientProvider).post('/professor/chamada', data: {
        'uuid': const Uuid().v4(),
        'turma_id': widget.turmaId,
        'data': DateTime.now().toIso8601String().substring(0, 10),
        'lancamentos': [
          {
            'aluno_id': int.parse(_alunoId.text.trim()),
            'presente': _presente,
          }
        ],
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Chamada: ${res.statusCode} · ${res.data}')),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Erro')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _notas() async {
    setState(() => _busy = true);
    try {
      final res = await ref.read(apiClientProvider).post('/professor/notas', data: {
        'uuid': const Uuid().v4(),
        'turma_id': widget.turmaId,
        'componente_id': int.parse(_componenteId.text.trim()),
        'etapa': _etapa.text.trim(),
        'lancamentos': [
          {
            'aluno_id': int.parse(_alunoId.text.trim()),
            'nota': double.parse(_nota.text.trim().replaceAll(',', '.')),
          }
        ],
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Notas: ${res.statusCode} · ${res.data}')),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Erro')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.nome)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Turma #${widget.turmaId}', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          TextField(
            controller: _alunoId,
            decoration: const InputDecoration(labelText: 'Aluno ID'),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            title: const Text('Presente na chamada'),
            value: _presente,
            onChanged: (v) => setState(() => _presente = v),
          ),
          FilledButton(
            onPressed: _busy ? null : _chamada,
            child: const Text('Lançar chamada'),
          ),
          const Divider(height: 32),
          TextField(
            controller: _componenteId,
            decoration: const InputDecoration(labelText: 'Componente ID'),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _etapa,
            decoration: const InputDecoration(labelText: 'Etapa'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nota,
            decoration: const InputDecoration(labelText: 'Nota'),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: _busy ? null : _notas,
            child: const Text('Lançar nota'),
          ),
        ],
      ),
    );
  }
}
