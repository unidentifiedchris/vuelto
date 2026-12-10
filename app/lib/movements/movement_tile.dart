import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import 'movement.dart';

class MovementTile extends StatelessWidget {
  const MovementTile({super.key, required this.movement, required this.onTap, this.showDate = false});
  final Movement movement;
  final VoidCallback onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final income = movement.kind == 'income';
    return Material(
      color: paper,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: income ? softGreen : softClay,
                foregroundColor: income ? green : clay,
                child: Icon(income ? Icons.north_east : Icons.south_west, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 12, runSpacing: 3, alignment: WrapAlignment.spaceBetween,
                      children: [
                        Text(movement.category, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(
                          '${income ? '+' : '−'}${money(movement.minor, movement.currency)}',
                          style: tabular.copyWith(fontWeight: FontWeight.w700, color: income ? green : ink),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [kindLabel(movement.kind), if (showDate) dateLabel(movement.date), if (movement.payment != null) movement.payment!].join(' · '),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted),
                    ),
                    if (movement.note.trim().isNotEmpty)
                      Text(movement.note, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: muted)),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}
