import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/brand.dart';
import '../../core/profile_modules.dart';
import 'module_navigator.dart';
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

  ModuleVisual _visualFor(ModuleItem m) {
    return ModuleVisual.forModule(id: m.id, path: m.path, fallbackIcon: m.icon);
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
          const WorkspaceHeader(
            title: 'Módulos',
            subtitle: 'Toque para abrir consulta, carrinho ou lançamentos.',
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
                      final visual = _visualFor(m);
                      return ModuleTile(
                        title: m.title,
                        subtitle: m.method == 'GET' ? m.subtitle : 'Ação · ${m.subtitle}',
                        icon: visual.icon,
                        accent: visual.color,
                        container: visual.container,
                        onTap: () => ModuleNavigator.open(
                          context,
                          ref,
                          m,
                          onAction: widget.onAction,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
