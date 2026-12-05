import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/format.dart';
import '../core/month_picker.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../home/balance_card.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, required this.api, required this.currency,
    required this.onCurrency, required this.pro, required this.revision, required this.onPlan});
  final Api api;
  final String currency;
  final ValueChanged<String> onCurrency;
  final bool pro;
  final int revision;
  final VoidCallback onPlan;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime? _month;
  late Future<Json> _future = _fetch();

  Future<Json> _fetch() async => await widget.api.json('GET', '/reports', query: {
    'currency': widget.currency,
    if (_month != null) 'month': monthKey(_month!),
  }) as Json;

  @override
  void didUpdateWidget(covariant ReportsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currency != widget.currency || oldWidget.pro != widget.pro || oldWidget.revision != widget.revision) {
      _future = _fetch();
    }
  }

  Future<void> _pick() async {
    final value = await pickMonth(context, _month ?? caracasToday());
    if (mounted && value != null) {
      setState(() { _month = value; _future = _fetch(); });
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    children: [
      Wrap(
        spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          OutlinedButton.icon(onPressed: _pick, icon: const Icon(Icons.calendar_month_outlined),
              label: Text(_month == null ? 'Este mes' : monthLabel(_month!))),
          CurrencyPicker(currency: widget.currency, onChanged: widget.onCurrency),
        ],
      ),
      const SizedBox(height: 14),
      RemoteSection(future: _future, retry: () => setState(() {
        _future = _fetch();
      }), builder: _content),
    ],
  );

  Widget _content(Json data) {
    final currentData = data['current'] as Json;
    final current = Summary.fromJson(currentData);
    final previousData = data['previous'] as Json?;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BalanceCard(title: monthName(current.month), summary: current, currency: widget.currency),
        const SizedBox(height: 20),
        if (current.income == 0 && current.expense == 0)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('No hay movimientos en esta moneda durante el mes.', style: TextStyle(color: muted)),
          ),
        if (previousData == null)
          _ReportPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Informes Pro', style: text.titleLarge),
                const SizedBox(height: 6),
                const Text('Compara con el mes anterior y revisa los totales por categoría.'),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: widget.onPlan, child: const Text('Ver plan Pro')),
              ],
            ),
          )
        else ...[
          _comparison(current, Summary.fromJson(previousData), data['balance_change_minor'] as int),
          const SizedBox(height: 14),
          _categories((currentData['categories'] as List).cast<Json>()),
        ],
      ],
    );
  }

  Widget _comparison(Summary current, Summary previous, int balanceChange) => _ReportPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Comparación mensual', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        _period(monthName(current.month), current),
        const Divider(height: 24),
        _period(monthName(previous.month), previous),
        const Divider(height: 24),
        _line('Cambio del balance', balanceChange, includePositiveSign: true),
      ],
    ),
  );

  Widget _period(String name, Summary values) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      _line('Ingresos', values.income, includePositiveSign: true),
      _line('Gastos', -values.expense),
      _line('Balance', values.balance),
    ],
  );

  Widget _categories(List<Json> rows) => _ReportPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Por categoría', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (rows.isEmpty) const Text('Aún no hay categorías con movimientos este mes.'),
        for (final row in rows)
          _line('${row['category']} · ${kindLabel(row['kind'] as String)}',
            (row['amount_minor'] as int) * (row['kind'] == 'income' ? 1 : -1),
            includePositiveSign: true),
      ],
    ),
  );

  Widget _line(String label, int amount, {bool includePositiveSign = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 8),
        Flexible(child: Text(
          '${includePositiveSign && amount > 0 ? '+' : ''}${money(amount, widget.currency)}',
          textAlign: TextAlign.end,
          style: tabular.copyWith(fontWeight: FontWeight.w700),
        )),
      ],
    ),
  );
}

class _ReportPanel extends StatelessWidget {
  const _ReportPanel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(20)),
    child: Padding(padding: const EdgeInsets.all(18), child: child),
  );
}
