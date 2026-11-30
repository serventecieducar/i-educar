import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/profile_modules.dart';
import '../../core/theme.dart';
import '../equipe/biblioteca_ops_screen.dart';
import '../equipe/pedido_detail_screen.dart';
import '../familia/busca_ativa_screen.dart';
import 'module_navigator.dart';
import 'ui_kit.dart';

/// Abre um módulo GET com UI de uso (listas/cards) e navegação para ações.
class ModuleWorkspaceScreen extends ConsumerStatefulWidget {
  const ModuleWorkspaceScreen({
    super.key,
    required this.item,
  });

  final ModuleItem item;

  @override
  ConsumerState<ModuleWorkspaceScreen> createState() => _ModuleWorkspaceScreenState();
}

class _ModuleWorkspaceScreenState extends ConsumerState<ModuleWorkspaceScreen> {
  bool _loading = true;
  String? _error;
  dynamic _payload;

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
    try {
      final res = await ref.read(apiClientProvider).get(widget.item.path);
      setState(() => _payload = res.data);
    } on DioException catch (e) {
      setState(() => _error = e.response?.data?.toString() ?? e.message ?? 'Erro');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _onRowTap(_Row row) async {
    final path = widget.item.path;
    final id = row.id;
    if (path.startsWith('/equipe/almox/pedidos') && id != null) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PedidoDetailScreen(pedidoId: id)),
      );
      await _load();
      return;
    }
    if (path.contains('biblioteca/emprestimos')) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => BibliotecaOpsScreen(emprestimoId: id)),
      );
      await _load();
      return;
    }
    if (path.contains('busca-ativa/processos')) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => BuscaAtivaScreen(processoId: id)),
      );
      await _load();
      return;
    }
    if (path.contains('reunioes') && id != null) {
      try {
        await ref.read(apiClientProvider).post('/familia/reunioes/$id/confirmar');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Presença confirmada')),
        );
        await _load();
      } on DioException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Erro')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final writableHint = widget.item.path.contains('almox/pedidos')
        ? 'Toque em um pedido para fechar, separar, trânsito, assinar ou ver QR.'
        : widget.item.path.contains('biblioteca/emprestimos')
            ? 'Toque para emprestar obras ou registrar devolução.'
            : widget.item.path.contains('busca-ativa')
                ? 'Toque em um processo para registrar acompanhamento.'
                : widget.item.subtitle;

    final almox = widget.item.path.contains('almox/pedidos');
    final biblio = widget.item.path.contains('biblioteca/emprestimos');

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.item.title),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: almox
          ? FloatingActionButton.extended(
              onPressed: () async {
                await ModuleNavigator.abrirCarrinho(context, ref);
                await _load();
              },
              icon: const Icon(Icons.shopping_cart_checkout_rounded),
              label: const Text('Novo carrinho'),
            )
          : biblio
              ? FloatingActionButton.extended(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const BibliotecaOpsScreen()),
                    );
                    await _load();
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Emprestar'),
                )
              : null,
      body: _loading
          ? const LoadingPane()
          : _error != null
              ? ErrorPane(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: WorkspaceCanvas(
                    child: _ModuleBody(
                      title: widget.item.title,
                      subtitle: writableHint,
                      payload: _payload,
                      onRowTap: _onRowTap,
                    ),
                  ),
                ),
    );
  }
}

class _ModuleBody extends StatelessWidget {
  const _ModuleBody({
    required this.title,
    required this.subtitle,
    required this.payload,
    required this.onRowTap,
  });

  final String title;
  final String subtitle;
  final dynamic payload;
  final Future<void> Function(_Row row) onRowTap;

  @override
  Widget build(BuildContext context) {
    final rows = _flatten(payload);

    return ListView(
      children: [
        WorkspaceHeader(title: title, subtitle: subtitle),
        if (rows.isEmpty)
          const EmptyState(
            icon: Icons.inbox_outlined,
            title: 'Sem registros',
            message: 'Nada para exibir neste módulo no momento.',
          )
        else
          ...rows.expand((r) {
            if (r.isSection) {
              return [
                SectionLabel(r.title),
                ...r.children.map((c) => _tile(c)),
              ];
            }
            return [_tile(r)];
          }),
      ],
    );
  }

