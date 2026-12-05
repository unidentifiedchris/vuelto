import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../core/api.dart';
import '../core/format.dart';
import '../core/widgets.dart';
import 'movement.dart';

enum MovementChange { saved, deleted }

Future<MovementChange?> openMovement(
  BuildContext context, MovementService service, String currency, {Movement? movement}
) => showModalBottomSheet<MovementChange>(
  context: context, isScrollControlled: true, useSafeArea: true, showDragHandle: true,
  builder: (context) => _MovementEditor(service: service, currency: currency, movement: movement),
);

class _MovementEditor extends StatefulWidget {
  const _MovementEditor({required this.service, required this.currency, this.movement});
  final MovementService service;
  final String currency;
  final Movement? movement;

  @override
  State<_MovementEditor> createState() => _MovementEditorState();
}

class _MovementEditorState extends State<_MovementEditor> {
  final _form = GlobalKey<FormState>();
  final _requestId = const Uuid().v4();
  late final _amount = TextEditingController(
    text: widget.movement == null ? '' : decimalEntry(widget.movement!.minor),
  );
  late final _note = TextEditingController(text: widget.movement?.note);
  late String _kind = widget.movement?.kind ?? 'expense';
  late String _currency = widget.movement?.currency ?? widget.currency;
  late DateTime _date = widget.movement?.date ?? caracasToday();
  late String? _category = widget.movement?.category;
  late String? _payment = widget.movement?.payment;
  late var _categories = widget.service.categories();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save(String category) async {
    if (_busy || !_form.currentState!.validate()) return;
    await _perform(() => widget.service.save({
      if (widget.movement == null) 'request_id': _requestId,
      'kind': _kind, 'currency': _currency, 'entry_date': dateKey(_date),
      'amount_minor': parseMinor(_amount.text), 'category': category,
      'note': _note.text, 'payment': _payment,
    }, widget.movement?.id), MovementChange.saved);
  }

  Future<void> _perform(Future<void> Function() action, MovementChange result) async {
    FocusScope.of(context).unfocus();
    setState(() { _error = null; _busy = true; });
    try {
      await action();
      if (mounted) Navigator.pop(context, result);
    } catch (error) {
      if (mounted) setState(() => _error = failureText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar movimiento?'),
        content: const Text('Se borrará de tu historial y de los informes.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirmed == true && mounted && !_busy) {
      await _perform(() => widget.service.delete(widget.movement!.id), MovementChange.deleted);
    }
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final picked = await showDatePicker(
      context: context, initialDate: _date, currentDate: caracasToday(),
      firstDate: DateTime(1900), lastDate: DateTime(9998, 12, 31),
    );
    if (mounted && picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.movement != null;
    return PopScope(
      canPop: !_busy,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(editing ? 'Editar movimiento' : 'Anotar movimiento',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _amount, autofocus: !editing, enabled: !_busy,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [LengthLimitingTextInputFormatter(12)],
                    decoration: InputDecoration(labelText: 'Monto', prefixText: '${currencyLabel(_currency)} '),
                    validator: (text) => parseMinor(text!) == null ? 'Escribe un monto mayor a cero con hasta dos decimales.' : null,
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<String>(
                    segments: const [ButtonSegment(value: 'expense', label: Text('Gasto')),
                        ButtonSegment(value: 'income', label: Text('Ingreso'))],
                    selected: {_kind},
                    onSelectionChanged: _busy ? null : (selection) => setState(() {
                      _kind = selection.single;
                      _category = null;
                    }),
                  ),
                  const SizedBox(height: 8),
                  CurrencyPicker(currency: _currency,
                      onChanged: _busy ? null : (value) => setState(() => _currency = value)),
                  const SizedBox(height: 12),
                  RemoteSection(
                    future: _categories,
                    retry: () => setState(() {
                      _categories = widget.service.categories();
                    }),
                    builder: (available) => _fields(available[_kind]!, editing),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fields(List<String> options, bool editing) {
    final category = options.contains(_category) ? _category! : options.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey(_kind), initialValue: category, isExpanded: true,
          decoration: const InputDecoration(labelText: 'Categoría'),
          items: [for (final item in options) DropdownMenuItem(value: item, child: Text(item))],
          onChanged: _busy ? null : (value) => setState(() => _category = value),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: _busy ? null : _pickDate, icon: const Icon(Icons.event_outlined),
            label: Text(dateLabel(_date))),
        const SizedBox(height: 10),
        TextFormField(
          controller: _note, enabled: !_busy, minLines: 1, maxLines: 4, maxLength: 8000,
          decoration: const InputDecoration(labelText: 'Nota (opcional)', counterText: ''),
        ),
        const SizedBox(height: 12),
        const Text('Medio de pago (opcional)'),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8, runSpacing: 4,
          children: [
            for (final payment in ['Pago móvil', 'Transferencia', 'Efectivo', 'Binance'])
              ChoiceChip(
                label: Text(payment), selected: _payment == payment,
                onSelected: _busy ? null : (selected) => setState(() => _payment = selected ? payment : null),
              ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 14),
        FilledButton(onPressed: _busy ? null : () => _save(category),
            child: Text(_busy ? 'Un momento…' : editing ? 'Guardar cambios' : 'Guardar movimiento')),
        if (editing) TextButton(onPressed: _busy ? null : _delete, child: const Text('Eliminar movimiento')),
      ],
    );
  }
}
