import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vuelto_va/access/session.dart';
import 'package:vuelto_va/core/api.dart';

const demo = {'name': 'Andrea Gratis', 'email': 'gratis@vuelto.example', 'pro': false};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('entra, restaura la sesión, activa Pro y cierra sesión', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const store = FlutterSecureStorage();
    var pro = false;
    final client = MockClient((request) async {
      final path = request.url.path;
      if (path != '/auth/login') {
        expect(request.headers['Authorization'], 'Bearer ficticio');
      }
      switch (path) {
        case '/auth/login':
          return http.Response(jsonEncode({'token': 'ficticio', 'account': demo}), 200);
        case '/auth/me':
          return http.Response(jsonEncode({...demo, 'pro': pro}), 200);
        case '/plan/trial':
          pro = true;
          return http.Response(jsonEncode({...demo, 'pro': pro}), 200);
        case '/auth/logout':
          return http.Response('', 204);
        default:
          fail('Ruta inesperada: $path');
      }
    });
    Session newSession() => Session(Api(client, Uri.parse(defaultEndpoint)), store);
    final session = newSession();
    await session.restore();
    expect(session.state, SessionState.guest);
    await session.authenticate(email: 'gratis@vuelto.example', password: 'Ficticia123');
    expect(session.account?.pro, false);
    final restored = newSession();
    await restored.restore();
    expect(restored.state, SessionState.signedIn);
    await restored.activatePro();
    expect(restored.account?.pro, true);
    await restored.signOut();
    expect(restored.state, SessionState.guest);
    expect(await store.read(key: 'session'), isNull);
  });

  test('conserva una sesión al perder conexión y la elimina si venció', () async {
    FlutterSecureStorage.setMockInitialValues({'session': 'ficticio'});
    const store = FlutterSecureStorage();
    var reachable = false;
    final client = MockClient((request) async {
      if (!reachable) throw http.ClientException('Fuera de línea');
      return http.Response(jsonEncode({'detail': 'Tu sesión venció.'}), 401);
    });
    final session = Session(Api(client, Uri.parse(defaultEndpoint)), store);
    await session.restore();
    expect(session.state, SessionState.waiting);
    expect(await store.read(key: 'session'), 'ficticio');
    reachable = true;
    await session.restore();
    await Future<void>.delayed(Duration.zero);
    expect(session.state, SessionState.guest);
    expect(session.message, contains('venció'));
    expect(await store.read(key: 'session'), isNull);
  });
}
