import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import 'pedido_detail_screen.dart';

/// Abre carrinho com as mesmas listas e regras da tela web.
class AbrirCarrinhoScreen extends ConsumerStatefulWidget {
  const AbrirCarrinhoScreen({super.key});

  @override
  ConsumerState<AbrirCarrinhoScreen> createState() => _AbrirCarrinhoScreenState();
}

class _AbrirCarrinhoScreenState extends ConsumerState<AbrirCarrinhoScreen> {
  final _buscaEscola = TextEditingController();
  bool _loading = true;
  bool _enviando = false;
  String? _erro;
  Map<String, dynamic>? _form;
  Map<String, dynamic>? _escola;
  String? _setor;
  int? _solicitanteId;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _buscaEscola.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    setState(() {
      _loading = true;
      _erro = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/equipe/almox/pedidos/formulario');
      final data = res.data is Map ? res.data['data'] : null;
      if (data is! Map) {
        throw StateError('Resposta sem listas do carrinho');
      }
      if (!mounted) return;
      setState(() {
        _form = Map<String, dynamic>.from(data);
        _loading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = _mensagem(e);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = '$e';
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _escolas {
    final brutos = _form?['escolas'];
    if (brutos is! List) return [];
    return brutos.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  List<String> get _setores {
    final brutos = _form?['setores'];
    if (brutos is! List) return [];
    return brutos.map((e) => '$e'.trim()).where((e) => e.isNotEmpty).toList();
  }

  List<Map<String, dynamic>> get _solicitantes {
    final brutos = _form?['solicitantes'];
    if (brutos is! List) return [];
    return brutos.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  int? get _codEscola {
    final cod = _escola?['cod'];
    final n = cod is int ? cod : int.tryParse('${cod ?? ''}');
    if (n == null || n <= 0) return null;
    return n;
  }

  List<Map<String, dynamic>> get _solicitantesDaEscola {
    final cod = _codEscola;
    if (_escola == null || cod == null) return [];
    return _solicitantes.where((p) {
      final escolas = p['escolas'];
      if (escolas is! List) return false;
      return escolas.any((id) => id == cod || '$id' == '$cod');
    }).toList();
  }

  List<Map<String, dynamic>> get _escolasFiltradas {
    final q = _buscaEscola.text.trim().toLowerCase();
    final lista = q.isEmpty
        ? _escolas
        : _escolas.where((e) => '${e['nome']}'.toLowerCase().contains(q)).toList();
    return lista.take(40).toList();
  }

  bool get _podeAbrir => _form?['pode_abrir'] == true;

  Map<String, dynamic>? get _usuario {
    final u = _form?['usuario'];
    return u is Map ? Map<String, dynamic>.from(u) : null;
  }

  String get _aviso {
    if (_escola == null) {
      return 'Selecione a escola para carregar os solicitantes da unidade.';
    }
    final n = _solicitantesDaEscola.length;
    if (n == 0) {
      return 'Nenhuma pessoa vinculada a esta escola com permissão para solicitar. O pedido usará o usuário logado se ele pertencer à unidade.';
    }
    return '$n solicitante(s) da unidade. Em branco, usa o usuário logado.';
  }

  bool get _logadoPodeSerSolicitante {
    if (_usuario?['pode_sem_vinculo'] == true) return true;
    final cod = _codEscola;
    if (cod == null) return false;
    final escolas = _usuario?['escolas'];
    if (escolas is! List) return false;
    return escolas.any((id) => id == cod || '$id' == '$cod');
  }

  Future<void> _abrir() async {
    final nomeEscola = '${_escola?['nome'] ?? ''}'.trim();
    if (nomeEscola.isEmpty) {
      _snack('Informe a escola / unidade.');
      return;
    }
    final setor = (_setor ?? '').trim();
    if (setor.isEmpty) {
      _snack('Informe o setor solicitante.');
      return;
    }
    if (_solicitanteId == null && !_logadoPodeSerSolicitante) {
      _snack('Selecione um solicitante vinculado à escola «$nomeEscola».');
      return;
    }
    setState(() => _enviando = true);
    try {
      final res = await ref.read(apiClientProvider).post('/equipe/almox/pedidos', data: {
        'escola': nomeEscola,
        'setor': setor,
        if (_solicitanteId != null) 'solicitante_id': _solicitanteId,
      });
      final corpo = res.data is Map ? Map<String, dynamic>.from(res.data as Map) : <String, dynamic>{};
      final idBruto = corpo['pedido_id'] ?? corpo['pedido']?['id'];
      final pedidoId = idBruto is int ? idBruto : int.tryParse('$idBruto');
      if (!mounted) return;
      _snack(corpo['message']?.toString() ?? 'Carrinho aberto');
      if (pedidoId != null) {
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => PedidoDetailScreen(pedidoId: pedidoId)),
        );
      } else {
        Navigator.of(context).pop();
      }
    } on DioException catch (e) {
      _snack(_mensagem(e));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  void _snack(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  String _mensagem(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) return '${data['message']}';
    return e.message ?? 'Não foi possível abrir o carrinho';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Abrir carrinho')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _erro != null
              ? _Erro(mensagem: _erro!, onRetry: _carregar)
              : _formulario(context),
    );
  }

  Widget _formulario(BuildContext context) {
    final tema = Theme.of(context);
    final avisoCor = _escola != null && _solicitantesDaEscola.isEmpty
        ? tema.colorScheme.tertiary
        : tema.colorScheme.onSurfaceVariant;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        if (!_podeAbrir)
          Card(
            color: tema.colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text('${_form?['mensagem'] ?? 'Sem permissão para abrir carrinho por setor.'}'),
            ),
          ),
        Text('Escola', style: tema.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(
          'Escolha a unidade. O solicitante só lista pessoas vinculadas a essa escola.',
          style: tema.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _buscaEscola,
          enabled: _podeAbrir && !_enviando,
          decoration: InputDecoration(
            labelText: 'Digite o nome da escola…',
            prefixIcon: const Icon(Icons.apartment_outlined),
            suffixIcon: _escola == null
                ? null
                : IconButton(
                    tooltip: 'Limpar escola',
                    onPressed: () => setState(() {
                      _escola = null;
                      _solicitanteId = null;
                      _buscaEscola.clear();
                    }),
                    icon: const Icon(Icons.close),
                  ),
          ),
          onChanged: (valor) {
            if (_escola != null && valor.trim() != '${_escola!['nome']}') {
              setState(() {
                _escola = null;
                _solicitanteId = null;
              });
            } else {
              setState(() {});
            }
          },
        ),
        if (_escola != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.check_circle_outline),
            title: Text('${_escola!['nome']}'),
            subtitle: const Text('Escola selecionada'),
          )
        else
          ..._escolasFiltradas.map((e) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${e['nome']}'),
                onTap: !_podeAbrir
                    ? null
                    : () => setState(() {
                          _escola = e;
                          _solicitanteId = null;
                          _buscaEscola.text = '${e['nome']}';
                        }),
              )),
        if (_escola == null && _escolasFiltradas.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('Nenhuma escola encontrada.'),
          ),
        const SizedBox(height: 16),
        if (_setores.isEmpty)
          const InputDecorator(
            decoration: InputDecoration(labelText: 'Setor solicitante'),
            child: Text('Nenhum setor configurado.'),
          )
        else
          DropdownButtonFormField<String>(
          key: ValueKey('setor-$_setor'),
          isExpanded: true,
          initialValue: _setores.contains(_setor) ? _setor : null,
          decoration: const InputDecoration(labelText: 'Setor solicitante'),
          items: _setores
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
          onChanged: !_podeAbrir || _enviando ? null : (v) => setState(() => _setor = v),
        ),
        const SizedBox(height: 16),
        if (_solicitantesDaEscola.isEmpty)
          const InputDecorator(
            decoration: InputDecoration(
              labelText: 'Solicitante da unidade',
              helperText: 'Só pessoas da escola selecionada com permissão para solicitar. Em branco, usa o usuário logado (se for da unidade).',
            ),
            child: Text('Nenhum solicitante desta unidade'),
          )
        else
          DropdownButtonFormField<int>(
            key: ValueKey('solicitante-$_codEscola-$_solicitanteId'),
            isExpanded: true,
            initialValue: _solicitantesDaEscola.any((p) => p['id'] == _solicitanteId) ? _solicitanteId : 0,
            decoration: const InputDecoration(
              labelText: 'Solicitante da unidade',
              helperText: 'Só pessoas da escola selecionada com permissão para solicitar. Em branco, usa o usuário logado (se for da unidade).',
            ),
            items: [
              const DropdownMenuItem(value: 0, child: Text('Usuário logado (se for da unidade)')),
              ..._solicitantesDaEscola.map((p) {
                final id = p['id'] is int ? p['id'] as int : int.tryParse('${p['id']}') ?? 0;
                final login = '${p['login'] ?? ''}'.trim();
                final nome = '${p['nome']}';
                return DropdownMenuItem(
                  value: id,
                  child: Text(login.isEmpty ? nome : '$nome ($login)', overflow: TextOverflow.ellipsis),
                );
              }),
            ],
            onChanged: !_podeAbrir || _enviando || _escola == null
                ? null
                : (v) => setState(() => _solicitanteId = v == null || v == 0 ? null : v),
          ),
        const SizedBox(height: 8),
        Text(_aviso, style: tema.textTheme.bodySmall?.copyWith(color: avisoCor)),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: !_podeAbrir || _enviando ? null : _abrir,
          icon: _enviando
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.add),
          label: const Text('Abrir carrinho'),
        ),
      ],
    );
  }
}

class _Erro extends StatelessWidget {
  const _Erro({required this.mensagem, required this.onRetry});

  final String mensagem;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(mensagem, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Tentar de novo')),
          ],
        ),
      ),
    );
  }
}
