import 'package:flutter/material.dart';

import '../models/availability.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_card.dart';

class AvailabilityResultScreen extends StatelessWidget {
  final Availability data;

  const AvailabilityResultScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = AppTheme.mutedColor(context);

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
                          data.train.trainName.isNotEmpty ? '${data.train.trainName} (${data.train.trainNumber})' : 'Seat Availability',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${data.train.fromStationName} → ${data.train.toStationName}',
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
                PremiumCard(
                  margin: const EdgeInsets.only(bottom: 24),
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Fare Breakdown', style: theme.textTheme.titleMedium?.copyWith(color: muted)),
                      const SizedBox(height: 12),
                      _fareRow(context, 'Base Fare', data.fare.baseFare, theme),
                      _fareRow(context, 'Reservation', data.fare.reservationCharge, theme),
                      _fareRow(context, 'Superfast', data.fare.superfastCharge, theme),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Divider(color: theme.dividerColor.withValues(alpha: 0.5)),
                      ),
                      _fareRow(context, 'Total Fare', data.fare.totalFare, theme, bold: true),
                    ],
                  ),
                ),
                Text('Availability by Date', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 16),
                ...data.days.map((d) => _AvailabilityDayCard(day: d)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fareRow(BuildContext context, String label, num value, ThemeData theme, {bool bold = false}) {
    final muted = AppTheme.mutedColor(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: bold ? theme.textTheme.titleMedium : theme.textTheme.bodyMedium?.copyWith(color: muted)),
          Text(
            '₹$value',
            style: bold 
                ? theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)
                : theme.textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}

class _AvailabilityDayCard extends StatelessWidget {
  final AvailabilityDay day;

  const _AvailabilityDayCard({required this.day});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (day.level) {
      AvailabilityLevel.available => AppTheme.statusConfirmed,
      AvailabilityLevel.limited => AppTheme.statusWaitlist,
      AvailabilityLevel.unavailable => AppTheme.statusCancelled,
      AvailabilityLevel.unknown => AppTheme.statusNeutral,
    };
    final muted = AppTheme.mutedColor(context);

    return PremiumCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(day.date, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(day.availabilityText, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ),
          if (day.predictionPercentage > 0) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: day.predictionPercentage / 100,
                minHeight: 8,
                backgroundColor: color.withValues(alpha: 0.15),
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
            const SizedBox(height: 8),
            Text('${day.prediction} (${day.predictionPercentage}% chance)', style: theme.textTheme.labelMedium?.copyWith(color: muted)),
          ],
        ],
      ),
    );
  }
}
