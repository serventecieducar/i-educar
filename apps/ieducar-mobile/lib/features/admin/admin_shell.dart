import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/profile_modules.dart';
import '../../core/theme.dart';
import '../shared/module_browser.dart';
import '../shared/shell_scaffold.dart';
import '../shared/ui_kit.dart';

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key});

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  int _tab = 0;
  Map<String, dynamic>? _gov;
  Map<String, dynamic>? _sessoes;
  List<Map<String, dynamic>> _auditoria = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = ref.read(apiClientProvider);
    try {
      final gov = await api.get('/admin/governanca');
      final sessoes = await api.get('/admin/sessoes');
      final audit = await api.get('/admin/auditoria', query: {'limite': 40});
      setState(() {
        _gov = Map<String, dynamic>.from(gov.data as Map);
        _sessoes = Map<String, dynamic>.from(sessoes.data as Map);
        _auditoria = ((audit.data['data'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      });
    } on DioException catch (e) {
      setState(() => _error = e.response?.data?.toString() ?? e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleAction(ModuleItem item) async {
    switch (item.action) {
      case 'governanca':
        setState(() => _tab = 0);
        await _loadAll();
      case 'sessoes':
        setState(() => _tab = 1);
        await _loadAll();
      case 'auditoria':
        setState(() => _tab = 2);
        await _loadAll();
      case 'bloquear_municipio':
        await _postMunicipio('/admin/municipio/bloquear', pedirMensagem: true);
      case 'liberar_municipio':
        await _confirmAndPost(
          title: 'Liberar município?',
          body: 'Os apps voltam a aceitar login e operações.',
          path: '/admin/municipio/liberar',
        );
      case 'suspender_usuario':
        await _usuarioAction(
          titulo: 'Suspender usuário',
          pathBuilder: (id) => '/admin/usuarios/$id/suspender',
          pedirMotivo: true,
        );
      case 'reativar_usuario':
        await _usuarioAction(
          titulo: 'Reativar usuário',
          pathBuilder: (id) => '/admin/usuarios/$id/reativar',
        );
      case 'simular_notif':
        await _simularNotificacao();
      default:
        break;
    }
  }

  Future<void> _simularNotificacao() async {
    try {
      final res = await ref.read(apiClientProvider).post('/admin/notificacoes/simular');
      if (!mounted) return;
      final texto = res.data is Map ? (res.data['texto'] ?? res.data['message']) : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(texto?.toString() ?? 'Notificação criada no painel web'),
          action: SnackBarAction(label: 'OK', onPressed: () {}),
        ),
      );
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Notificação simulada'),
          content: Text(
            '${texto ?? 'Aviso criado.'}\n\n'
            'Abra o painel web em /notificacoes (ou o chip do rodapé) para ver a caixa do admin.',
          ),
          actions: [
            FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Entendi')),
          ],
        ),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Falha ao simular')),
      );
    }
  }

  Future<void> _postMunicipio(String path, {bool pedirMensagem = false}) async {
    String? mensagem;
    if (pedirMensagem) {
      final ctrl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Bloquear município'),
          content: TextField(
            controller: ctrl,
            decoration: const InputDecoration(labelText: 'Mensagem (opcional)'),
            maxLines: 3,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Bloquear')),
          ],
        ),
      );
      if (ok != true) return;
      mensagem = ctrl.text.trim();
    }

    await _confirmAndPost(
      title: 'Confirmar operação?',
      body: path,
      path: path,
      data: mensagem == null || mensagem.isEmpty ? null : {'mensagem': mensagem},
    );
  }

  Future<void> _usuarioAction({
    required String titulo,
    required String Function(int id) pathBuilder,
    bool pedirMotivo = false,
  }) async {
    final idCtrl = TextEditingController();
    final motivoCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(titulo),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: idCtrl,
              decoration: const InputDecoration(labelText: 'ID do usuário'),
              keyboardType: TextInputType.number,
            ),
            if (pedirMotivo) ...[
              const SizedBox(height: 12),
              TextField(
                controller: motivoCtrl,
                decoration: const InputDecoration(labelText: 'Motivo (opcional)'),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirmar')),
        ],
      ),
    );
    if (ok != true) return;
    final id = int.tryParse(idCtrl.text.trim());
    if (id == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ID inválido')));
      }
      return;
    }
    final data = <String, dynamic>{};
    if (pedirMotivo && motivoCtrl.text.trim().isNotEmpty) {
      data['motivo'] = motivoCtrl.text.trim();
    }
    await _runPost(pathBuilder(id), data.isEmpty ? null : data);
  }

  Future<void> _confirmAndPost({
    required String title,
    required String body,
    required String path,
    Map<String, dynamic>? data,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirmar')),
        ],
      ),
    );
    if (ok != true) return;
    await _runPost(path, data);
  }

  Future<void> _runPost(String path, Map<String, dynamic>? data) async {
    try {
      final res = await ref.read(apiClientProvider).post(path, data: data);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${res.statusCode}: operação concluída')),
      );
      await _loadAll();
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Erro')),
      );
    }
  }

  Future<void> _revogarToken(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Revogar token?'),
        content: Text('Sessão #$id será encerrada.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Revogar')),
        ],
      ),
    );
    if (ok != true) return;
    await _runPost('/admin/tokens/$id/revogar', null);
  }

  Future<void> _suspenderDaLista(Map<String, dynamic> pessoa) async {
    final id = pessoa['usuario_id'] as int?;
    if (id == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Desativar pessoa?'),
        content: Text(
          '${pessoa['nome'] ?? '—'} (${pessoa['login']})\n'
          'Perfis: ${((pessoa['perfis'] as List?) ?? []).join(', ')}\n'
          'Último uso: ${pessoa['ultimo_uso'] ?? '—'}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Desativar')),
        ],
      ),
    );
    if (ok != true) return;
    await _runPost('/admin/usuarios/$id/suspender', {
      'motivo': 'Suspenso via app — uso de app evidenciado',
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _GovernancaTab(loading: _loading, error: _error, data: _gov, onRefresh: _loadAll),
      _SessoesTab(
        loading: _loading,
        error: _error,
        data: _sessoes,
        onRefresh: _loadAll,
        onRevogar: _revogarToken,
        onSuspender: _suspenderDaLista,
      ),
      _AuditoriaTab(loading: _loading, error: _error, items: _auditoria, onRefresh: _loadAll),
      ModuleBrowser(perfil: 'admin', onAction: _handleAction),
    ];

    return ShellScaffold(
      selectedIndex: _tab,
      onDestinationSelected: (i) => setState(() => _tab = i),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.shield_outlined),
          selectedIcon: Icon(Icons.shield_rounded),
          label: 'Status',
        ),
        NavigationDestination(
          icon: Icon(Icons.people_alt_outlined),
          selectedIcon: Icon(Icons.people_alt_rounded),
          label: 'Sessões',
        ),
        NavigationDestination(
          icon: Icon(Icons.history_outlined),
          selectedIcon: Icon(Icons.history_rounded),
          label: 'Auditoria',
        ),
        NavigationDestination(
          icon: Icon(Icons.grid_view_outlined),
          selectedIcon: Icon(Icons.grid_view_rounded),
          label: 'Módulos',
        ),
      ],
      body: pages[_tab],
    );
  }
}

