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
import '../shared/ui_kit.dart';

/// Pós-login: escolher o ambiente (família, professor, equipe, admin) e entrar.
class AmbientesScreen extends ConsumerStatefulWidget {
  const AmbientesScreen({super.key});

  @override
  ConsumerState<AmbientesScreen> createState() => _AmbientesScreenState();
}

class _AmbientesScreenState extends ConsumerState<AmbientesScreen> {
  bool _busy = false;
  String? _entering;

  Future<void> _entrar(String perfil) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _entering = perfil;
    });
    final session = ref.read(sessionProvider);
    try {
      if (session.perfil != perfil) {
        final res = await ref.read(apiClientProvider).post('/auth/trocar-perfil', data: {
          'perfil': perfil,
          'device_name': session.deviceName,
        });
        final data = Map<String, dynamic>.from(res.data as Map);
        final user = data['user'] as Map?;
        final elegiveis = ((data['perfis_elegiveis'] as List?) ?? session.perfisElegiveis)
            .map((e) => e.toString())
            .toList();
        await ref.read(sessionProvider.notifier).setSession(
              token: data['token'] as String,
              perfil: data['perfil'] as String? ?? perfil,
              userName: user?['nome'] as String? ?? session.userName,
              perfisElegiveis: elegiveis,
            );
      }
      if (mounted) context.go(ProfileModules.homeRoute(perfil));
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Falha ao abrir ambiente')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _entering = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    var ambientes = session.perfisElegiveis;
    if (ambientes.isEmpty && session.perfil != null) {
      ambientes = [session.perfil!];
    }

    return Scaffold(
      body: WorkspaceCanvas(
        padding: EdgeInsets.zero,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: IEducarTheme.line),
                    ),
                    child: SvgPicture.asset('assets/brand/i-educar-fav.svg'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppBrand.name, style: Theme.of(context).textTheme.titleLarge),
                        Text(
                          session.userName ?? 'Escolha o ambiente',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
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
                ],
              ),
              const SizedBox(height: 28),
              WorkspaceHeader(
                title: 'Ambientes',
                subtitle: 'Toque para entrar e usar o sistema daquele perfil.',
              ),
              if (ambientes.isEmpty)
                const EmptyState(
                  icon: Icons.apps_outage,
                  title: 'Nenhum ambiente disponível',
                  message: 'Sua conta não tem perfil elegível neste município.',
                )
              else
                ...ambientes.map((p) {
                  final meta = _meta(p);
                  final loading = _entering == p;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Material(
                      color: IEducarTheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: const BorderSide(color: IEducarTheme.line),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _busy ? null : () => _entrar(p),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              IconWell(icon: meta.icon, color: meta.color, size: 52),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(meta.title, style: Theme.of(context).textTheme.titleMedium),
                                    const SizedBox(height: 4),
                                    Text(meta.subtitle, style: Theme.of(context).textTheme.bodySmall),
                                  ],
                                ),
                              ),
                              if (loading)
                                const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.2),
                                )
                              else
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  color: IEducarTheme.inkSoft.withValues(alpha: 0.7),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  ({String title, String subtitle, IconData icon, Color color}) _meta(String p) {
    switch (p) {
      case 'professor':
        return (
          title: 'Professor',
          subtitle: 'Turmas, chamada, notas e conteúdos',
          icon: Icons.school_rounded,
          color: IEducarTheme.brandBlue,
        );
      case 'equipe':
        return (
          title: 'Equipe técnica',
          subtitle: 'Almoxarifado, biblioteca e ACT',
          icon: Icons.inventory_2_rounded,
          color: const Color(0xFF3D4F6F),
        );
      case 'admin':
        return (
          title: 'Admin SME',
          subtitle: 'Governança, sessões e auditoria',
          icon: Icons.admin_panel_settings_rounded,
          color: IEducarTheme.danger,
        );
      case 'familia':
      default:
        return (
          title: 'Família',
          subtitle: 'Filhos, frequência, reuniões e serviços',
          icon: Icons.family_restroom_rounded,
          color: IEducarTheme.accentGreen,
        );
    }
  }
}
