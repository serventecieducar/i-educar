import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../shared/ui_kit.dart';
import 'aluno_detalhe_screen.dart';

class FamiliaHomeTab extends ConsumerStatefulWidget {
  const FamiliaHomeTab({super.key});

  @override
  ConsumerState<FamiliaHomeTab> createState() => _FamiliaHomeTabState();
}

class _FamiliaHomeTabState extends ConsumerState<FamiliaHomeTab> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _filhos = [];
  List<Map<String, dynamic>> _reunioes = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _confirmarReuniao(Map<String, dynamic> r) async {
    final id = r['id'] is int ? r['id'] as int : int.tryParse('${r['id']}');
    if (id == null || id < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reunião demo — sem RSVP persistente')),
      );
      return;
    }
    try {
      final res = await ref.read(apiClientProvider).post(
        '/familia/reunioes/$id/confirmar',
        data: {'status': 'confirmado'},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.data is Map && res.data['message'] != null
            ? '${res.data['message']}'
            : 'Presença confirmada')),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.response?.data?.toString() ?? e.message ?? 'Erro')),
      );
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = ref.read(apiClientProvider);
    try {
      final filhosRes = await api.get('/familia/filhos');
      final reunioesRes = await api.get('/familia/reunioes');
      setState(() {
        _filhos = ((filhosRes.data['data'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _reunioes = ((reunioesRes.data['data'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      });
    } on DioException catch (e) {
      setState(() => _error = e.response?.data is Map
          ? (e.response!.data['message'] as String?) ?? e.message
          : e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingPane(label: 'Carregando família…');
    if (_error != null) return ErrorPane(message: _error!, onRetry: _load);

    return WorkspaceCanvas(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: [
            WorkspaceHeader(
              title: 'Espaço da família',
              subtitle: 'Acompanhe filhos, frequência e agenda escolar.',
              trailing: KpiChip(
                label: 'Filhos',
                value: '${_filhos.length}',
                tone: KpiTone.accent,
                icon: Icons.family_restroom,
              ),
            ),
            const SectionLabel('Estudantes'),
            if (_filhos.isEmpty)
              const EmptyState(
                icon: Icons.person_off_outlined,
                title: 'Nenhum aluno vinculado',
                message: 'Peça à escola para associar o responsável.',
              )
            else
              ..._filhos.map((f) {
                final nome = f['nome']?.toString() ?? 'Aluno #${f['aluno_id']}';
                final mat = f['matricula_atual'] as Map?;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: EntityTile(
                    leading: const IconWell(icon: Icons.person_rounded),
                    title: nome,
                    subtitle: mat != null
                        ? 'Matrícula ${mat['ano'] ?? '—'} · acompanhar notas e frequência'
                        : 'Sem matrícula ativa neste ano',
                    badge: mat != null ? 'ativo' : null,
                    onTap: () {
                      Navigator.of(context).push(
                        PageRouteBuilder(
                          pageBuilder: (_, __, ___) => AlunoDetalheScreen(
                            alunoId: f['aluno_id'] as int,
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
            const SizedBox(height: 12),
            const SectionLabel('Agenda'),
            if (_reunioes.isEmpty)
              EntityTile(
                leading: IconWell(
                  icon: Icons.event_available_outlined,
                  color: IEducarTheme.inkSoft,
                ),
                title: 'Nenhuma reunião agendada',
                subtitle: 'Convocações da escola aparecerão aqui.',
                trailing: const SizedBox.shrink(),
              )
            else
              ..._reunioes.map((r) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: EntityTile(
                    leading: const IconWell(
                      icon: Icons.event_rounded,
                      color: IEducarTheme.accentGreen,
                    ),
                    title: r['titulo']?.toString() ?? 'Reunião',
                    subtitle: '${r['data'] ?? ''} · ${r['local'] ?? ''}',
                    trailing: TextButton(
                      onPressed: () => _confirmarReuniao(r),
                      child: const Text('Confirmar'),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
