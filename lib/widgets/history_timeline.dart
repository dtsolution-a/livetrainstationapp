import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum TimelineDotState { passed, current, upcoming }

class TimelineEntryData {
  final String stationCode;
  final String stationName;
  final bool isStoppage;
  final TimelineDotState state;
  final String? platform;
  final String? arrivalScheduled;
  final String? arrivalActual;
  final String? arrivalDelayLabel;
  final bool arrivalDelayed;
  final String? departureScheduled;
  final String? departureActual;
  final String? departureDelayLabel;
  final bool departureDelayed;
  final List<String> coachPosition;

  TimelineEntryData({
    required this.stationCode,
    required this.stationName,
    this.isStoppage = true,
    this.state = TimelineDotState.upcoming,
    this.platform,
    this.arrivalScheduled,
    this.arrivalActual,
    this.arrivalDelayLabel,
    this.arrivalDelayed = false,
    this.departureScheduled,
    this.departureActual,
    this.departureDelayLabel,
    this.departureDelayed = false,
    this.coachPosition = const [],
  });
}

class HistoryTimeline extends StatelessWidget {
  final List<TimelineEntryData> entries;

  const HistoryTimeline({super.key, required this.entries});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < entries.length; i++)
          _TimelineRow(
            entry: entries[i],
            isLast: i == entries.length - 1,
          ),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final TimelineEntryData entry;
  final bool isLast;

  const _TimelineRow({required this.entry, required this.isLast});

  Color _dotColor(BuildContext context) {
    final theme = Theme.of(context);
    switch (entry.state) {
      case TimelineDotState.passed:
        return AppTheme.statusConfirmed;
      case TimelineDotState.current:
        return theme.colorScheme.primary;
      case TimelineDotState.upcoming:
        return AppTheme.statusNeutral;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedColor(context);
    final border = AppTheme.borderColor(context);
    final dotColor = _dotColor(context);
    final isCurrent = entry.state == TimelineDotState.current;

    if (!entry.isStoppage) {
      // Collapsed intermediate point: small row, no times/platform.
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 24,
              child: Column(
                children: [
                  Container(width: 6, height: 6, margin: const EdgeInsets.symmetric(vertical: 6), decoration: BoxDecoration(color: dotColor.withValues(alpha: 0.6), shape: BoxShape.circle)),
                  if (!isLast) Expanded(child: Container(width: 2, color: border)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(entry.stationName, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
              ),
            ),
          ],
        ),
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    color: isCurrent ? dotColor : (entry.state == TimelineDotState.passed ? dotColor : Colors.transparent),
                    shape: BoxShape.circle,
                    border: Border.all(color: dotColor, width: 2),
                  ),
                  child: isCurrent ? const Icon(Icons.train, size: 9, color: Colors.white) : null,
                ),
                if (!isLast) Expanded(child: Container(width: 2, color: entry.state == TimelineDotState.upcoming ? border : dotColor)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isCurrent ? theme.colorScheme.primary : border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${entry.stationName} (${entry.stationCode})',
                            style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface),
                          ),
                        ),
                        if (entry.platform != null && entry.platform!.isNotEmpty && entry.platform != '""')
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: border.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(6)),
                            child: Text('pf_n'.tr(args: ['${entry.platform}']), style: TextStyle(fontSize: 10, color: muted, fontWeight: FontWeight.w600)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (entry.arrivalScheduled != null) ...[
                          Expanded(child: _timeCol(context, 'arr_short'.tr(), entry.arrivalScheduled!, entry.arrivalActual, entry.arrivalDelayLabel, entry.arrivalDelayed)),
                        ],
                        if (entry.departureScheduled != null) ...[
                          Expanded(child: _timeCol(context, 'dep_short'.tr(), entry.departureScheduled!, entry.departureActual, entry.departureDelayLabel, entry.departureDelayed)),
                        ],
                      ],
                    ),
                    if (entry.coachPosition.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _CoachStrip(coaches: entry.coachPosition),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timeCol(BuildContext context, String label, String scheduled, String? actual, String? delayLabel, bool delayed) {
    final muted = AppTheme.mutedColor(context);
    final delayColor = delayed ? AppTheme.statusWaitlist : AppTheme.statusConfirmed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: muted)),
        Text(
          (actual != null && actual.isNotEmpty && actual != scheduled) ? actual : scheduled,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        if (delayLabel != null && delayLabel.isNotEmpty)
          Text(delayLabel, style: TextStyle(fontSize: 10, color: delayColor, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _CoachStrip extends StatelessWidget {
  final List<String> coaches;

  const _CoachStrip({required this.coaches});

  @override
  Widget build(BuildContext context) {
    final border = AppTheme.borderColor(context);
    return SizedBox(
      height: 26,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: coaches.length,
        separatorBuilder: (_, _) => const SizedBox(width: 4),
        itemBuilder: (ctx, i) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: border),
          ),
          alignment: Alignment.center,
          child: Text(coaches[i], style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.primary)),
        ),
      ),
    );
  }
}
