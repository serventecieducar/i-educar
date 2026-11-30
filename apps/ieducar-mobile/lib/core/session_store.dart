import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class SessionState {
  const SessionState({
    this.baseUrl,
    this.token,
    this.perfil,
    this.userName,
    this.deviceName,
    this.perfisElegiveis = const [],
    this.ready = false,
  });

  final String? baseUrl;
  final String? token;
  final String? perfil;
  final String? userName;
  final String? deviceName;
  final List<String> perfisElegiveis;
  final bool ready;

  bool get hasUrl => baseUrl != null && baseUrl!.isNotEmpty;
  bool get isLoggedIn => hasUrl && token != null && token!.isNotEmpty;
  bool get podeTrocarPerfil => perfisElegiveis.length > 1;

  SessionState copyWith({
    String? baseUrl,
    String? token,
    String? perfil,
    String? userName,
    String? deviceName,
    List<String>? perfisElegiveis,
    bool? ready,
    bool clearToken = false,
  }) {
    return SessionState(
      baseUrl: baseUrl ?? this.baseUrl,
      token: clearToken ? null : (token ?? this.token),
      perfil: clearToken ? null : (perfil ?? this.perfil),
      userName: clearToken ? null : (userName ?? this.userName),
      deviceName: deviceName ?? this.deviceName,
      perfisElegiveis: clearToken ? const [] : (perfisElegiveis ?? this.perfisElegiveis),
      ready: ready ?? this.ready,
    );
  }
}

class SessionStore extends StateNotifier<SessionState> {
  SessionStore() : super(const SessionState()) {
    _load();
  }

  static const _kUrl = 'base_url';
  static const _kToken = 'token';
  static const _kPerfil = 'perfil';
  static const _kUser = 'user_name';
  static const _kDevice = 'device_name';
  static const _kElegiveis = 'perfis_elegiveis';

  final _secure = const FlutterSecureStorage();

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final url = prefs.getString(_kUrl);
    final token = await _secure.read(key: _kToken);
    final perfil = await _secure.read(key: _kPerfil);
    final user = await _secure.read(key: _kUser);
    final elegRaw = await _secure.read(key: _kElegiveis);
    var elegiveis = <String>[];
    if (elegRaw != null && elegRaw.isNotEmpty) {
      try {
        elegiveis = (jsonDecode(elegRaw) as List).map((e) => e.toString()).toList();
      } catch (_) {}
    }
    var device = prefs.getString(_kDevice);
    if (device == null || device.isEmpty) {
      device = 'flutter-${const Uuid().v4().substring(0, 8)}';
      await prefs.setString(_kDevice, device);
    }
    state = SessionState(
      baseUrl: url,
      token: token,
      perfil: perfil,
      userName: user,
      deviceName: device,
      perfisElegiveis: elegiveis,
      ready: true,
    );
  }

  Future<void> setBaseUrl(String url) async {
    final normalized = _normalizeUrl(url);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUrl, normalized);
    state = state.copyWith(baseUrl: normalized);
  }

  Future<void> setSession({
    required String token,
    required String perfil,
    String? userName,
    List<String>? perfisElegiveis,
  }) async {
    await _secure.write(key: _kToken, value: token);
    await _secure.write(key: _kPerfil, value: perfil);
    if (userName != null) {
      await _secure.write(key: _kUser, value: userName);
    }
    final eleg = perfisElegiveis ?? state.perfisElegiveis;
    await _secure.write(key: _kElegiveis, value: jsonEncode(eleg));
    state = state.copyWith(
      token: token,
      perfil: perfil,
      userName: userName,
      perfisElegiveis: eleg,
    );
  }

  Future<void> clearSession() async {
    await _secure.delete(key: _kToken);
    await _secure.delete(key: _kPerfil);
    await _secure.delete(key: _kUser);
    await _secure.delete(key: _kElegiveis);
    state = state.copyWith(clearToken: true);
  }

  Future<void> resetAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kUrl);
    await clearSession();
    state = SessionState(deviceName: state.deviceName, ready: true);
  }

  String _normalizeUrl(String raw) {
    var u = raw.trim();
    if (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    if (!u.startsWith('http://') && !u.startsWith('https://')) {
      u = 'http://$u';
    }
    return u;
  }
}

final sessionProvider =
    StateNotifierProvider<SessionStore, SessionState>((ref) => SessionStore());
