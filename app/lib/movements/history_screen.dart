import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api.dart';
import '../core/format.dart';
import '../core/month_picker.dart';
import '../core/widgets.dart';
import 'movement.dart';
import 'movement_tile.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.service, required this.revision, required this.openEditor});
  final MovementService service;
  final int revision;
  final void Function(Movement?) openEditor;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const _files = MethodChannel('va.vuelto/files');
  final _search = TextEditingController();
  String? _currency;
  String? _kind;
  DateTime? _month;
  Timer? _debounce;
  bool _exporting = false;
  late Future<List<Movement>> _future = widget.service.list(_query);

  Map<String, String> get _query => {
    if (_search.text.trim().isNotEmpty) 'search': _search.text.trim(),
    if (_currency != null) 'currency': _currency!,
    if (_kind != null) 'kind': _kind!,
    if (_month != null) 'month': monthKey(_month!),
  };

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) _future = widget.service.list(_query);
  }

  void _refresh() {
    _debounce?.cancel();
    setState(() => _future = widget.service.list(_query));
  }

  Future<void> _chooseMonth() async {
    final selected = await pickMonth(context, _month ?? caracasToday());
    if (!mounted || selected == null) return;
    _month = selected;
    _refresh();
  }

  Future<void> _export() async {
    if (_exporting) return;
    final query = _query;
    setState(() => _exporting = true);
    try {
      final bytes = await widget.service.api.csv(query);
      if (!mounted) return;
      final filterMonth = query['month'] ?? 'historial';
      final saved = await _files.invokeMethod<bool>('saveCsv', {
        'name': 'vuelto-va-$filterMonth.csv',
        'bytes': bytes,
      });
      if (mounted && saved == true) showMessage(context, 'CSV guardado');
    } on PlatformException {
      if (mounted) showMessage(context, 'No se pudo guardar el CSV. Vuelve a intentar.');
    } catch (error) {
      if (mounted) showMessage(context, failureText(error));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    children: [
      TextField(
        controller: _search, textInputAction: TextInputAction.search, maxLength: 8000,
        onChanged: (_) {
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 260), _refresh);
        },
        onSubmitted: (_) => _refresh(),
        decoration: const InputDecoration(
          labelText: 'Busca por categoría o nota', prefixIcon: Icon(Icons.search), counterText: '',
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8, runSpacing: 0,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ActionChip(
            avatar: const Icon(Icons.calendar_month_outlined, size: 18),
            label: Text(_month == null ? 'Todos los meses' : monthLabel(_month!)),
            onPressed: _chooseMonth,
          ),
          if (_month != null) IconButton(tooltip: 'Quitar filtro de mes', icon: const Icon(Icons.close),
              onPressed: () { _month = null; _refresh(); }),
          _filter('Moneda', _currency, const {'VES': 'Bs.', 'USD': 'USD'}, (value) {
            _currency = value;
            _refresh();
          }),
          _filter('Tipo', _kind, const {'expense': 'Gasto', 'income': 'Ingreso'}, (value) {
            _kind = value;
            _refresh();
          }),
        ],
      ),
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: _exporting ? null : _export, icon: const Icon(Icons.download_outlined),
          label: Text(_exporting ? 'Exportando…' : 'Exportar CSV'),
        ),
      ),
      const SizedBox(height: 8),
      RemoteSection(future: _future, retry: _refresh, builder: _entries),
    ],
  );

  Widget _filter(String label, String? value, Map<String, String> labels, ValueChanged<String?> onChange) =>
      PopupMenuButton<String>(
        tooltip: 'Filtrar por ${label.toLowerCase()}',
        position: PopupMenuPosition.under,
        itemBuilder: (_) => [
          const PopupMenuItem(value: '', child: Text('Todos')),
          for (final entry in labels.entries) PopupMenuItem(value: entry.key, child: Text(entry.value)),
        ],
        onSelected: (chosen) => onChange(chosen.isEmpty ? null : chosen),
        child: Chip(
          label: Text(labels[value] ?? label),
          deleteIcon: const Icon(Icons.expand_more, size: 18),
          onDeleted: null,
          avatar: const Icon(Icons.expand_more, size: 18),
        ),
      );

  Widget _entries(List<Movement> entries) {
    if (entries.isEmpty) {
      return StatusPanel(
        message: _query.isEmpty ? 'Aún no tienes movimientos.' : 'No hay movimientos con estos filtros.',
        icon: Icons.receipt_long_outlined,
        action: _query.isEmpty ? () => widget.openEditor(null) : () {
          _search.clear();
          _month = null;
          _currency = null;
          _kind = null;
          _refresh();
        },
        label: _query.isEmpty ? 'Anotar movimiento' : 'Quitar filtros',
      );
    }
    final grouped = <DateTime, List<Movement>>{};
    for (final entry in entries) {
      grouped.putIfAbsent(entry.date, () => []).add(entry);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in grouped.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 14, 4, 7),
            child: Text(dateLabel(group.key), style: Theme.of(context).textTheme.titleSmall),
          ),
          for (final entry in group.value)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: MovementTile(movement: entry, onTap: () => widget.openEditor(entry)),
            ),
        ],
      ],
    );
  }
}
