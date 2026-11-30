import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/brand.dart';
import '../../core/profile_modules.dart';
import '../../core/session_store.dart';
import '../../core/theme.dart';
import 'ui_kit.dart';

class ShellScaffold extends ConsumerWidget {
  const ShellScaffold({
    super.key,
    required this.body,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.actions,
    this.floatingActionButton,
  });

  final Widget body;
  final List<NavigationDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<Widget>? actions;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final perfil = session.perfil;

    return Scaffold(
      extendBody: false,
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: IEducarTheme.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: IEducarTheme.line),
              ),
              child: SvgPicture.asset('assets/brand/i-educar-fav.svg'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.userName?.isNotEmpty == true ? session.userName! : AppBrand.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      ProfileModules.label(perfil),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ambientes',
            onPressed: () => context.go('/ambientes'),
            icon: const Icon(Icons.apps_rounded),
          ),
          ...?actions,
          IconButton(
            tooltip: 'Sair',
            onPressed: () async {
              try {
                await ref.read(apiClientProvider).post('/auth/logout');
              } catch (_) {}
              await ref.read(sessionProvider.notifier).clearSession();
              if (context.mounted) context.go('/login');
            },
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: WorkspaceFade(
        slotKey: selectedIndex,
        child: body,
      ),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: Material(
        color: IEducarTheme.surface,
        elevation: 0,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Divider(height: 1),
              NavigationBar(
                selectedIndex: selectedIndex,
                onDestinationSelected: onDestinationSelected,
                destinations: destinations,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
