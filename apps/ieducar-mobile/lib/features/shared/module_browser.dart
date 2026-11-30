import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/profile_modules.dart';
import '../../core/theme.dart';
import '../familia/busca_ativa_screen.dart';
import 'module_workspace_screen.dart';
import 'ui_kit.dart';

/// Hub de módulos — abre telas de uso e ações (não JSON).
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
    if (m.method != 'GET') return IEducarTheme.accentGreen;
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
            subtitle: 'Consulta e operações conforme a permissão do seu perfil.',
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
                ? const EmptyState(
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
                        subtitle: m.method == 'GET' ? m.subtitle : 'Ação · ${m.subtitle}',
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
    // Telas dedicadas de escrita/fluxo
    if (m.path.contains('busca-ativa')) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const BuscaAtivaScreen()),
      );
      return;
    }

    if (widget.onAction != null && m.action != null) {
      await widget.onAction!(m);
      return;
    }

    if (m.method != 'GET') {
      if (widget.onAction != null) {
        await widget.onAction!(m);
        return;
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Abra pelo painel do ambiente para executar: ${m.title}')),
      );
      return;
    }

    await Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => ModuleWorkspaceScreen(item: m),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      ),
    );
  }
}
