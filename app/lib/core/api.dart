import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;

class AppFailure implements Exception {
  const AppFailure(this.message, {this.status, this.offline = false});
  final String message;
  final int? status;
  final bool offline;
}

const connectionFailure = AppFailure(
  'Sin conexión con el servidor. Revisa tu red y vuelve a intentar.',
  offline: true,
);

class Api {
  Api(this.client, this.endpoint);

  final http.Client client;
  Uri endpoint;
  String? token;
  void Function(String token)? onExpired;

  Future<dynamic> json(String method, String path, {Map<String, String>? query, Json? body}) async {
    final response = await _send(method, path, query: query, body: body);
    if (response.statusCode == 204) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<Uint8List> csv(Map<String, String> query) async {
    final response = await _send('GET', '/movements/export', query: query);
    return response.bodyBytes;
  }

  Future<http.Response> _send(String method, String path, {Map<String, String>? query, Json? body}) async {
    final activeToken = token;
    final request = http.Request(method, endpoint.replace(path: path, queryParameters: query));
    request.headers['Accept'] = path.endsWith('/export') ? 'text/csv' : 'application/json';
    if (activeToken != null) request.headers['Authorization'] = 'Bearer $activeToken';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    final http.Response response;
    try {
      response = await client.send(request).then(http.Response.fromStream).timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw connectionFailure;
    } on SocketException {
      throw connectionFailure;
    } on http.ClientException {
      throw connectionFailure;
    }

    final status = response.statusCode;
    if (status >= 200 && status < 300) return response;
    if (status == 401 && activeToken != null && token == activeToken) {
      onExpired?.call(activeToken);
    }
    if (status < 500) {
      try {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        if (body is Map && body['detail'] is String) {
          throw AppFailure(body['detail'] as String, status: status);
        }
      } on FormatException {
        throw AppFailure('El servidor devolvió una respuesta inválida.', status: status);
      }
    }
    throw AppFailure(
      status == 422 ? 'Revisa los datos e inténtalo de nuevo.' : 'No pudimos completar la solicitud. Inténtalo de nuevo.',
      status: status,
    );
  }
}

String failureText(Object error) {
  if (error is AppFailure) return error.message;
  return 'Ocurrió un problema. Inténtalo de nuevo.';
}
