import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../movements/movement.dart';
import '../movements/movement_tile.dart';
import 'balance_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.api, required this.currency, required this.onCurrency,
    required this.revision, required this.openEditor});
  final Api api;
  final String currency;
  final ValueChanged<String> onCurrency;
  final int revision;
  final void Function(Movement?) openEditor;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<Json> _future = _fetch();

  Future<Json> _fetch() async =>
      await widget.api.json('GET', '/home', query: {'currency': widget.currency}) as Json;

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currency != widget.currency || oldWidget.revision != widget.revision) _future = _fetch();
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: () async {
      final request = _fetch();
      setState(() => _future = request);
      try {
        await request;
      } catch (_) {
        // El estado de la pantalla muestra el error de la consulta.
        if (mounted) setState(() {});
      }
    },
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Row(
          children: [
            Expanded(child: Text('Este mes', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800))),
            CurrencyPicker(currency: widget.currency, onChanged: widget.onCurrency),
          ],
        ),
        const SizedBox(height: 14),
        RemoteSection(future: _future, retry: () => setState(() => _future = _fetch()), builder: _content),
      ],
    ),
  );

  Widget _content(Json data) {
    final summary = Summary.fromJson(data['summary'] as Json);
    final recent = Movement.parseList(data['recent'] as List);
    final hasMovements = data['has_movements'] as bool;
    final add = FilledButton.icon(
      onPressed: () => widget.openEditor(null),
      icon: const Icon(Icons.add),
      label: const Text('Anotar movimiento'),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BalanceCard(title: 'Balance del mes', summary: summary, currency: widget.currency),
        const SizedBox(height: 16),
        if (hasMovements) add,
        if (recent.isEmpty)
          StatusPanel(
            message: hasMovements ? 'Todavía no tienes movimientos en esta moneda.' : 'Anota tu primer movimiento',
            icon: Icons.receipt_long_outlined,
            action: hasMovements ? null : () => widget.openEditor(null),
            label: 'Anotar movimiento',
          )
        else ...[
          const SizedBox(height: 24),
          Text('Movimientos recientes', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: ink)),
          const SizedBox(height: 10),
          for (final movement in recent)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: MovementTile(movement: movement, onTap: () => widget.openEditor(movement), showDate: true),
            ),
        ],
      ],
    );
  }
}
