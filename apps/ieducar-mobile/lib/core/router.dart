import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/admin_shell.dart';
import '../features/ambientes/ambientes_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/equipe/equipe_shell.dart';
import '../features/familia/familia_shell.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/professor/professor_shell.dart';
import '../features/splash/splash_screen.dart';
import 'session_store.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(sessionProvider);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: _SessionListenable(ref),
    redirect: (context, state) {
      if (!session.ready) {
        return state.matchedLocation == '/splash' ? null : '/splash';
      }
      final loc = state.matchedLocation;
      if (!session.hasUrl) {
        return loc == '/onboarding' ? null : '/onboarding';
      }
      if (!session.isLoggedIn) {
        if (loc == '/login' || loc == '/onboarding') return null;
        return '/login';
      }
      // Após login: sempre o hub de ambientes (não cair direto no admin).
      if (loc == '/splash' || loc == '/login' || loc == '/onboarding') {
        return '/ambientes';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/ambientes', builder: (_, __) => const AmbientesScreen()),
      GoRoute(path: '/familia', builder: (_, __) => const FamiliaShell()),
      GoRoute(path: '/professor', builder: (_, __) => const ProfessorShell()),
      GoRoute(path: '/equipe', builder: (_, __) => const EquipeShell()),
      GoRoute(path: '/admin', builder: (_, __) => const AdminShell()),
    ],
  );
});

class _SessionListenable extends ChangeNotifier {
  _SessionListenable(this._ref) {
    _ref.listen(sessionProvider, (_, __) => notifyListeners());
  }

  final Ref _ref;
}
