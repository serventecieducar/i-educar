import 'package:flutter/material.dart';

import 'brand.dart';

/// Catálogo de menus por perfil — espelha `/api/apps/v1` (sem inventar paths).
class ModuleItem {
  const ModuleItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.path,
    this.method = 'GET',
    this.action,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final String path;
  final String method;
  /// Ação local especial: `qr`, `chamada`, `notas`, `governanca`, etc.
  final String? action;

  ModuleVisual get visual => ModuleVisual.forModule(id: id, path: path, fallbackIcon: icon);
}

class ProfileModules {
  static List<ModuleItem> forPerfil(String? perfil) {
    switch (perfil) {
      case 'professor':
        return professor;
      case 'equipe':
        return equipe;
      case 'admin':
        return admin;
      case 'familia':
      default:
        return familia;
    }
  }

  static String homeRoute(String? perfil) {
    switch (perfil) {
      case 'professor':
        return '/professor';
      case 'equipe':
        return '/equipe';
      case 'admin':
        return '/admin';
      case 'familia':
      default:
        return '/familia';
    }
  }

  static String label(String? perfil) {
    switch (perfil) {
      case 'professor':
        return 'Professor';
      case 'equipe':
        return 'Equipe técnica';
      case 'admin':
        return 'Admin SME';
      case 'familia':
        return 'Família';
      default:
        return 'SGE - ECO';
    }
  }

  static const familia = <ModuleItem>[
    ModuleItem(
      id: 'filhos',
      title: 'Meus filhos',
      subtitle: 'Notas, frequência e alertas',
      icon: Icons.family_restroom,
      path: '/familia/filhos',
      action: 'filhos',
    ),
    ModuleItem(
      id: 'reunioes',
      title: 'Reuniões',
      subtitle: 'Convocações da escola',
      icon: Icons.event,
      path: '/familia/reunioes',
    ),
    ModuleItem(
      id: 'cardapio',
      title: 'Cardápio',
      subtitle: 'Alimentação escolar',
      icon: Icons.restaurant,
      path: '/familia/cardapio',
    ),
    ModuleItem(
      id: 'fila',
      title: 'Fila / pré-matrícula',
      subtitle: 'Protocolos e posição',
      icon: Icons.queue,
      path: '/familia/fila',
    ),
    ModuleItem(
      id: 'transporte',
      title: 'Transporte',
      subtitle: 'Status e rotas',
      icon: Icons.directions_bus,
      path: '/familia/transporte',
    ),
    ModuleItem(
      id: 'atendimentos',
      title: 'Atendimentos',
      subtitle: 'Agendamentos do estudante',
      icon: Icons.support_agent,
      path: '/familia/atendimentos',
    ),
    ModuleItem(
      id: 'biblioteca',
      title: 'Biblioteca',
      subtitle: 'Consultas e empréstimos',
      icon: Icons.menu_book,
      path: '/familia/biblioteca',
    ),
    ModuleItem(
      id: 'busca_ativa',
      title: 'Busca ativa',
      subtitle: 'Processos e acompanhamento',
      icon: Icons.travel_explore,
      path: '/familia/busca-ativa/processos',
    ),
    ModuleItem(
      id: 'uniforme',
      title: 'Uniforme',
      subtitle: 'Entregas e kits',
      icon: Icons.checkroom,
      path: '/familia/uniforme',
    ),
  ];

  static const professor = <ModuleItem>[
    ModuleItem(
      id: 'turmas',
      title: 'Turmas',
      subtitle: 'Minhas turmas do ano',
      icon: Icons.class_,
      path: '/professor/turmas',
      action: 'turmas',
    ),
    ModuleItem(
      id: 'chamada',
      title: 'Chamada',
      subtitle: 'Lançar presença/falta',
      icon: Icons.fact_check,
      path: '/professor/chamada',
      method: 'POST',
      action: 'chamada',
    ),
    ModuleItem(
      id: 'notas',
      title: 'Notas',
      subtitle: 'Lançar avaliações',
      icon: Icons.grade,
      path: '/professor/notas',
      method: 'POST',
      action: 'notas',
    ),
    ModuleItem(
      id: 'conteudos',
      title: 'Conteúdos e atividades',
      subtitle: 'Planejamento e publicações',
      icon: Icons.assignment,
      path: '/professor/conteudos',
      action: 'conteudos',
    ),
    ModuleItem(
      id: 'horario',
      title: 'Horário',
      subtitle: 'Grade semanal',
      icon: Icons.schedule,
      path: '/professor/horario',
    ),
    ModuleItem(
      id: 'eventos',
      title: 'Eventos / formação',
      subtitle: 'Agenda pedagógica',
      icon: Icons.school,
      path: '/professor/eventos',
    ),
    ModuleItem(
      id: 'historico',
      title: 'Histórico funcional',
      subtitle: 'Lotação e vínculos',
      icon: Icons.badge,
      path: '/professor/historico-funcional',
    ),
    ModuleItem(
      id: 'diario',
      title: 'Status i-Diário',
      subtitle: 'Saúde da integração',
      icon: Icons.health_and_safety,
      path: '/diario/status',
    ),
  ];

