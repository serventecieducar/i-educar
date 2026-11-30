/// Ambientes i-Educar disponíveis no SGE-ECO (sem digitar URL).
class AppEnvironment {
  const AppEnvironment({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.baseUrl,
  });

  final String id;
  final String name;
  final String subtitle;
  final String baseUrl;
}

/// Catálogo fixo do app. Ampliar conforme novos municípios com Apps-API.
const kAppEnvironments = <AppEnvironment>[
  AppEnvironment(
    id: 'modelo',
    name: 'Modelo',
    subtitle: 'Laguna · ambiente modelo LibreCode',
    baseUrl: 'https://ieducar-laguna.librecode.coop',
  ),
];

AppEnvironment? environmentByUrl(String? url) {
  if (url == null || url.isEmpty) return null;
  final n = url.trim().replaceAll(RegExp(r'/+$'), '');
  for (final e in kAppEnvironments) {
    if (e.baseUrl.replaceAll(RegExp(r'/+$'), '') == n) return e;
  }
  return null;
}
