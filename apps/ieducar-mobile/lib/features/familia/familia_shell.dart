import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/session_store.dart';
import '../shared/module_browser.dart';
import '../shared/shell_scaffold.dart';
import 'busca_ativa_screen.dart';
import 'familia_home_tab.dart';

class FamiliaShell extends ConsumerStatefulWidget {
  const FamiliaShell({super.key});

  @override
  ConsumerState<FamiliaShell> createState() => _FamiliaShellState();
}

class _FamiliaShellState extends ConsumerState<FamiliaShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final perfil = ref.watch(sessionProvider).perfil;
    final pages = [
      const FamiliaHomeTab(),
      ModuleBrowser(
        perfil: perfil ?? 'familia',
        onAction: (item) async {
          if (item.action == 'filhos') {
            setState(() => _index = 0);
            return;
          }
          if (item.id == 'busca_ativa' || item.path.contains('busca-ativa')) {
            await Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const BuscaAtivaScreen()),
            );
          }
        },
      ),
    ];

    return ShellScaffold(
      selectedIndex: _index,
      onDestinationSelected: (i) => setState(() => _index = i),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Início',
        ),
        NavigationDestination(
          icon: Icon(Icons.grid_view_outlined),
          selectedIcon: Icon(Icons.grid_view_rounded),
          label: 'Módulos',
        ),
      ],
      body: pages[_index],
    );
  }
}
