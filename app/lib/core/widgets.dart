import 'package:flutter/material.dart';

import 'api.dart';
import 'theme.dart';

class CurrencyPicker extends StatelessWidget {
  const CurrencyPicker({super.key, required this.currency, required this.onChanged});
  final String currency;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => SegmentedButton<String>(
    segments: const [
      ButtonSegment(value: 'VES', label: Text('Bs.')),
      ButtonSegment(value: 'USD', label: Text('USD')),
    ],
    selected: {currency},
    showSelectedIcon: false,
    onSelectionChanged: onChanged == null ? null : (values) => onChanged!(values.single),
  );
}

class StatusPanel extends StatelessWidget {
  const StatusPanel({super.key, required this.message, required this.icon, this.action, this.label});
  final String message;
  final IconData icon;
  final VoidCallback? action;
  final String? label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: green, size: 30),
        const SizedBox(height: 12),
        Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
        if (action != null) ...[
          const SizedBox(height: 14),
          OutlinedButton(onPressed: action, child: Text(label!)),
        ],
      ],
    ),
  );
}

class RemoteSection<T> extends StatelessWidget {
  const RemoteSection({super.key, required this.future, required this.retry, required this.builder});
  final Future<T> future;
  final VoidCallback retry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator(semanticsLabel: 'Cargando')),
        );
      }
      if (snapshot.hasError) {
        final error = snapshot.error!;
        return StatusPanel(
          message: failureText(error), action: retry, label: 'Reintentar',
          icon: error is AppFailure && error.offline ? Icons.wifi_off : Icons.error_outline,
        );
      }
      return builder(snapshot.data as T);
    },
  );
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size, child: CustomPaint(painter: _BrandPainter()),
  );
}

class _BrandPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 48, 48), const Radius.circular(15)), Paint()..color = green);
    final receipt = Path()
      ..moveTo(14, 10)..lineTo(29, 10)..lineTo(35, 16)..lineTo(35, 36)
      ..lineTo(30, 33)..lineTo(25, 36)..lineTo(20, 33)..lineTo(14, 36)..close();
    canvas.drawPath(receipt, Paint()..color = ivory);
    canvas.drawPath(Path()..moveTo(29, 10)..lineTo(35, 16)..lineTo(29, 16)..close(), Paint()..color = amber);
    canvas.drawPath(
      Path()..moveTo(19, 20)..lineTo(24, 28)..lineTo(30, 19),
      Paint()..color = green..style = PaintingStyle.stroke..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_BrandPainter oldDelegate) => false;
}
