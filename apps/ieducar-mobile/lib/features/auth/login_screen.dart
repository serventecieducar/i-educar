import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/brand.dart';
import '../../core/session_store.dart';
import '../../core/theme.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _login = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final session = ref.read(sessionProvider);
    try {
      // Sem "perfil": o backend escolhe pelo vínculo real do usuário.
      final res = await ref.read(apiClientProvider).post('/auth/login', data: {
        'login': _login.text.trim(),
        'password': _password.text,
        'device_name': session.deviceName ?? 'flutter-device',
      });
      final data = Map<String, dynamic>.from(res.data as Map);
      final user = data['user'] as Map?;
      final perfil = data['perfil'] as String? ?? 'familia';
      final elegiveis = ((data['perfis_elegiveis'] as List?) ?? [])
          .map((e) => e.toString())
          .toList();
      await ref.read(sessionProvider.notifier).setSession(
            token: data['token'] as String,
            perfil: perfil,
            userName: user?['name'] as String? ?? user?['nome'] as String?,
            perfisElegiveis: elegiveis,
          );
      try {
        await ref.read(apiClientProvider).post('/devices', data: {
          'device_name': session.deviceName,
          'platform': 'android',
          'push_token': 'debug-${session.deviceName}',
        });
      } catch (_) {}
      if (mounted) {
        // Hub de ambientes: usuário escolhe família/professor/equipe/admin.
        context.go('/ambientes');
      }
    } on DioException catch (e) {
      final body = e.response?.data;
      String? msg;
      if (body is Map) {
        msg = body['message'] as String?;
        final code = body['code'] as String?;
        if (code == 'forbidden_perfil' || code == 'no_eligible_perfil') {
          final elegiveis = (body['perfis_elegiveis'] as List?)?.join(', ');
          if (elegiveis != null && elegiveis.isNotEmpty) {
            msg = '${msg ?? 'Acesso negado'} (perfis: $elegiveis)';
          }
        }
      }
      setState(() => _error = msg ?? e.message ?? 'Falha no login');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/login-fundo-educacional.jpg',
            fit: BoxFit.cover,
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: 0.48),
                  const Color(0xFFF0F4F1).withValues(alpha: 0.72),
                  const Color(0xFFE8EEEA).withValues(alpha: 0.88),
                ],
              ),
            ),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () async {
                      await ref.read(sessionProvider.notifier).resetAll();
                      if (context.mounted) context.go('/onboarding');
                    },
                    child: const Text('Trocar URL', style: TextStyle(color: IEducarTheme.linkBlue)),
                  ),
                ),
                const SizedBox(height: 8),
                Column(
                  children: [
                    SvgPicture.asset(
                      'assets/brand/i-educar-fav.svg',
                      width: 72,
                      height: 72,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      AppBrand.name,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: IEducarTheme.textTitle,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Secretaria Municipal de Educação',
                      style: TextStyle(fontSize: 13, color: IEducarTheme.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Credenciais',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: IEducarTheme.linkBlue,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Acesse sua conta',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: IEducarTheme.textTitle,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Matrícula e senha dos servidores da rede municipal.',
                        style: TextStyle(fontSize: 13, color: IEducarTheme.textMuted, height: 1.35),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _login,
                        decoration: const InputDecoration(labelText: 'Matrícula'),
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.username],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _password,
                        decoration: InputDecoration(
                          labelText: 'Senha',
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _obscure = !_obscure),
                            icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                            tooltip: 'Mostrar ou ocultar senha',
                          ),
                        ),
                        obscureText: _obscure,
                        onSubmitted: (_) => _submit(),
                        autofillHints: const [AutofillHints.password],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.lock_outline, size: 14, color: Colors.grey.shade600),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Acesso interno da SME — use a matrícula institucional.',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: _loading ? null : _submit,
                        child: _loading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Entrar'),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          _error!,
                          style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 13),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Text(
                        session.baseUrl ?? '',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  '${AppBrand.name} ${AppBrand.version} · Ecossistema ${AppBrand.ecossistema}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: IEducarTheme.textMuted.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
