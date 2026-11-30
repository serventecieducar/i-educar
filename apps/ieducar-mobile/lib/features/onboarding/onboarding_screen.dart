import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/app_environments.dart';
import '../../core/brand.dart';
import '../../core/session_store.dart';
import '../../core/theme.dart';
import '../shared/ui_kit.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  bool _loading = false;
  String? _selectedId;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Único ambiente disponível hoje → pré-seleciona Modelo.
    if (kAppEnvironments.length == 1) {
      _selectedId = kAppEnvironments.first.id;
    }
  }

  Future<void> _continuar() async {
    AppEnvironment? env;
    for (final e in kAppEnvironments) {
      if (e.id == _selectedId) {
        env = e;
        break;
      }
    }
    if (env == null) {
      setState(() => _error = 'Escolha um ambiente para continuar.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(sessionProvider.notifier).setBaseUrl(env.baseUrl);
      final res = await ref.read(apiClientProvider).get('/auth/status');
      final data = Map<String, dynamic>.from(res.data as Map);
      if (data['apps_habilitados'] != true) {
        setState(() {
          _error = (data['mensagem'] as String?) ?? 'Apps desabilitados neste município.';
        });
        return;
      }
      if (mounted) context.go('/login');
    } on DioException catch (e) {
      setState(() {
        _error = e.message ?? 'Não foi possível contatar o servidor.';
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WorkspaceCanvas(
        padding: EdgeInsets.zero,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: BrandMark(size: 64),
              ),
              const SizedBox(height: 24),
              Text(
                'Escolher ambiente',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Selecione a rede i-Educar. O ${AppBrand.name} conecta na Apps-API do ambiente escolhido.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 28),
              const SectionLabel('Ambientes'),
              ...kAppEnvironments.map((env) {
                final selected = _selectedId == env.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: EntityTile(
                    leading: IconWell(
                      icon: Icons.apartment_rounded,
                      color: selected ? IEducarTheme.brandBlue : IEducarTheme.inkSoft,
                    ),
                    title: env.name,
                    subtitle: '${env.subtitle}\n${env.baseUrl}',
                    badge: selected ? 'Selecionado' : null,
                    onTap: _loading
                        ? null
                        : () => setState(() {
                              _selectedId = env.id;
                              _error = null;
                            }),
                    trailing: Icon(
                      selected ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: selected ? IEducarTheme.brandBlue : IEducarTheme.inkSoft,
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _loading || _selectedId == null ? null : _continuar,
                child: _loading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Continuar'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                EntityTile(
                  leading: const IconWell(icon: Icons.error_outline, color: IEducarTheme.danger),
                  title: 'Não conectou',
                  subtitle: _error,
                  trailing: const SizedBox.shrink(),
                ),
              ],
              const SizedBox(height: 24),
              Text(
                '${AppBrand.name} ${AppBrand.version} · Ecossistema ${AppBrand.ecossistema}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: IEducarTheme.inkSoft,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
