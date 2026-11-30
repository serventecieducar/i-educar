import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/session_store.dart';
import '../shared/module_browser.dart';
import '../shared/shell_scaffold.dart';
import 'lancamento_fila.dart';
import 'professor_conteudos_tab.dart';
import 'professor_turmas_tab.dart';

class ProfessorShell extends ConsumerStatefulWidget {
  const ProfessorShell({super.key});

  @override
  ConsumerState<ProfessorShell> createState() => _ProfessorShellState();
}

class _ProfessorShellState extends ConsumerState<ProfessorShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      LancamentoFila.esvaziar(ref.read(apiClientProvider));
    });
  }

  @override
  Widget build(BuildContext context) {
    final perfil = ref.watch(sessionProvider).perfil;
    final pages = [
      const ProfessorTurmasTab(),
      const ProfessorConteudosTab(),
      ModuleBrowser(
        perfil: perfil ?? 'professor',
        onAction: (item) async {
          switch (item.action) {
            case 'turmas':
              setState(() => _index = 0);
            case 'conteudos':
              setState(() => _index = 1);
            case 'chamada':
            case 'notas':
              setState(() => _index = 0);
            default:
              break;
          }
        },
      ),
    ];

    return ShellScaffold(
      selectedIndex: _index,
      onDestinationSelected: (i) => setState(() => _index = i),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.class_outlined),
          selectedIcon: Icon(Icons.class_rounded),
          label: 'Turmas',
        ),
        NavigationDestination(
          icon: Icon(Icons.menu_book_outlined),
          selectedIcon: Icon(Icons.menu_book_rounded),
          label: 'Conteúdos',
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
