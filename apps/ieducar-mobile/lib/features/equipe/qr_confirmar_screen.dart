import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';

/// Leitura de QR da remessa almox: câmera em primeiro plano + token manual (plano B).
class QrConfirmarScreen extends ConsumerStatefulWidget {
  const QrConfirmarScreen({super.key});

  @override
  ConsumerState<QrConfirmarScreen> createState() => _QrConfirmarScreenState();
}

class _QrConfirmarScreenState extends ConsumerState<QrConfirmarScreen> {
  final MobileScannerController _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    formats: const [BarcodeFormat.qrCode],
  );
  bool _busy = false;
  bool _handled = false;
  String? _status;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  String? _extrairToken(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;

    // JSON do payload_scan do almox
    if (text.startsWith('{')) {
      try {
        final map = jsonDecode(text);
        if (map is Map) {
          final t = map['token'] ?? map['codigo'] ?? map['qr_token'];
          if (t != null && '$t'.trim().isNotEmpty) return '$t'.trim();
        }
      } catch (_) {}
    }

    // URL com ?token= / &token=
    final uri = Uri.tryParse(text);
    if (uri != null) {
      final q = uri.queryParameters['token'] ?? uri.queryParameters['codigo'];
      if (q != null && q.trim().isNotEmpty) return q.trim();
      if (uri.pathSegments.isNotEmpty) {
        final last = uri.pathSegments.last;
        if (last.length >= 8 && !last.contains('.')) return last;
      }
    }

    return text;
  }

  Future<void> _confirmarToken(String raw) async {
    if (_busy) return;
    final token = _extrairToken(raw);
    if (token == null || token.length < 8) {
      setState(() => _status = 'Token inválido. Tente de novo ou use o plano B.');
      return;
    }

    setState(() {
      _busy = true;
      _status = 'Avançando para a próxima etapa…';
    });
    try {
      await _scanner.stop();
      final res = await ref.read(apiClientProvider).post(
        '/equipe/almox/confirmar',
        data: {'token': token},
      );
      if (!mounted) return;
      final msg = res.data is Map && res.data['message'] != null
          ? '${res.data['message']}'
          : 'Etapa avançada';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      Navigator.of(context).pop(true);
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _handled = false;
        _status = _mensagem(e);
      });
      try {
        await _scanner.start();
      } catch (_) {}
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _handled = false;
        _status = e.toString();
      });
      try {
        await _scanner.start();
      } catch (_) {}
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _mensagem(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) return '${data['message']}';
    return e.message ?? 'Não foi possível avançar a etapa';
  }

  void _onDetect(BarcodeCapture capture) {
    if (_busy || _handled) return;
    final raw = capture.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .map((s) => s.trim())
        .firstWhere((s) => s.isNotEmpty, orElse: () => '');
    if (raw.isEmpty) return;
    _handled = true;
    _confirmarToken(raw);
  }

  Future<void> _planoBToken() async {
    final ctrl = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final bottom = MediaQuery.of(ctx).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Inserir token', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                'Plano B quando a câmera não lê o QR. Cole o token ou o código da remessa.',
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(color: IEducarTheme.inkSoft),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Token do QR',
                  hintText: 'Cole ou digite o código',
                ),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => Navigator.pop(ctx, true),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, true),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Confirmar com token'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Voltar à câmera'),
              ),
            ],
          ),
        );
      },
    );
    if (ok == true && mounted) {
      await _confirmarToken(ctrl.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Confirmar remessa'),
        actions: [
          IconButton(
            tooltip: 'Ligar/desligar lanterna',
            onPressed: _busy ? null : () => _scanner.toggleTorch(),
            icon: const Icon(Icons.flash_on_rounded),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _scanner,
            onDetect: _onDetect,
            errorBuilder: (context, error, child) {
              return ColoredBox(
                color: Colors.black,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.videocam_off_rounded, color: Colors.white70, size: 48),
                        const SizedBox(height: 12),
                        Text(
                          'Câmera indisponível: ${error.errorCode.name}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Use o plano B para inserir o token manualmente.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _planoBToken,
                          icon: const Icon(Icons.keyboard_rounded),
                          label: const Text('Inserir token'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          IgnorePointer(
            child: CustomPaint(
              painter: _ScanFramePainter(),
              child: const SizedBox.expand(),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            top: 24,
            child: Text(
              _busy
                  ? (_status ?? 'Processando…')
                  : (_status ?? 'Aponte a câmera para o QR da remessa'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 15,
                shadows: [Shadow(blurRadius: 8, color: Colors.black54)],
              ),
            ),
          ),
          if (_busy)
            const ColoredBox(
              color: Color(0x66000000),
              child: Center(child: CircularProgressIndicator()),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 28 + MediaQuery.of(context).padding.bottom,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.92),
                    foregroundColor: IEducarTheme.brandBlueDeep,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: _busy ? null : _planoBToken,
                  icon: const Icon(Icons.keyboard_rounded),
                  label: const Text('Inserir token (plano B)'),
                ),
                const SizedBox(height: 8),
                Text(
                  'Se o QR não ler, digite ou cole o token da nota/remessa.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final overlay = Paint()..color = const Color(0x99000000);
    final hole = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.42),
        width: size.width * 0.72,
        height: size.width * 0.72,
      ),
      const Radius.circular(24),
    );
    final path = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(hole)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, overlay);

    final border = Paint()
      ..color = const Color(0xFF1BB598)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawRRect(hole, border);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
