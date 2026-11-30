import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/profile_modules.dart';
import '../../core/theme.dart';
import 'ui_kit.dart';

/// Hub de módulos estilo ERP — grade pesquisável com navegação fluida.
class ModuleBrowser extends ConsumerStatefulWidget {
  const ModuleBrowser({
    super.key,
    required this.perfil,
    this.onAction,
  });

  final String? perfil;
  final Future<void> Function(ModuleItem item)? onAction;

  @override
  ConsumerState<ModuleBrowser> createState() => _ModuleBrowserState();
}

class _ModuleBrowserState extends ConsumerState<ModuleBrowser> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Color _accentFor(ModuleItem m) {
    final id = m.id;
    if (id.contains('bloquear') || id.contains('suspender')) return IEducarTheme.danger;
    if (id.contains('liberar') || id.contains('reativar') || id.contains('ok')) {
      return IEducarTheme.accentGreen;
    }
    if (id.contains('almox') || id.contains('qr')) return const Color(0xFF3D4F6F);
    if (id.contains('biblioteca') || id.contains('conteudo')) return const Color(0xFF0F766E);
    return IEducarTheme.brandBlue;
  }

  @override
  Widget build(BuildContext context) {
    final modules = ProfileModules.forPerfil(widget.perfil)
        .where((m) {
          if (_query.isEmpty) return true;
          final q = _query.toLowerCase();
          return m.title.toLowerCase().contains(q) ||
              m.subtitle.toLowerCase().contains(q) ||
              m.id.toLowerCase().contains(q);
        })
        .toList();

    return WorkspaceCanvas(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WorkspaceHeader(
            title: 'Módulos',
            subtitle: 'Navegue entre sistemas do perfil ${ProfileModules.label(widget.perfil)}.',
          ),
          TextField(
            controller: _search,
            onChanged: (v) => setState(() => _query = v.trim()),
            decoration: InputDecoration(
              hintText: 'Buscar módulo…',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: modules.isEmpty
                ? EmptyState(
                    icon: Icons.grid_view_rounded,
                    title: 'Nenhum módulo encontrado',
                    message: 'Ajuste a busca ou volte ao painel principal.',
                  )
                : GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.05,
                    ),
                    itemCount: modules.length,
                    itemBuilder: (_, i) {
                      final m = modules[i];
                      return ModuleTile(
                        title: m.title,
                        subtitle: m.subtitle,
                        icon: m.icon,
                        accent: _accentFor(m),
                        onTap: () => _open(context, m),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, ModuleItem m) async {
    if (widget.onAction != null && m.action != null) {
      await widget.onAction!(m);
      return;
    }
    if (m.method != 'GET') {
      if (widget.onAction != null) await widget.onAction!(m);
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final res = await ref.read(apiClientProvider).get(m.path);
      if (!context.mounted) return;
      Navigator.pop(context);
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          minChildSize: 0.4,
          maxChildSize: 0.94,
          builder: (_, ctrl) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: ListView(
              controller: ctrl,
              children: [
                WorkspaceHeader(
                  title: m.title,
                  subtitle: m.path,
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: IEducarTheme.surfaceMuted,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: IEducarTheme.line),
                  ),
                  child: SelectableText(
                    res.data.toString(),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                          color: IEducarTheme.ink,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } on DioException catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Erro')),
        );
      }
    }
  }
}
