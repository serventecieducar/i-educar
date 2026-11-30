import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/profile_modules.dart';
import '../../core/session_store.dart';
import '../../core/theme.dart';
import '../shared/module_browser.dart';
import '../shared/module_navigator.dart';
import '../shared/module_workspace_screen.dart';
import '../shared/shell_scaffold.dart';
import '../shared/ui_kit.dart';
import 'biblioteca_ops_screen.dart';
import 'pedido_detail_screen.dart';
import 'qr_confirmar_screen.dart';

class EquipeShell extends ConsumerStatefulWidget {
  const EquipeShell({super.key});

  @override
  ConsumerState<EquipeShell> createState() => _EquipeShellState();
}

class _EquipeShellState extends ConsumerState<EquipeShell> {
  int _index = 0;
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _painel;
  List<Map<String, dynamic>> _pedidos = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = ref.read(apiClientProvider);
    try {
      final painel = await api.get('/equipe/painel');
      final pedidos = await api.get('/equipe/almox/pedidos');
      setState(() {
        _painel = Map<String, dynamic>.from(painel.data as Map);
        _pedidos = ((pedidos.data['data'] as List?) ?? (pedidos.data['pedidos'] as List?) ?? [])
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

  bool get _almoxAtivo {
    final bruto = _painel?['painel'];
    if (bruto is! Map) return true;
    final mods = bruto['modulos'];
    if (mods is! Map) return true;
    return mods['almoxarifado'] == true;
  }

  Future<void> _confirmarQr() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const QrConfirmarScreen()),
    );
    if (ok == true && mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final perfil = ref.watch(sessionProvider).perfil;
    final pages = [
      _PainelEquipe(
        loading: _loading,
        error: _error,
        painel: _painel,
        pedidos: _pedidos,
        onRefresh: _load,
        onQr: _confirmarQr,
      ),
      ModuleBrowser(
        perfil: perfil ?? 'equipe',
        onAction: (item) async {
          if (item.action == 'qr') {
            await _confirmarQr();
          } else if (item.action == 'painel') {
            setState(() => _index = 0);
          } else if (item.action == 'abrir_carrinho') {
            await ModuleNavigator.abrirCarrinho(context, ref);
            await _load();
          } else if (item.action == 'almox_pedidos' || item.id == 'almox_pedidos') {
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ModuleWorkspaceScreen(
                  item: ProfileModules.equipe.firstWhere((m) => m.id == 'almox_pedidos'),
                ),
              ),
            );
            await _load();
          }
        },
      ),
    ];

    return ShellScaffold(
      selectedIndex: _index,
      onDestinationSelected: (i) => setState(() => _index = i),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard_rounded),
          label: 'Operação',
        ),
        NavigationDestination(
          icon: Icon(Icons.grid_view_outlined),
          selectedIcon: Icon(Icons.grid_view_rounded),
          label: 'Módulos',
        ),
      ],
      actions: [
        IconButton(
          onPressed: () async {
            await ModuleNavigator.abrirCarrinho(context, ref);
            await _load();
          },
          icon: const Icon(Icons.shopping_cart_checkout_rounded),
          tooltip: 'Abrir carrinho',
        ),
        if (_almoxAtivo)
          IconButton(
            onPressed: _confirmarQr,
            icon: const Icon(Icons.qr_code_scanner_rounded),
            tooltip: 'Confirmar QR',
          ),
      ],
      body: pages[_index],
    );
  }
}

class _PainelEquipe extends StatelessWidget {
  const _PainelEquipe({
    required this.loading,
    required this.error,
    required this.painel,
    required this.pedidos,
    required this.onRefresh,
    required this.onQr,
  });

  final bool loading;
  final String? error;
  final Map<String, dynamic>? painel;
  final List<Map<String, dynamic>> pedidos;
  final Future<void> Function() onRefresh;
  final VoidCallback onQr;

  Map<String, dynamic> get _corpo {
    final bruto = painel?['painel'];
    if (bruto is Map) return Map<String, dynamic>.from(bruto);
    return painel ?? {};
  }

  Map<String, dynamic> get _flags {
    final mods = _corpo['modulos'];
    if (mods is Map) return Map<String, dynamic>.from(mods);
    return {};
  }

  bool _ativo(String chave) => _flags[chave] == true;

  List<_ModuloEquipe> get _modulos => [
        _ModuloEquipe('Almoxarifado', Icons.inventory_2_outlined, _ativo('almoxarifado')),
        _ModuloEquipe('Biblioteca', Icons.local_library_outlined, _ativo('biblioteca')),
        _ModuloEquipe('Contratações ACT', Icons.work_outline, _ativo('contratacoes')),
        _ModuloEquipe('Assinatura', Icons.draw_outlined, _ativo('assinatura')),
      ];