class _GovernancaTab extends StatelessWidget {
  const _GovernancaTab({
    required this.loading,
    required this.error,
    required this.data,
    required this.onRefresh,
  });

  final bool loading;
  final String? error;
  final Map<String, dynamic>? data;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (loading) return const LoadingPane(label: 'Carregando governança…');
    if (error != null) return ErrorPane(message: error!, onRetry: onRefresh);

    final habilitados = data?['apps_habilitados'] == true;
    final resumo = Map<String, dynamic>.from((data?['resumo'] as Map?) ?? {});

    return WorkspaceCanvas(
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          children: [
            WorkspaceHeader(
              title: 'Governança SME',
              subtitle: 'Controle municipal dos apps com evidência de uso.',
            ),
            EntityTile(
              leading: IconWell(
                icon: habilitados ? Icons.verified_outlined : Icons.gpp_bad_outlined,
                color: habilitados ? IEducarTheme.accentGreen : IEducarTheme.danger,
              ),
              title: habilitados ? 'Apps habilitados' : 'Apps bloqueados',
              subtitle: data?['mensagem']?.toString() ??
                  (habilitados
                      ? 'Município liberado para login mobile.'
                      : 'Login de apps indisponível até liberação.'),
              badge: habilitados ? 'on' : 'off',
              trailing: const SizedBox.shrink(),
            ),
            const SizedBox(height: 16),
            const SectionLabel('Indicadores'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                KpiChip(
                  label: 'Com app',
                  value: '${resumo['pessoas_com_app'] ?? 0}',
                  tone: KpiTone.accent,
                  icon: Icons.people_alt_outlined,
                ),
                KpiChip(
                  label: 'Tokens',
                  value: '${resumo['tokens'] ?? 0}',
                  tone: KpiTone.neutral,
                  icon: Icons.key_outlined,
                ),
                KpiChip(
                  label: 'Suspensos',
                  value: '${resumo['suspensos'] ?? 0}',
                  tone: KpiTone.warn,
                  icon: Icons.person_off_outlined,
                ),
                KpiChip(
                  label: 'Eventos',
                  value: '${resumo['eventos'] ?? 0}',
                  tone: KpiTone.neutral,
                  icon: Icons.history,
                ),
              ],
            ),
            const SizedBox(height: 16),
            EntityTile(
              leading: const IconWell(icon: Icons.hub_outlined),
              title: 'Alternar para Equipe',
              subtitle: 'Use o ícone de hub no topo para ir ao almox/biblioteca sem novo login.',
              trailing: const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessoesTab extends StatelessWidget {
  const _SessoesTab({
    required this.loading,
    required this.error,
    required this.data,
    required this.onRefresh,
    required this.onRevogar,
    required this.onSuspender,
  });

  final bool loading;
  final String? error;
  final Map<String, dynamic>? data;
  final Future<void> Function() onRefresh;
  final Future<void> Function(int id) onRevogar;
  final Future<void> Function(Map<String, dynamic> pessoa) onSuspender;

  @override
  Widget build(BuildContext context) {
    if (loading) return const LoadingPane(label: 'Carregando sessões…');
    if (error != null) return ErrorPane(message: error!, onRetry: onRefresh);

    final pessoas = ((data?['pessoas'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final tokens = ((data?['tokens'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    return WorkspaceCanvas(
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          children: [
            WorkspaceHeader(
              title: 'Quem usa o app',
              subtitle: 'Evidência de sessão antes de suspender ou revogar.',
            ),
            const SectionLabel('Pessoas ativas'),
            if (pessoas.isEmpty)
              const EmptyState(
                icon: Icons.people_outline,
                title: 'Nenhuma sessão ativa',
                message: 'Logins apps-* aparecerão assim que alguém entrar.',
              )
            else
              ...pessoas.map((p) {
                final perfis = ((p['perfis'] as List?) ?? []).join(', ');
                final devices = ((p['dispositivos'] as List?) ?? []).join(', ');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: EntityTile(
                    leading: const IconWell(icon: Icons.person_rounded),
                    title: p['nome']?.toString() ?? p['login']?.toString() ?? '—',
                    subtitle:
                        'Matrícula ${p['login']} · $perfis\nÚltimo uso: ${p['ultimo_uso'] ?? 'nunca'}\n$devices',
                    badge: '${p['tokens'] ?? 0} tok',
                    trailing: IconButton(
                      tooltip: 'Desativar',
                      icon: const Icon(Icons.person_off_outlined, color: IEducarTheme.danger),
                      onPressed: () => onSuspender(p),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 12),
            const SectionLabel('Tokens gerados'),
            if (tokens.isEmpty)
              EntityTile(
                leading: IconWell(icon: Icons.key_off_outlined, color: IEducarTheme.inkSoft),
                title: 'Sem tokens apps-*',
                subtitle: 'Aguarde o primeiro login mobile.',
                trailing: const SizedBox.shrink(),
              )
            else
              ...tokens.map((t) {
                final expirado = t['expirado'] == true;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: EntityTile(
                    leading: IconWell(
                      icon: Icons.key_rounded,
                      color: expirado ? IEducarTheme.inkSoft : IEducarTheme.brandBlue,
                    ),
                    title: '${t['nome'] ?? t['login']} · ${t['perfil'] ?? '?'}',
                    subtitle:
                        '#${t['id']} · ${t['dispositivo'] ?? t['name']}\nUso: ${t['last_used_at'] ?? 'nunca'}',
                    badge: expirado ? 'expirado' : 'ativo',
                    trailing: IconButton(
                      tooltip: 'Revogar',
                      onPressed: expirado ? null : () => onRevogar(t['id'] as int),
                      icon: const Icon(Icons.delete_outline_rounded),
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

class _AuditoriaTab extends StatelessWidget {
  const _AuditoriaTab({
    required this.loading,
    required this.error,
    required this.items,
    required this.onRefresh,
  });

  final bool loading;
  final String? error;
  final List<Map<String, dynamic>> items;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (loading) return const LoadingPane(label: 'Carregando auditoria…');
    if (error != null) return ErrorPane(message: error!, onRetry: onRefresh);

    return WorkspaceCanvas(
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          children: [
            WorkspaceHeader(
              title: 'Auditoria',
              subtitle: 'Trilha de bloqueios, suspensões e revogações.',
            ),
            if (items.isEmpty)
              const EmptyState(
                icon: Icons.history_toggle_off,
                title: 'Sem eventos',
                message: 'Ações de governança aparecerão nesta linha do tempo.',
              )
            else
              ...items.map((h) {
                final acao = h['acao']?.toString() ?? '—';
                final sensivel = acao.contains('bloquear') ||
                    acao.contains('suspender') ||
                    acao.contains('revogar');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: EntityTile(
                    leading: IconWell(
                      icon: Icons.history_rounded,
                      color: sensivel ? IEducarTheme.danger : IEducarTheme.accentGreen,
                    ),
                    title: acao,
                    subtitle:
                        '${h['created_at'] ?? '—'}\nAtor: ${h['ator_login'] ?? '—'} · Alvo: ${h['alvo_login'] ?? '—'}\n${h['detalhe'] ?? ''}',
                    trailing: const SizedBox.shrink(),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
