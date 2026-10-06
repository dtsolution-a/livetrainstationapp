import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../models/train_history.dart';
import '../theme/app_theme.dart';
import '../widgets/history_timeline.dart';

class TrainHistoryResultScreen extends StatelessWidget {
  final TrainHistory data;

  const TrainHistoryResultScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: theme.colorScheme.surface,
            foregroundColor: theme.colorScheme.onSurface,
            expandedHeight: 140,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [theme.colorScheme.surface, theme.colorScheme.surface]
                        : [AppTheme.mint.withValues(alpha: 0.3), Colors.transparent],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 60, left: 24, right: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${data.trainName} (${data.trainNumber})',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${data.sourceStationName} → ${data.destinationStationName}  ·  ${data.journeyDate}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppTheme.mutedColor(context),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(24),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                HistoryTimeline(
                  entries: data.stations.map((s) {
                    return TimelineEntryData(
                      stationCode: s.stationCode,
                      stationName: s.stationName,
                      isStoppage: true,
                      state: TimelineDotState.passed,
                      platform: s.platform,
                      arrivalScheduled: s.arrival.scheduled,
                      arrivalActual: s.arrival.actual,
                      arrivalDelayLabel: s.arrival.delay > 0 ? 'delay_plus_m'.tr(args: ['${s.arrival.delay}']) : 'on_time'.tr(),
                      arrivalDelayed: s.arrival.delay > 0,
                      departureScheduled: s.departure.scheduled,
                      departureActual: s.departure.actual,
                      departureDelayLabel: s.departure.delay > 0 ? 'delay_plus_m'.tr(args: ['${s.departure.delay}']) : 'on_time'.tr(),
                      departureDelayed: s.departure.delay > 0,
                    );
                  }).toList(),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
