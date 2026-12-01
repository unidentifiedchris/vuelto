import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest.dart' as timezone;
import 'package:vuelto_va/core/format.dart';

void main() {
  setUpAll(() async {
    timezone.initializeTimeZones();
    await initializeDateFormatting(localeName);
  });

  test('convierte decimales a unidades menores sin redondear', () {
    expect(parseMinor('10,50'), 1050);
    expect(parseMinor(' 10,5 '), 1050);
    expect(parseMinor(',05'), 5);
    expect(parseMinor('10.50'), 1050);
    expect(parseMinor('999999999,99'), maxMinor);
    for (final entry in ['', '0', '-2,50', '1,234', '1.000,00', '1000000000']) {
      expect(parseMinor(entry), isNull, reason: entry);
    }
    expect(decimalEntry(1050), '10,50');
  });

  test('muestra moneda, signo y calendario de Venezuela', () {
    expect(money(-1050, 'VES'), '−Bs. 10,50');
    expect(money(123456, 'USD'), 'USD 1.234,56');
    expect(dateLabel(DateTime(2026, 12, 1)), '1 de diciembre de 2026');
    expect(monthKey(DateTime(2026, 1, 1)), '2026-01');
    expect(dateKey(caracasToday()), matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
  });
}
