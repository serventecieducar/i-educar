import 'package:dio/dio.dart';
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
          if (session.podeTrocarPerfil)
            IconButton(
              tooltip: 'Trocar sistema / perfil',
              onPressed: () => _trocarPerfil(context, ref),
              icon: const Icon(Icons.hub_outlined),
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

  Future<void> _trocarPerfil(BuildContext context, WidgetRef ref) async {
    final session = ref.read(sessionProvider);
    final escolhido = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const WorkspaceHeader(
                title: 'Alternar sistema',
                subtitle: 'Mesma conta, outro módulo operacional — troca fluida de perfil.',
              ),
              ...session.perfisElegiveis.map((p) {
                final atual = p == session.perfil;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: EntityTile(
                    title: ProfileModules.label(p),
                    subtitle: atual ? 'Em uso agora' : 'Abrir workspace $p',
                    badge: atual ? 'atual' : null,
                    leading: IconWell(
                      icon: _iconFor(p),
                      color: atual ? IEducarTheme.accentGreen : IEducarTheme.brandBlue,
                    ),
                    onTap: atual ? null : () => Navigator.pop(ctx, p),
                    trailing: atual
                        ? const Icon(Icons.check_circle, color: IEducarTheme.accentGreen)
                        : null,
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
    if (escolhido == null || !context.mounted) return;

    try {
      final res = await ref.read(apiClientProvider).post('/auth/trocar-perfil', data: {
        'perfil': escolhido,
        'device_name': session.deviceName,
      });
      final data = Map<String, dynamic>.from(res.data as Map);
      final user = data['user'] as Map?;
      final elegiveis = ((data['perfis_elegiveis'] as List?) ?? session.perfisElegiveis)
          .map((e) => e.toString())
          .toList();
      await ref.read(sessionProvider.notifier).setSession(
            token: data['token'] as String,
            perfil: data['perfil'] as String? ?? escolhido,
            userName: user?['nome'] as String? ?? session.userName,
            perfisElegiveis: elegiveis,
          );
      if (context.mounted) {
        context.go(ProfileModules.homeRoute(data['perfil'] as String? ?? escolhido));
      }
    } on DioException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Falha ao trocar perfil')),
        );
      }
    }
  }

  IconData _iconFor(String p) {
    switch (p) {
      case 'admin':
        return Icons.admin_panel_settings_outlined;
      case 'professor':
        return Icons.school_outlined;
      case 'equipe':
        return Icons.inventory_2_outlined;
      default:
        return Icons.family_restroom_outlined;
    }
  }
}