  Widget _tile(_Row r) {
    final tappable = r.id != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: EntityTile(
        leading: IconWell(
          icon: r.icon ?? Icons.folder_open_rounded,
          color: tappable ? IEducarTheme.brandBlue : IEducarTheme.inkSoft,
        ),
        title: r.title,
        subtitle: r.subtitle,
        badge: r.badge,
        onTap: tappable ? () => onRowTap(r) : null,
        trailing: tappable
            ? Icon(Icons.chevron_right, color: IEducarTheme.inkSoft.withValues(alpha: 0.6))
            : const SizedBox.shrink(),
      ),
    );
  }
}

class _Row {
  _Row({
    required this.title,
    this.subtitle,
    this.badge,
    this.icon,
    this.id,
    this.children = const [],
    this.isSection = false,
  });

  final String title;
  final String? subtitle;
  final String? badge;
  final IconData? icon;
  final int? id;
  final List<_Row> children;
  final bool isSection;
}

List<_Row> _flatten(dynamic payload) {
  if (payload == null) return [];

  if (payload is List) {
    return payload.asMap().entries.map((e) => _fromAny(e.value, fallback: 'Item ${e.key + 1}')).toList();
  }

  if (payload is Map) {
    final map = Map<String, dynamic>.from(payload);
    final listKeys = [
      'data',
      'itens',
      'items',
      'pedidos',
      'turmas',
      'filhos',
      'reunioes',
      'processos',
      'emprestimos',
      'alertas',
      'pessoas',
      'tokens',
    ];
    for (final k in listKeys) {
      if (map[k] is List) {
        final list = map[k] as List;
        final extras = map.entries
            .where((e) => e.key != k && e.value is! List && e.value is! Map)
            .map((e) => _Row(title: _label(e.key), subtitle: '${e.value}', icon: Icons.info_outline))
            .toList();
        final items = list.asMap().entries.map((e) => _fromAny(e.value, fallback: 'Registro ${e.key + 1}')).toList();
        if (extras.isEmpty) return items;
        return [
          _Row(title: 'Resumo', isSection: true, children: extras),
          _Row(title: _label(k), isSection: true, children: items),
        ];
      }
    }

    final scalar = <_Row>[];
    final nested = <_Row>[];
    map.forEach((key, value) {
      if (value is Map || value is List) {
        nested.add(_Row(title: _label(key), isSection: true, children: _flatten(value)));
      } else {
        scalar.add(_Row(title: _label(key), subtitle: '$value', icon: Icons.tag_rounded));
      }
    });
    return [...scalar, ...nested];
  }

  return [_Row(title: payload.toString())];
}

_Row _fromAny(dynamic value, {required String fallback}) {
  if (value is Map) {
    final m = Map<String, dynamic>.from(value);
    final title = _firstString(m, [
          'nome',
          'titulo',
          'title',
          'name',
          'login',
          'matricula',
          'descricao',
          'status',
          'acao',
        ]) ??
        fallback;
    final parts = <String>[];
    for (final k in [
      'status',
      'data',
      'ano',
      'local',
      'perfil',
      'tipo',
      'escola',
      'turma',
      'mensagem',
      'detalhe',
      'created_at',
      'ultimo_uso',
    ]) {
      if (m[k] != null && m[k].toString().isNotEmpty && m[k].toString() != title) {
        parts.add('${_label(k)}: ${m[k]}');
      }
    }
    if (parts.isEmpty) {
      m.forEach((k, v) {
        if (v is! Map && v is! List && parts.length < 4 && '$v' != title) {
          parts.add('${_label(k)}: $v');
        }
      });
    }
    final rawId = m['id'] ?? m['aluno_id'] ?? m['turma_id'] ?? m['pedido_id'] ?? m['usuario_id'];
    final id = rawId is int ? rawId : int.tryParse('$rawId');
    return _Row(
      title: title,
      subtitle: parts.isEmpty ? null : parts.join(' · '),
      badge: id != null ? '#$id' : null,
      id: id,
      icon: Icons.article_outlined,
    );
  }
  return _Row(title: value?.toString() ?? fallback);
}

String? _firstString(Map<String, dynamic> m, List<String> keys) {
  for (final k in keys) {
    final v = m[k];
    if (v != null && v.toString().trim().isNotEmpty) return v.toString();
  }
  return null;
}

String _label(String key) {
  return key
      .replaceAll('_', ' ')
      .replaceAll('-', ' ')
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');
}
