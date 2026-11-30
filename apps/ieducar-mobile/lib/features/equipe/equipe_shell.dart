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
              title: 'Operação da equipe',
              subtitle: 'Almoxarifado, biblioteca e processos em um workspace.',
              trailing: KpiChip(
                label: 'Pedidos',
                value: '${pedidos.length}',
                tone: pedidos.isEmpty ? KpiTone.neutral : KpiTone.warn,
                icon: Icons.inventory_2_outlined,
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  KpiChip(label: 'Painel', value: 'OK', tone: KpiTone.ok, icon: Icons.check),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.qr_code_scanner, size: 18),
                    label: const Text('Confirmar QR'),
                    onPressed: onQr,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const SectionLabel('Resumo'),
            EntityTile(
              leading: const IconWell(icon: Icons.insights_outlined),
              title: 'Painel da equipe',
              subtitle: painel?.toString() ?? 'Sem dados de painel',
              trailing: const SizedBox.shrink(),
            ),
            const SizedBox(height: 16),
            const SectionLabel('Pedidos / carrinhos'),
            if (pedidos.isEmpty)
              EntityTile(
                leading: IconWell(icon: Icons.shopping_cart_outlined, color: IEducarTheme.inkSoft),
                title: 'Nenhum carrinho aberto',
                subtitle: 'Use o ícone de carrinho no topo para iniciar um pedido.',
                trailing: const SizedBox.shrink(),
              )
            else
              ...pedidos.map((p) {
                final idRaw = p['id'] ?? p['pedido_id'];
                final id = idRaw is int ? idRaw : int.tryParse('$idRaw');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: EntityTile(
                    leading: const IconWell(
                      icon: Icons.local_shipping_outlined,
                      color: Color(0xFF3D4F6F),
                    ),
                    title: 'Pedido #${id ?? '—'}',
                    subtitle: p['status']?.toString() ?? 'Toque para operar (assinar / QR)',
                    badge: p['status']?.toString(),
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
