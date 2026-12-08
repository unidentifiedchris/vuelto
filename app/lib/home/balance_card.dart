import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/format.dart';
import '../core/theme.dart';

class Summary {
  Summary.fromJson(Json data)
    : month = data['month'] as String,
      income = data['income_minor'] as int,
      expense = data['expense_minor'] as int,
      balance = data['balance_minor'] as int;

  final String month;
  final int income;
  final int expense;
  final int balance;
}

class BalanceCard extends StatelessWidget {
  const BalanceCard({super.key, required this.title, required this.summary, required this.currency});
  final String title;
  final Summary summary;
  final String currency;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: CustomPaint(
      painter: _AvilaPainter(),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 19, 20, 21),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Color(0xFFE0EEE8), fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text('Balance', style: TextStyle(color: Colors.white)),
            Text(money(summary.balance, currency), style: tabular.copyWith(
              color: Colors.white, fontWeight: FontWeight.w800, fontSize: 36, height: 1.13,
            )),
            const SizedBox(height: 19),
            const Divider(color: Color(0x677FC2AE), height: 1),
            const SizedBox(height: 13),
            Wrap(
              spacing: 28, runSpacing: 12,
              children: [
                _Figure(label: 'Ingresos', value: '+${money(summary.income, currency)}'),
                _Figure(label: 'Gastos', value: '−${money(summary.expense, currency)}'),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: Color(0xFFE0EEE8))),
      Text(value, style: tabular.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
    ],
  );
}

class _AvilaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(green, BlendMode.src);
    canvas.save();
    canvas.translate(size.width * .37, size.height * .06);
    canvas.scale(size.width * .0063, size.height * .008);
    final line = Paint()..color = const Color(0x3085C4AA)..style = PaintingStyle.stroke..strokeWidth = 1.1;
    for (final offset in [0.0, 8.0, 16.0]) {
      canvas.save();
      canvas.translate(0, offset);
      canvas.drawPath(Path()..moveTo(0, 68)..cubicTo(14, 64, 22, 49, 34, 49)
        ..cubicTo(41, 47, 42, 41, 48, 42)..cubicTo(54, 44, 60, 26, 67, 28)
        ..cubicTo(74, 27, 77, 17, 84, 20)..cubicTo(97, 26, 103, 39, 120, 39), line);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AvilaPainter oldDelegate) => false;
}
