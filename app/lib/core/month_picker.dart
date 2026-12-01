import 'package:flutter/material.dart';

import 'format.dart';

Future<DateTime?> pickMonth(BuildContext context, DateTime value) =>
  showDialog<DateTime>(context: context, builder: (context) => _MonthDialog(value: value));

class _MonthDialog extends StatefulWidget {
  const _MonthDialog({required this.value});
  final DateTime value;

  @override
  State<_MonthDialog> createState() => _MonthDialogState();
}

class _MonthDialogState extends State<_MonthDialog> {
  late int _year = widget.value.year;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Elige el mes'),
    content: SizedBox(
      width: 340,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(tooltip: 'Año anterior', onPressed: _year <= 1900 ? null : () => setState(() => _year--),
                    icon: const Icon(Icons.chevron_left)),
                Expanded(child: OutlinedButton(
                  onPressed: () async {
                    final year = await showDialog<int>(
                      context: context,
                      builder: (context) => Dialog(
                        child: SizedBox(
                          width: 320, height: 350,
                          child: YearPicker(
                            firstDate: DateTime(1900), lastDate: DateTime(9998, 12, 31),
                            selectedDate: DateTime(_year), currentDate: caracasToday(),
                            onChanged: (value) => Navigator.pop(context, value.year),
                          ),
                        ),
                      ),
                    );
                    if (mounted && year != null) setState(() => _year = year);
                  },
                  child: Text('$_year'),
                )),
                IconButton(tooltip: 'Año siguiente', onPressed: _year >= 9998 ? null : () => setState(() => _year++),
                    icon: const Icon(Icons.chevron_right)),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8, runSpacing: 4,
              children: [
                for (var index = 1; index <= 12; index++)
                  ChoiceChip(
                    label: Text(monthLabel(DateTime(_year, index)).split(' de ').first),
                    selected: widget.value.year == _year && widget.value.month == index,
                    onSelected: (_) => Navigator.pop(context, DateTime(_year, index)),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'))],
  );
}
