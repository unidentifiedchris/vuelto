import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/api.dart';

const _configuredEndpoint = String.fromEnvironment('VUELTO_API');

/// En el emulador de Android, `10.0.2.2` apunta al `localhost` de la PC.
String get defaultEndpoint {
  if (_configuredEndpoint.isNotEmpty) return _configuredEndpoint;
  return defaultTargetPlatform == TargetPlatform.android
      ? 'http://10.0.2.2:8000'
      : 'http://127.0.0.1:8000';
}

class Account {
  Account(Json data)
    : name = data['name'] as String,
      email = data['email'] as String,
      pro = data['pro'] as bool;

  final String name;
  final String email;
  final bool pro;
}

enum SessionState { loading, guest, signedIn, waiting }

class Session extends ChangeNotifier {
  Session(this.api, this.store) {
    api.onExpired = _expire;
  }

  final Api api;
  final FlutterSecureStorage store;
  SessionState state = SessionState.loading;
  Account? account;
  String? message;
  bool _storageReady = false;

  Future<void> restore() async {
    state = SessionState.loading;
    message = null;
    notifyListeners();
    try {
      api.endpoint = Uri.parse(await store.read(key: 'server') ?? defaultEndpoint);
      api.token = await store.read(key: 'session');
      _storageReady = true;
      if (api.token == null) {
        state = SessionState.guest;
      } else {
        final data = await api.json('GET', '/auth/me') as Json;
        account = Account(data);
        state = SessionState.signedIn;
      }
    } catch (error) {
      if (state == SessionState.guest) return;
      message = failureText(error);
      state = SessionState.waiting;
    }
    notifyListeners();
  }

  Future<void> authenticate({String? name, required String email, required String password}) async {
    if (!_storageReady) throw const AppFailure('Vuelve a abrir la aplicación e inténtalo de nuevo.');
    final data = await api.json(
      'POST', name == null ? '/auth/login' : '/auth/register',
      body: {if (name != null) 'name': name, 'email': email, 'password': password},
    ) as Json;
    final token = data['token'] as String;
    await store.write(key: 'session', value: token);
    api.token = token;
    account = Account(data['account'] as Json);
    message = null;
    state = SessionState.signedIn;
    notifyListeners();
  }

  Future<void> setEndpoint(String value) async {
    final uri = Uri.tryParse(value.trim());
    if (uri == null || !['http', 'https'].contains(uri.scheme) || uri.host.isEmpty ||
        uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      throw const AppFailure('Escribe una dirección como http://127.0.0.1:8000.');
    }
    await store.delete(key: 'session');
    await store.write(key: 'server', value: uri.toString());
    api.endpoint = uri;
    api.token = null;
    account = null;
    message = null;
    _storageReady = true;
    state = SessionState.guest;
    notifyListeners();
  }

  Future<void> signOut() async {
    if (api.token != null) await api.json('POST', '/auth/logout');
    await store.delete(key: 'session');
    api.token = null;
    account = null;
    message = null;
    state = SessionState.guest;
    notifyListeners();
  }

  Future<void> activatePro() async {
    final updated = await api.json('POST', '/plan/trial') as Json;
    account = Account(updated);
    notifyListeners();
  }

  void _expire(String token) {
    if (api.token != token) return;
    api.token = null;
    account = null;
    state = SessionState.guest;
    message = 'Tu sesión venció. Inicia sesión de nuevo.';
    notifyListeners();
    unawaited(_forgetExpired());
  }

  Future<void> _forgetExpired() async {
    try {
      await store.delete(key: 'session');
    } catch (_) {
      if (state == SessionState.guest) {
        message = 'Tu sesión venció. Inicia sesión de nuevo para actualizarla.';
        notifyListeners();
      }
    }
  }
}