  List<_AtalhoEquipe> get _atalhos {
    final raw = _corpo['atalhos'];
    if (raw is! List) return [];
    return [
      for (final item in raw)
        if (item is Map)
          _AtalhoEquipe(
            (item['chave'] ?? '').toString(),
            (item['rotulo'] ?? 'Atalho').toString(),
          ),
    ].where((a) {
      if (a.chave.contains('etiqueta')) return false;
      if (a.chave.startsWith('almox')) return _ativo('almoxarifado');
      if (a.chave == 'biblioteca') return _ativo('biblioteca');
      if (a.chave == 'act') return _ativo('contratacoes');
      return true;
    }).toList();
  }

  List<Map<String, dynamic>> get _abertos =>
      pedidos.where((p) => p['aberto'] != false && p['status']?.toString() != 'conferido').toList();

  Future<void> _abrirAtalho(BuildContext context, String chave) async {
    if (chave.contains('qr')) {
      onQr();
      return;
    }
    if (chave == 'biblioteca') {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BibliotecaOpsScreen()));
      return;
    }
    if (chave == 'act') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ModuleWorkspaceScreen(
            item: ProfileModules.equipe.firstWhere((m) => m.id == 'act'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const LoadingPane(label: 'Carregando operação…');
    if (error != null) return ErrorPane(message: error!, onRetry: onRefresh);

    return WorkspaceCanvas(
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          children: [
            WorkspaceHeader(
              title: 'Equipe técnica',
              subtitle: 'Almoxarifado, biblioteca e contratações, com a mesma regra da web.',
              trailing: KpiChip(
                label: 'Em aberto',
                value: '${_abertos.length}',
                tone: _abertos.isEmpty ? KpiTone.neutral : KpiTone.warn,
                icon: Icons.inventory_2_outlined,
              ),
            ),
            const SectionLabel('Módulos'),
            ..._modulos.map((m) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: EntityTile(
                    leading: IconWell(
                      icon: m.icon,
                      color: m.ativo ? const Color(0xFF3D4F6F) : IEducarTheme.inkSoft,
                    ),
                    title: m.titulo,
                    subtitle: m.ativo ? 'Disponível nesta rede' : 'Módulo indisponível',
                    badge: m.ativo ? 'ativo' : 'off',
                    trailing: const SizedBox.shrink(),
                  ),
                )),
            if (_atalhos.isNotEmpty) ...[
              const SizedBox(height: 8),
              const SectionLabel('Atalhos'),
              ..._atalhos.map((a) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: EntityTile(
                      leading: const IconWell(icon: Icons.shortcut_rounded),
                      title: a.rotulo,
                      subtitle: a.chave,
                      onTap: () {
                        _abrirAtalho(context, a.chave);
                      },
                    ),
                  )),
            ],
            const SizedBox(height: 8),
            const SectionLabel('Pedidos em aberto'),
            if (_abertos.isEmpty)
              const EntityTile(
                leading: IconWell(icon: Icons.shopping_cart_outlined, color: IEducarTheme.inkSoft),
                title: 'Nenhum carrinho aberto',
                subtitle: 'Use o ícone de carrinho no topo para iniciar um pedido.',
                trailing: const SizedBox.shrink(),
              )
            else
              ..._abertos.map((p) {
                final idRaw = p['id'] ?? p['pedido_id'];
                final id = idRaw is int ? idRaw : int.tryParse('$idRaw');
                final escola = p['escola']?.toString() ?? 'Escola';
                final setor = p['setor']?.toString() ?? '';
                final itens = p['itens']?.toString() ?? '0';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: EntityTile(
                    leading: const IconWell(
                      icon: Icons.local_shipping_outlined,
                      color: Color(0xFF3D4F6F),
                    ),
                    title: '$escola · pedido #${id ?? '—'}',
                    subtitle: [if (setor.isNotEmpty) setor, '$itens item(ns)'].join(' · '),
                    badge: (p['status_rotulo'] ?? p['status'])?.toString(),
                    onTap: id == null
                        ? null
                        : () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => PedidoDetailScreen(pedidoId: id)),
                            );
                            onRefresh();
                          },
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _ModuloEquipe {
  const _ModuloEquipe(this.titulo, this.icon, this.ativo);

  final String titulo;
  final IconData icon;
  final bool ativo;
}

class _AtalhoEquipe {
  const _AtalhoEquipe(this.chave, this.rotulo);

  final String chave;
  final String rotulo;
}
