import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/profile_modules.dart';
import '../equipe/biblioteca_ops_screen.dart';
import '../equipe/abrir_carrinho_screen.dart';
import '../familia/busca_ativa_screen.dart';
import '../professor/turma_operacoes_screen.dart';
import 'module_workspace_screen.dart';

/// Abre a tela/fluxo certo para um módulo (inserts, carrinho, consultasin).
class ModuleNavigator {
  static Future<void> open(
    BuildContext context,
    WidgetRef ref,
    ModuleItem item, {
    Future<void> Function(ModuleItem item)? onAction,
  }) async {
    final path = item.path;
    final action = item.action;

    if (path.contains('busca-ativa') || item.id == 'busca_ativa') {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const BuscaAtivaScreen()),
      );
      return;
    }

    if (path.contains('biblioteca/emprestimos') || (item.id == 'biblioteca' && path.contains('/equipe/'))) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const BibliotecaOpsScreen()),
      );
      return;
    }

    if (action == 'abrir_carrinho') {
      await abrirCarrinho(context, ref);
      return;
    }

    if (item.id == 'almox_pedidos' || action == 'almox_pedidos' || (path.contains('almox/pedidos') && item.method == 'GET')) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ModuleWorkspaceScreen(item: item)),
      );
      return;
    }

    if (action == 'chamada' || action == 'notas') {
      await _abrirTurmaOperacoes(context, ref, foco: action!);
      return;
    }

    if (action == 'qr' ||
        action == 'painel' ||
        action == 'filhos' ||
        action == 'turmas' ||
        action == 'conteudos' ||
        action == 'governanca' ||
        action == 'sessoes' ||
        action == 'auditoria' ||
        action == 'bloquear_municipio' ||
        action == 'liberar_municipio' ||
        action == 'suspender_usuario' ||
        action == 'reativar_usuario' ||
        action == 'simular_notif') {
      if (onAction != null) {
        await onAction(item);
        return;
      }
    }

    if (item.method != 'GET') {
      if (onAction != null) {
        await onAction(item);
        return;
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ação indisponível neste perfil: ${item.title}')),
        );
      }
      return;
    }

    await Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => ModuleWorkspaceScreen(item: item),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  static Future<void> _abrirTurmaOperacoes(
    BuildContext context,
    WidgetRef ref, {
    required String foco,
  }) async {
    try {
      final res = await ref.read(apiClientProvider).get('/professor/turmas');
      final list = ((res.data['data'] as List?) ?? (res.data['turmas'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (!context.mounted) return;
      if (list.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Nenhuma turma vinculada para lançar $foco')),
        );
        return;
      }
      if (list.length == 1) {
        final t = list.first;
        final id = t['turma_id'] ?? t['cod_turma'] ?? t['id'];
        final nome = t['nome']?.toString() ?? t['nm_turma']?.toString() ?? 'Turma $id';
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TurmaOperacoesScreen(
              turmaId: id is int ? id : int.tryParse('$id') ?? 0,
              nome: nome,
            ),
          ),
        );
        return;
      }

      final escolhida = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Text(
                  'Escolha a turma para $foco',
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
              ),
              ...list.map((t) {
                final id = t['turma_id'] ?? t['cod_turma'] ?? t['id'];
                final nome = t['nome']?.toString() ?? t['nm_turma']?.toString() ?? 'Turma $id';
                return ListTile(
                  leading: const Icon(Icons.class_rounded),
                  title: Text(nome),
                  subtitle: Text('Ano ${t['ano'] ?? '—'}'),
                  onTap: () => Navigator.pop(ctx, t),
                );
              }),
            ],
          ),
        ),
      );
      if (escolhida == null || !context.mounted) return;
      final id = escolhida['turma_id'] ?? escolhida['cod_turma'] ?? escolhida['id'];
      final nome = escolhida['nome']?.toString() ?? escolhida['nm_turma']?.toString() ?? 'Turma $id';
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TurmaOperacoesScreen(
            turmaId: id is int ? id : int.tryParse('$id') ?? 0,
            nome: nome,
          ),
        ),
      );
    } on DioException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Erro ao listar turmas')),
        );
      }
    }
  }

  /// Tela com escolas, setores e solicitantes predefinidos, como na web.
  static Future<void> abrirCarrinho(BuildContext context, WidgetRef ref) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AbrirCarrinhoScreen()),
    );
  }
}
