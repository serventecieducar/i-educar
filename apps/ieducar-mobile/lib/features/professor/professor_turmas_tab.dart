import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../shared/ui_kit.dart';
import 'turma_operacoes_screen.dart';

class ProfessorTurmasTab extends ConsumerStatefulWidget {
  const ProfessorTurmasTab({super.key});

  @override
  ConsumerState<ProfessorTurmasTab> createState() => _ProfessorTurmasTabState();
}

class _ProfessorTurmasTabState extends ConsumerState<ProfessorTurmasTab> {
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
            WorkspaceHeader(
              title: 'Sala de aula',
              subtitle: 'Turmas, chamada e lançamentos do período.',
              trailing: KpiChip(
                label: 'Turmas',
                value: '${_turmas.length}',
                tone: KpiTone.accent,
                icon: Icons.class_,
              ),
            ),
            const SectionLabel('Minhas turmas'),
            if (_turmas.isEmpty)
              const EmptyState(
                icon: Icons.class_outlined,
                title: 'Nenhuma turma vinculada',
                message: 'Quando a lotação for liberada, as turmas aparecem aqui.',
              )
            else
              ..._turmas.map((t) {
                final id = t['turma_id'] ?? t['cod_turma'] ?? t['id'];
                final nome = t['nome']?.toString() ??
                    t['nm_turma']?.toString() ??
                    'Turma $id';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: EntityTile(
                    leading: const IconWell(icon: Icons.class_rounded),
                    title: nome,
                    subtitle:
                        'Ano ${t['ano'] ?? '—'} · Escola ${t['escola_id'] ?? t['ref_cod_escola'] ?? '—'}',
                    badge: 'turma',
                    onTap: () {
                      Navigator.of(context).push(
                        PageRouteBuilder(
                          pageBuilder: (_, __, ___) => TurmaOperacoesScreen(
                            turmaId: id is int ? id : int.tryParse('$id') ?? 0,
                            nome: nome,
                          ),
                          transitionsBuilder: (_, anim, __, child) {
                            return FadeTransition(opacity: anim, child: child);
                          },
                        ),
                      );
                    },
                  ),
                );
              }),
            const SizedBox(height: 8),
            EntityTile(
              leading: IconWell(
                icon: Icons.tips_and_updates_outlined,
                color: IEducarTheme.accentGreen,
              ),
              title: 'Dica operacional',
              subtitle: 'Use Módulos para horário, eventos e status do i-Diário.',
              trailing: const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
