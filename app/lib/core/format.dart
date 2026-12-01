import 'dart:ui';

import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

const caracasLocale = Locale('es', 'VE');
const localeName = 'es_VE';
const maxMinor = 99999999999;

DateTime caracasToday() {
  final now = tz.TZDateTime.now(tz.getLocation('America/Caracas'));
  return DateTime(now.year, now.month, now.day);
}

String dateKey(DateTime value) => DateFormat('yyyy-MM-dd', localeName).format(value);
String monthKey(DateTime value) => DateFormat('yyyy-MM', localeName).format(value);
String dateLabel(DateTime value) => DateFormat("d 'de' MMMM 'de' y", localeName).format(value);
String monthLabel(DateTime value) => DateFormat("MMMM 'de' y", localeName).format(value);
String monthName(String key) => monthLabel(DateTime.parse('$key-01'));

String currencyLabel(String currency) => currency == 'VES' ? 'Bs.' : 'USD';
String kindLabel(String kind) => kind == 'income' ? 'Ingreso' : 'Gasto';

String money(int minor, String currency) {
  final whole = NumberFormat.decimalPattern(localeName).format(minor.abs() ~/ 100);
  final cents = (minor.abs() % 100).toString().padLeft(2, '0');
  return '${minor < 0 ? '−' : ''}${currencyLabel(currency)} $whole,$cents';
}

String decimalEntry(int minor) =>
    '${minor ~/ 100},${(minor % 100).toString().padLeft(2, '0')}';

int? parseMinor(String entry) {
  final value = entry.trim();
  if (!RegExp(r'^\d{0,9}([,.]\d{1,2})?$').hasMatch(value) || value.isEmpty) {
    return null;
  }
  final parts = value.split(RegExp(r'[,.]'));
  final whole = parts.first.isEmpty ? 0 : int.parse(parts.first);
  final cents = parts.length == 2 ? int.parse(parts.last.padRight(2, '0')) : 0;
  final minor = whole * 100 + cents;
  return minor > 0 && minor <= maxMinor ? minor : null;
}
