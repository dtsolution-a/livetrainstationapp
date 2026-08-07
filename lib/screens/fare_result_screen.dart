import 'package:flutter/material.dart';

import '../models/fare.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_card.dart';

class FareResultScreen extends StatelessWidget {
  final FareBreakdown data;

  const FareResultScreen({super.key, required this.data});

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
                          '${data.from} → ${data.to}  ·  ${data.distance} km  ·  ${data.travelClass}',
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
                  margin: EdgeInsets.zero,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Fare Breakdown', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 16),
                      _fareRow(context, 'Base Fare', data.baseFare, theme),
                      _fareRow(context, 'Reservation', data.reservation, theme),
                      _fareRow(context, 'Superfast', data.superfast, theme),
                      _fareRow(context, 'Catering', data.catering, theme),
                      _fareRow(context, 'Dynamic Fare', data.dynamicFare, theme),
                      _fareRow(context, 'GST', data.gst, theme),
                      if (data.tatkalFare > 0) _fareRow(context, 'Tatkal Fare', data.tatkalFare, theme),
                      if (data.concession > 0) _fareRow(context, 'Concession', -data.concession, theme),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Divider(color: theme.dividerColor.withValues(alpha: 0.5)),
                      ),
                      _fareRow(context, 'Total Fare', data.totalFare, theme, bold: true),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    'Fares are indicative and may vary at the time of booking.',
                    style: theme.textTheme.labelMedium?.copyWith(color: muted),
                    textAlign: TextAlign.center,
                  ),
                ),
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
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: bold ? theme.textTheme.titleMedium : theme.textTheme.bodyMedium?.copyWith(color: muted)),
          Text(
            '₹$value',
            style: bold 
                ? theme.textTheme.headlineSmall?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)
                : theme.textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}
