import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';

class AlunoDetalheScreen extends ConsumerStatefulWidget {
  const AlunoDetalheScreen({super.key, required this.alunoId, required this.nome});

  final int alunoId;
  final String nome;

  @override
  ConsumerState<AlunoDetalheScreen> createState() => _AlunoDetalheScreenState();
}

class _AlunoDetalheScreenState extends ConsumerState<AlunoDetalheScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _notas;
  Map<String, dynamic>? _frequencia;
  Map<String, dynamic>? _faltasExcesso;
  List<Map<String, dynamic>> _alertas = [];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = ref.read(apiClientProvider);
    final id = widget.alunoId;
    try {
      final results = await Future.wait([
        api.get('/familia/filhos/$id/notas'),
        api.get('/familia/filhos/$id/frequencia'),
        api.get('/familia/filhos/$id/faltas-excesso'),
        api.get('/familia/filhos/$id/busca-ativa/alertas'),
      ]);
      setState(() {
        _notas = Map<String, dynamic>.from(results[0].data as Map);
        _frequencia = Map<String, dynamic>.from(results[1].data as Map);
        _faltasExcesso = Map<String, dynamic>.from(results[2].data as Map);
        _alertas = ((results[3].data['data'] as List?) ?? (results[3].data['alertas'] as List?) ?? [])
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.nome),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Notas'),
            Tab(text: 'Frequência'),
            Tab(text: 'Faltas'),
            Tab(text: 'Alertas'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : TabBarView(
                  controller: _tabs,
                  children: [
                    _jsonList(_notas),
                    _jsonList(_frequencia),
                    _faltasView(),
                    _alertasView(),
                  ],
                ),
    );
  }

  Widget _jsonList(Map<String, dynamic>? payload) {
    final data = (payload?['data'] as List?) ?? [];
    if (data.isEmpty) {
      return const Center(child: Text('Sem dados.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: data.length,
      itemBuilder: (_, i) {
        final item = Map<String, dynamic>.from(data[i] as Map);
        final title = item['componente']?.toString() ??
            item['disciplina']?.toString() ??
            item['data']?.toString() ??
            'Item ${i + 1}';
        final subtitle = item.entries
            .where((e) => e.key != 'componente' && e.key != 'disciplina')
            .map((e) => '${e.key}: ${e.value}')
            .join(' · ');
        return Card(
          child: ListTile(title: Text(title), subtitle: Text(subtitle)),
        );
      },
    );
  }

  Widget _faltasView() {
    final excesso = _faltasExcesso?['excesso'] == true;
    final total = _faltasExcesso?['total_faltas'];
    final limite = _faltasExcesso?['limite'];
    final msg = _faltasExcesso?['mensagem']?.toString();
    final itens = (_faltasExcesso?['data'] as List?) ?? [];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: excesso
              ? Theme.of(context).colorScheme.errorContainer
              : Theme.of(context).colorScheme.primaryContainer,
          child: ListTile(
            leading: Icon(excesso ? Icons.warning_amber : Icons.check_circle),
            title: Text(excesso ? 'Excesso de faltas' : 'Frequência sob controle'),
            subtitle: Text(msg ?? 'Faltas: $total · Limite: $limite'),
          ),
        ),
        ...itens.map((e) {
          final m = Map<String, dynamic>.from(e as Map);
          return ListTile(
            title: Text(m['data']?.toString() ?? m.toString()),
            subtitle: Text(m['motivo']?.toString() ?? ''),
          );
        }),
      ],
    );
  }

  Widget _alertasView() {
    if (_alertas.isEmpty) {
      return const Center(child: Text('Nenhum alerta.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _alertas.length,
      itemBuilder: (_, i) {
        final a = _alertas[i];
        return Card(
          child: ListTile(
            leading: const Icon(Icons.notification_important),
            title: Text(a['titulo']?.toString() ?? a['tipo']?.toString() ?? 'Alerta'),
            subtitle: Text(a['mensagem']?.toString() ?? a['descricao']?.toString() ?? ''),
          ),
        );
      },
    );
  }
}
