import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/session_store.dart';
import '../../core/theme.dart';
import '../shared/ui_kit.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _ctrl = TextEditingController(text: 'http://10.0.2.2');
  bool _loading = false;
  String? _error;
  Map<String, dynamic>? _status;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _validate() async {
    setState(() {
      _loading = true;
      _error = null;
      _status = null;
    });
    try {
      await ref.read(sessionProvider.notifier).setBaseUrl(_ctrl.text);
      final res = await ref.read(apiClientProvider).get('/auth/status');
      final data = Map<String, dynamic>.from(res.data as Map);
      if (data['apps_habilitados'] != true) {
        setState(() {
          _error = (data['mensagem'] as String?) ?? 'Apps desabilitados neste município.';
          _status = data;
        });
        return;
      }
      setState(() => _status = data);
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
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 56,
                  height: 56,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: IEducarTheme.line),
                  ),
                  child: SvgPicture.asset('assets/brand/i-educar-fav.svg'),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Conectar à rede',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Informe a URL do i-Educar da sua SME. O mesmo endereço do portal web.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 28),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _ctrl,
                        keyboardType: TextInputType.url,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'URL do sistema',
                          hintText: 'https://ieducar.municipio.gov.br',
                          prefixIcon: Icon(Icons.link_rounded),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _loading ? null : _validate,
                        child: _loading
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Continuar'),
                      ),
                    ],
                  ),
                ),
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
              if (_status != null && _error == null) ...[
                const SizedBox(height: 16),
                EntityTile(
                  leading: const IconWell(icon: Icons.check_circle_outline, color: IEducarTheme.accentGreen),
                  title: 'Município liberado',
                  subtitle: 'API de apps respondendo.',
                  trailing: const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
