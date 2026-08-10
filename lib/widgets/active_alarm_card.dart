import 'package:flutter/material.dart';
import '../providers/alarm_provider.dart';
import '../theme/app_theme.dart';

/// Persistent "an alarm is armed" card, shown wherever it's useful (Home,
/// Live tab). This is the fix for the biggest gap in the old flow: setting
/// an alarm used to show a SnackBar and then vanish from the UI entirely,
/// with no way back to it short of digging through Live tracking for the
/// same train again.
class ActiveAlarmCard extends StatelessWidget {
  final AlarmProvider alarm;
  final VoidCallback onTap;

  const ActiveAlarmCard({super.key, required this.alarm, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final destName = alarm.destName ?? alarm.destCode ?? 'destination';
    final distance = alarm.triggerDistance;
    final subtitle = distance == null
        ? 'Train ${alarm.trainNo}'
        : (distance == 0
            ? 'Train ${alarm.trainNo} · alert on arrival'
            : 'Train ${alarm.trainNo} · alert ${distance.toInt()} km before');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.statusCancelled.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.statusCancelled.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: AppTheme.statusCancelled, shape: BoxShape.circle),
                child: const Icon(Icons.alarm_on_rounded, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Alarm armed for $destName',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    Text(subtitle, style: TextStyle(color: AppTheme.mutedColor(context), fontSize: 12)),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => alarm.cancel(),
                icon: const Icon(Icons.close_rounded, size: 20),
                tooltip: 'Cancel alarm',
                color: AppTheme.mutedColor(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
