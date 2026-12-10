import 'dart:convert';

import 'package:flutter/services.dart';

import '../core/api.dart';

class Movement {
  Movement.fromJson(Json data)
    : id = data['id'] as int,
      kind = data['kind'] as String,
      currency = data['currency'] as String,
      minor = data['amount_minor'] as int,
      category = data['category'] as String,
      date = DateTime.parse(data['entry_date'] as String),
      note = data['note'] as String,
      payment = data['payment'] as String?;

  final int id;
  final String kind;
  final String currency;
  final int minor;
  final String category;
  final DateTime date;
  final String note;
  final String? payment;

  static List<Movement> parseList(List<dynamic> data) =>
      data.map((row) => Movement.fromJson(row as Json)).toList();
}

class MovementService {
  const MovementService(this.api);
  final Api api;
  static const _lab = MethodChannel('va.vuelto/lab');

  Future<List<Movement>> list(Map<String, String> query) async =>
      Movement.parseList(await api.json('GET', '/movements', query: query) as List);

  Future<Map<String, List<String>>> categories() async {
    final result = await api.json('GET', '/movements/categories') as Json;
    return result.map((kind, values) => MapEntry(kind, List<String>.from(values as List)));
  }

  Future<void> save(Json data, int? id) async {
    if (id == null) {
      await api.json('POST', '/movements', body: data);
    } else {
      await api.json('PUT', '/movements/$id', body: data);
    }
    try {
      await _lab.invokeMethod('saveLabCache', {'data': jsonEncode(data)});
    } catch (_) {}
  }

  Future<void> delete(int id) => api.json('DELETE', '/movements/$id');
}
