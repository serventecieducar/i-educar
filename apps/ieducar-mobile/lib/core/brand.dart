import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Nome e marca visual do aplicativo (launcher, splash, shells).
/// Logo oficial: https://i-educar.github.io/assets/img/brand-mark.svg
class AppBrand {
  static const String name = 'SGE - ECO';
  static const String tagline = 'Sistema de Gestão Educacional';

  /// Alinhado a `pubspec.yaml` → `version: 2.5.4+254`.
  static const String version = '2.5.4';
  static const int buildNumber = 254;

  /// Linha de produto no servidor (rodapé web / auth/status).
  static const String ecossistema = '3.0';

  static const String markSvg = 'assets/brand/brand-mark.svg';
  static const String markPng = 'assets/brand/brand-mark.png';
  static const String markUrl = 'https://i-educar.github.io/assets/img/brand-mark.svg';

  /// Paleta extraída do brand-mark (órbita / satélites).
  static const Color teal = Color(0xFF1BB598);
  static const Color tealDeep = Color(0xFF0C6A5B);
  static const Color tealMark = Color(0xFF0E7F6C);
  static const Color foam = Color(0xFFF4FFFB);
  static const Color mint = Color(0xFFD8F1EA);
  static const Color sand = Color(0xFFF5EAD0);
  static const Color sandInk = Color(0xFF8A5A1E);
}

/// Logo oficial i-Educar (brand-mark) com fallback PNG.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 56,
    this.radius,
  });

  final double size;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final r = radius ?? (size * 0.23);
    return ClipRRect(
      borderRadius: BorderRadius.circular(r),
      child: SizedBox(
        width: size,
        height: size,
        child: SvgPicture.asset(
          AppBrand.markSvg,
          fit: BoxFit.cover,
          placeholderBuilder: (_) => Image.asset(
            AppBrand.markPng,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}

/// Cores e ícones de domínio alinhados aos satélites do brand-mark.
class ModuleVisual {
  const ModuleVisual({
    required this.color,
    required this.container,
    required this.icon,
  });

  final Color color;
  final Color container;
  final IconData icon;

  /// Resolve visual por id/path do módulo.
  static ModuleVisual forModule({
    required String id,
    required String path,
    IconData? fallbackIcon,
  }) {
    final key = '${id}_$path'.toLowerCase();

    if (key.contains('diario') || key.contains('conteudo') || key.contains('chamada') || key.contains('nota')) {
      return ModuleVisual(
        color: AppBrand.sandInk,
        container: AppBrand.sand,
        icon: fallbackIcon ?? Icons.menu_book_rounded,
      );
    }
    if (key.contains('familia') || key.contains('filho') || key.contains('reuniao') || key.contains('uniforme')) {
      return ModuleVisual(
        color: AppBrand.tealMark,
        container: AppBrand.foam,
        icon: fallbackIcon ?? Icons.family_restroom_rounded,
      );
    }
    if (key.contains('transporte') || key.contains('fila') || key.contains('cardapio') || key.contains('busca')) {
      return ModuleVisual(
        color: AppBrand.tealDeep,
        container: AppBrand.mint,
        icon: fallbackIcon ?? Icons.directions_bus_rounded,
      );
    }
    if (key.contains('almox') || key.contains('qr') || key.contains('estoque') || key.contains('saldo')) {
      return ModuleVisual(
        color: const Color(0xFF3D4F6F),
        container: const Color(0xFFE8EEF5),
        icon: fallbackIcon ?? Icons.inventory_2_rounded,
      );
    }
    if (key.contains('biblioteca')) {
      return ModuleVisual(
        color: AppBrand.tealDeep,
        container: AppBrand.mint,
        icon: fallbackIcon ?? Icons.local_library_rounded,
      );
    }
    if (key.contains('admin') || key.contains('governanca') || key.contains('sessao') || key.contains('auditoria') || key.contains('catalogo')) {
      return ModuleVisual(
        color: AppBrand.tealDeep,
        container: AppBrand.foam,
        icon: fallbackIcon ?? Icons.admin_panel_settings_rounded,
      );
    }
    if (key.contains('bloquear') || key.contains('suspender')) {
      return ModuleVisual(
        color: const Color(0xFFC62828),
        container: const Color(0xFFFDECEA),
        icon: fallbackIcon ?? Icons.block_rounded,
      );
    }
    if (key.contains('liberar') || key.contains('reativar')) {
      return ModuleVisual(
        color: AppBrand.tealMark,
        container: AppBrand.mint,
        icon: fallbackIcon ?? Icons.lock_open_rounded,
      );
    }
    if (key.contains('act') || key.contains('contrat') || key.contains('equipe') || key.contains('painel')) {
      return ModuleVisual(
        color: AppBrand.teal,
        container: AppBrand.mint,
        icon: fallbackIcon ?? Icons.dashboard_customize_rounded,
      );
    }
    if (key.contains('turma') || key.contains('professor') || key.contains('horario') || key.contains('evento') || key.contains('historico')) {
      return ModuleVisual(
        color: AppBrand.tealMark,
        container: AppBrand.foam,
        icon: fallbackIcon ?? Icons.class_rounded,
      );
    }

    return ModuleVisual(
      color: AppBrand.tealDeep,
      container: AppBrand.mint,
      icon: fallbackIcon ?? Icons.apps_rounded,
    );
  }
}
