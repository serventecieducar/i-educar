import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme.dart';

/// QR em tela cheia para a outra pessoa ler com a câmera do app.
class QrExibirScreen extends StatelessWidget {
  const QrExibirScreen({
    super.key,
    required this.dados,
    required this.pedidoId,
    required this.escola,
    required this.titulo,
    required this.instrucao,
  });

  final String dados;
  final int pedidoId;
  final String escola;
  final String titulo;
  final String instrucao;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: IEducarTheme.ink,
        title: Text(titulo),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            children: [
              Text(
                escola,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                'Pedido #$pedidoId',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: IEducarTheme.inkSoft),
              ),
              const Spacer(),
              QrImageView(
                data: dados,
                version: QrVersions.auto,
                size: 280,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Colors.black),
                dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Colors.black),
              ),
              const Spacer(),
              Text(
                instrucao,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
