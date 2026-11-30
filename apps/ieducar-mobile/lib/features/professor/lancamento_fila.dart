import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api_client.dart';

/// Fila local de chamada e nota. Sai do aparelho quando a rede responde.
class LancamentoFila {
  static const _chave = 'professor_lancamentos_v1';

  static Future<void> guardar({
    required String uuid,
    required String path,
    required Map<String, dynamic> data,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final atual = _ler(prefs)..removeWhere((item) => item['uuid'] == uuid);
    atual.add({'uuid': uuid, 'path': path, 'data': data});
    await prefs.setString(_chave, jsonEncode(atual));
  }

  /// Envia o que está no aparelho e pede ao servidor para repetir a fila do diário.
  static Future<String> esvaziar(ApiClient api) async {
    final prefs = await SharedPreferences.getInstance();
    final atual = _ler(prefs);
    final restam = <Map<String, dynamic>>[];
    var enviados = 0;
    var interrompido = false;

    for (var i = 0; i < atual.length; i++) {
      if (interrompido) {
        restam.add(atual[i]);
        continue;
      }
      final item = atual[i];
      try {
        await api.post(item['path'] as String, data: item['data']);
        enviados++;
      } on DioException catch (e) {
        if (e.response == null || (e.response?.statusCode ?? 500) >= 500) {
          restam.add(item);
          interrompido = true;
          continue;
        }
      }
    }

    await prefs.setString(_chave, jsonEncode(restam));

    try {
      final res = await api.post('/professor/sync', data: {'eventos': <Map<String, dynamic>>[]});
      final remoto = res.data is Map ? res.data['message']?.toString() : null;
      if (enviados > 0) {
        return 'Enviados $enviados lançamento(s) do aparelho. ${remoto ?? ''}'.trim();
      }
      return remoto ?? 'Fila conferida.';
    } on DioException catch (e) {
      if (enviados > 0) {
        return 'Enviados $enviados lançamento(s). O diário confirma quando a rede voltar.';
      }
      return e.response?.data is Map
          ? (e.response?.data['message']?.toString() ?? 'Sem rede para efetivar a fila.')
          : 'Sem rede para efetivar a fila.';
    }
  }

  static List<Map<String, dynamic>> _ler(SharedPreferences prefs) {
    final cru = prefs.getString(_chave);
    if (cru == null || cru.isEmpty) return [];
    final decoded = jsonDecode(cru);
    if (decoded is! List) return [];
    return [
      for (final item in decoded)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }
}
