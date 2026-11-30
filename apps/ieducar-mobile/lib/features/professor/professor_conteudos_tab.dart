import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../shared/ui_kit.dart';
import 'diario_turma_screen.dart';

/// Conteúdo ministrado entra pelo diário da turma, não por um texto solto.
class ProfessorConteudosTab extends ConsumerStatefulWidget {
  const ProfessorConteudosTab({super.key});

  @override
  ConsumerState<ProfessorConteudosTab> createState() => _ProfessorConteudosTabState();
}

class _ProfessorConteudosTabState extends ConsumerState<ProfessorConteudosTab> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _turmas = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/professor/turmas');
      setState(() {
        _turmas = ((res.data['data'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      });
    } on DioException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingPane(label: 'Carregando turmas…');
    if (_error != null) return ErrorPane(message: _error!, onRetry: _load);

    return WorkspaceCanvas(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: [
            const WorkspaceHeader(
              title: 'Conteúdo ministrado',
              subtitle: 'Abra a turma. O registro segue a data, o componente e a etapa do diário.',
            ),
            if (_turmas.isEmpty)
              const EmptyState(
                icon: Icons.menu_book_outlined,
                title: 'Nenhuma turma vinculada',
                message: 'O conteúdo só pode ser lançado numa turma da sua lotação.',
              )
            else
              ..._turmas.map((t) {
                final id = t['turma_id'] ?? t['cod_turma'] ?? t['id'];
                final nome = t['nome']?.toString() ?? t['nm_turma']?.toString() ?? 'Turma $id';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: EntityTile(
                    leading: const IconWell(icon: Icons.menu_book_rounded),
                    title: nome,
                    subtitle: 'Ano ${t['ano'] ?? '—'}',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => DiarioTurmaScreen(
                            turmaId: id is int ? id : int.tryParse('$id') ?? 0,
                            nome: nome,
                          ),
                        ),
                      );
                    },
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
