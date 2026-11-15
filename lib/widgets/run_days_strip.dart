import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/l10n.dart';

/// Seven small pills (Mon..Sun): filled for the days a train runs, with a ring
/// around [highlight] (the weekday of the chosen date). An empty [days] set means
/// "unknown" and shows every day as running.
class RunDaysStrip extends StatelessWidget {
  final Set<int> days;
  final int? highlight;

  const RunDaysStrip({super.key, required this.days, this.highlight});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final muted = AppTheme.mutedColor(context);
    return Row(
      children: [
        for (var d = 1; d <= 7; d++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: d == 7 ? 0 : 4),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: (days.isEmpty || days.contains(d)) ? primary.withValues(alpha: 0.14) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: d == highlight ? primary : AppTheme.borderColor(context),
                    width: d == highlight ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  L10n.weekdayShort(d),
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: (days.isEmpty || days.contains(d)) ? primary : muted.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
