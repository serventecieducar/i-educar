import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../shared/ui_kit.dart';
import 'qr_exibir_screen.dart';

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

  Map<String, dynamic>? _acaoDoPedido(String id) {
    final raw = _pedido?['acoes'];
    if (raw is! List) return null;
    for (final item in raw) {
      if (item is Map && item['id']?.toString() == id) {
        return Map<String, dynamic>.from(item);
      }
    }
    return null;
  }

  bool _permitida(String id) => _acaoDoPedido(id)?['permitido'] == true;

  List<Map<String, dynamic>> get _acoes {
    final raw = _pedido?['acoes'];
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  bool get _acoesVisiveis => _acoes.any((acao) => acao['permitido'] == true && acao['id'] != 'assinar');

  List<String> get _motivos => [
        for (final acao in _acoes)
          if (acao['permitido'] != true && (acao['motivo']?.toString().trim().isNotEmpty ?? false))
            acao['motivo'].toString(),
      ];

  Future<void> _assinar() async {
    final etapa = _acaoDoPedido('assinar')?['etapa']?.toString();
    if (etapa == null || etapa.isEmpty) return;
    setState(() => _busy = true);
    var mostrarConferencia = false;
    try {
      final res = await ref.read(apiClientProvider).post(
        '/equipe/almox/pedidos/${widget.pedidoId}/assinar',
        data: {
          'etapa': etapa,
          if (_obs.text.trim().isNotEmpty) 'observacao': _obs.text.trim(),
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.data is Map && res.data['message'] != null
            ? '${res.data['message']}'
            : 'Etapa assinada')),
      );
      await _load();
      mostrarConferencia = etapa == 'entrega';
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Sem permissão ou erro')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (mostrarConferencia && mounted) {
      await _mostrarQr();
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

  bool get _ehCarrinho {
    final s = (_pedido?['status'] ?? '').toString().toLowerCase();
    return s.contains('carrinho') || s == 'aberto';
  }

  Future<void> _adicionarItem() async {
    List<Map<String, dynamic>> catalogo = [];
    try {
      final res = await ref.read(apiClientProvider).get('/equipe/almox/saldos');
      final raw = res.data;
      final lista = raw is Map && raw['data'] is List ? raw['data'] as List : const [];
      catalogo = [
        for (final item in lista)
          if (item is Map) Map<String, dynamic>.from(item),
      ];
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Erro ao carregar catálogo')),
      );
      return;
    }
    if (!mounted) return;
    final fora = _pedido?['pode_fora_catalogo'] == true;
    final qtd = TextEditingController(text: '1');
    final busca = TextEditingController();
    final tituloLivre = TextEditingController();
    String? sku;
    var modoFora = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final filtro = busca.text.trim().toLowerCase();
          final visiveis = catalogo.where((item) {
            final texto = '${item['sku'] ?? ''} ${item['titulo'] ?? ''}'.toLowerCase();
            return filtro.isEmpty || texto.contains(filtro);
          }).take(40);
          return AlertDialog(
            title: const Text('Incluir no carrinho'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: qtd,
                    decoration: const InputDecoration(labelText: 'Quantidade'),
                    keyboardType: TextInputType.number,
                  ),
                  if (fora)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Item não cadastrado'),
                      value: modoFora,
                      onChanged: (v) => setLocal(() => modoFora = v),
                    ),
                  if (modoFora)
                    TextField(
                      controller: tituloLivre,
                      decoration: const InputDecoration(labelText: 'Descrição do item'),
                    )
                  else ...[
                    TextField(
                      controller: busca,
                      decoration: const InputDecoration(labelText: 'Buscar no catálogo'),
                      onChanged: (_) => setLocal(() {}),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 220,
                      child: ListView(
                        children: [
                          for (final item in visiveis)
                            ListTile(
                              dense: true,
                              selected: sku == item['sku']?.toString(),
                              title: Text(item['titulo']?.toString() ?? item['sku']?.toString() ?? 'Item'),
                              subtitle: Text('${item['sku'] ?? ''} · saldo ${item['saldo'] ?? 0}'),
                              onTap: () => setLocal(() => sku = item['sku']?.toString()),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Adicionar')),
            ],
          );
        },
      ),
    );
    final titulo = tituloLivre.text.trim();
    final escolhido = sku;
    final quantidade = int.tryParse(qtd.text.trim()) ?? 1;
    qtd.dispose();
    busca.dispose();
    tituloLivre.dispose();
    if (ok != true) return;
    if (modoFora && titulo.isEmpty) return;
    if (!modoFora && (escolhido == null || escolhido.isEmpty)) return;
    setState(() => _busy = true);
    try {
      await ref.read(apiClientProvider).post(
        '/equipe/almox/pedidos/${widget.pedidoId}/itens',
        data: {
          'modo': modoFora ? 'fora_catalogo' : 'catalogo',
          'quantidade': quantidade,
          if (modoFora) 'titulo': titulo,
          if (!modoFora) 'sku': escolhido,
          if (!modoFora) 'item': escolhido,
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Item adicionado')),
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

  bool get _entregaPendente => _acaoDoPedido('assinar')?['etapa']?.toString() == 'entrega';

  bool get _prontoParaConferencia => _pedido?['status']?.toString() == 'entregue';

  Future<void> _verQr() async {
    if (_entregaPendente && !_prontoParaConferencia) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Assine a entrega. Depois o QR abre para a unidade conferir.')),
      );
      return;
    }
    await _mostrarQr();
  }

  Future<void> _mostrarQr() async {
    setState(() => _busy = true);
    try {
      final res = await ref.read(apiClientProvider).get('/equipe/almox/pedidos/${widget.pedidoId}/qr');
      if (!mounted) return;
      final data = Map<String, dynamic>.from(res.data as Map);
      final scan = data['payload_scan'];
      final dados = scan is Map ? jsonEncode(scan) : jsonEncode({'token': data['token']});
      final conferencia = _prontoParaConferencia;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => QrExibirScreen(
            dados: dados,
            pedidoId: widget.pedidoId,
            escola: data['escola']?.toString() ?? _pedido?['escola']?.toString() ?? 'Unidade',
            titulo: conferencia ? 'Conferência na unidade' : 'QR da remessa',
            instrucao: conferencia
                ? 'Mostre este código para a pessoa da unidade. A leitura marca a conferência com a assinatura de quem leu.'
                : 'Quem ler avança só a próxima etapa que o perfil dela permite.',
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
          if (_permitida('qr') && !_entregaPendente)
            IconButton(
              onPressed: _busy ? null : _verQr,
              icon: const Icon(Icons.qr_code_rounded),
              tooltip: _prontoParaConferencia ? 'QR da conferência' : 'QR',
            ),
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
                        title: _ehCarrinho ? 'Carrinho do pedido' : 'Operação do pedido',
                        subtitle: _pedido?['status_rotulo']?.toString() ??
                            (_ehCarrinho
                                ? 'Inclua itens do catálogo e feche o carrinho.'
                                : 'Somente a próxima etapa permitida para o seu perfil.'),
                      ),
                      EntityTile(
                        leading: IconWell(
                          icon: _ehCarrinho ? Icons.shopping_cart_rounded : Icons.local_shipping_outlined,
                          color: const Color(0xFF3D4F6F),
                        ),
                        title: _pedido?['status_rotulo']?.toString() ?? _pedido?['status']?.toString() ?? 'Pedido',
                        subtitle: _pedido?.entries
                                .where((e) => e.value is! Map && e.value is! List)
                                .take(6)
                                .map((e) => '${e.key}: ${e.value}')
                                .join('\n') ??
                            '—',
                        trailing: const SizedBox.shrink(),
                      ),
                      if ((_pedido?['itens'] as List?)?.isNotEmpty == true) ...[
                        const SizedBox(height: 12),
                        const SectionLabel('Itens'),
                        ...((_pedido!['itens'] as List).map((raw) {
                          final it = Map<String, dynamic>.from(raw as Map);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: EntityTile(
                              leading: const IconWell(icon: Icons.inventory_2_outlined),
                              title: it['titulo']?.toString() ?? it['sku']?.toString() ?? 'Item',
                              subtitle: 'Qtd ${it['quantidade'] ?? 1} · ${it['sku'] ?? ''}',
                              trailing: const SizedBox.shrink(),
                            ),
                          );
                        })),
                      ],
                      const SizedBox(height: 16),
                      const SectionLabel('Próxima etapa'),
                      if (!_acoesVisiveis && !_permitida('assinar'))
                        Text(
                          'Nenhuma ação disponível para o seu perfil neste momento.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (_permitida('adicionar_item'))
                              FilledButton.icon(
                                onPressed: _busy ? null : _adicionarItem,
                                icon: const Icon(Icons.add_shopping_cart_rounded),
                                label: Text(_acaoDoPedido('adicionar_item')?['rotulo']?.toString() ?? 'Adicionar item'),
                              ),
                            if (_permitida('fechar'))
                              FilledButton.tonalIcon(
                                onPressed: _busy ? null : () => _acao('fechar', 'Pedido fechado'),
                                icon: const Icon(Icons.lock_outline),
                                label: Text(_acaoDoPedido('fechar')?['rotulo']?.toString() ?? 'Fechar pedido'),
                              ),
                            if (_permitida('marcar_separado'))
                              FilledButton.tonalIcon(
                                onPressed: _busy ? null : () => _acao('separado', 'Marcado separado'),
                                icon: const Icon(Icons.inventory_2_outlined),
                                label: Text(_acaoDoPedido('marcar_separado')?['rotulo']?.toString() ?? 'Marcar separado'),
                              ),
                            if (_permitida('em_transito'))
                              FilledButton.tonalIcon(
                                onPressed: _busy ? null : () => _acao('em-transito', 'Em trânsito'),
                                icon: const Icon(Icons.local_shipping_outlined),
                                label: Text(_acaoDoPedido('em_transito')?['rotulo']?.toString() ?? 'Marcar em trânsito'),
                              ),
                            if (_permitida('qr') && !_entregaPendente)
                              FilledButton.tonalIcon(
                                onPressed: _busy ? null : _verQr,
                                icon: const Icon(Icons.qr_code_rounded),
                                label: Text(_prontoParaConferencia
                                    ? 'Mostrar QR para conferência'
                                    : (_acaoDoPedido('qr')?['rotulo']?.toString() ?? 'Remessa / QR')),
                              ),
                          ],
                        ),
                      for (final motivo in _motivos)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(motivo, style: Theme.of(context).textTheme.bodySmall),
                        ),
                      if (_permitida('assinar')) ...[
                        const SizedBox(height: 16),
                        const SectionLabel('Assinatura'),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  _acaoDoPedido('assinar')?['rotulo']?.toString() ?? 'Assinar',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                if (_entregaPendente) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'A entrega é sua. Depois o celular mostra o QR para a unidade conferir.',
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ],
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
                                  label: Text(_acaoDoPedido('assinar')?['rotulo']?.toString() ?? 'Assinar'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}