  static const equipe = <ModuleItem>[
    ModuleItem(
      id: 'painel',
      title: 'Painel da equipe',
      subtitle: 'Atalhos operacionais',
      icon: Icons.dashboard,
      path: '/equipe/painel',
      action: 'painel',
    ),
    ModuleItem(
      id: 'almox_pedidos',
      title: 'Almoxarifado — pedidos',
      subtitle: 'Carrinho, notas e remessas',
      icon: Icons.inventory_2,
      path: '/equipe/almox/pedidos',
      action: 'almox_pedidos',
    ),
    ModuleItem(
      id: 'almox_carrinho',
      title: 'Abrir carrinho',
      subtitle: 'Novo pedido de remessa',
      icon: Icons.shopping_cart_checkout_rounded,
      path: '/equipe/almox/pedidos',
      method: 'POST',
      action: 'abrir_carrinho',
    ),
    ModuleItem(
      id: 'almox_qr',
      title: 'Confirmar QR',
      subtitle: 'Ler o QR da conferência',
      icon: Icons.qr_code_scanner,
      path: '/equipe/almox/confirmar',
      method: 'POST',
      action: 'qr',
    ),
    ModuleItem(
      id: 'almox_saldos',
      title: 'Saldos',
      subtitle: 'Estoque e mínimos',
      icon: Icons.warehouse,
      path: '/equipe/almox/saldos',
    ),
    ModuleItem(
      id: 'biblioteca',
      title: 'Biblioteca — empréstimos',
      subtitle: 'Operação escolar',
      icon: Icons.local_library,
      path: '/equipe/biblioteca/emprestimos',
    ),
    ModuleItem(
      id: 'act',
      title: 'Contratações ACT',
      subtitle: 'Processos seletivos',
      icon: Icons.work_outline,
      path: '/equipe/contratacoes/processos',
    ),
  ];

  static const admin = <ModuleItem>[
    ModuleItem(
      id: 'governanca',
      title: 'Governança dos apps',
      subtitle: 'Status município e login',
      icon: Icons.admin_panel_settings,
      path: '/admin/governanca',
      action: 'governanca',
    ),
    ModuleItem(
      id: 'sessoes',
      title: 'Quem usa o app',
      subtitle: 'Pessoas, tokens e último uso',
      icon: Icons.people_alt,
      path: '/admin/sessoes',
      action: 'sessoes',
    ),
    ModuleItem(
      id: 'auditoria',
      title: 'Auditoria',
      subtitle: 'Histórico de ações SME',
      icon: Icons.history,
      path: '/admin/auditoria',
      action: 'auditoria',
    ),
    ModuleItem(
      id: 'simular_notif',
      title: 'Simular notificação',
      subtitle: 'Aviso na caixa do painel web',
      icon: Icons.notifications_active_rounded,
      path: '/admin/notificacoes/simular',
      method: 'POST',
      action: 'simular_notif',
    ),
    ModuleItem(
      id: 'bloquear',
      title: 'Bloquear município',
      subtitle: 'Desliga apps da rede',
      icon: Icons.block,
      path: '/admin/municipio/bloquear',
      method: 'POST',
      action: 'bloquear_municipio',
    ),
    ModuleItem(
      id: 'liberar',
      title: 'Liberar município',
      subtitle: 'Reativa apps da rede',
      icon: Icons.lock_open,
      path: '/admin/municipio/liberar',
      method: 'POST',
      action: 'liberar_municipio',
    ),
    ModuleItem(
      id: 'suspender',
      title: 'Suspender usuário (ID)',
      subtitle: 'Quando já sabe o ID',
      icon: Icons.person_off,
      path: '/admin/usuarios/{id}/suspender',
      method: 'POST',
      action: 'suspender_usuario',
    ),
    ModuleItem(
      id: 'reativar',
      title: 'Reativar usuário',
      subtitle: 'Restaura acesso ao app',
      icon: Icons.person_add_alt,
      path: '/admin/usuarios/{id}/reativar',
      method: 'POST',
      action: 'reativar_usuario',
    ),
    ModuleItem(
      id: 'catalogo',
      title: 'Catálogo da API',
      subtitle: 'Módulos e cobertura TR',
      icon: Icons.list_alt,
      path: '/catalogo',
    ),
    ModuleItem(
      id: 'diario',
      title: 'Status i-Diário',
      subtitle: 'Integração escolar',
      icon: Icons.health_and_safety,
      path: '/diario/status',
    ),
    ModuleItem(
      id: 'exportacao',
      title: 'Formatos de exportação',
      subtitle: 'PDF, planilhas, etc.',
      icon: Icons.file_present,
      path: '/exportacao/formatos',
    ),
  ];
}
