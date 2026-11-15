import 'package:easy_localization/easy_localization.dart';
import '../utils/l10n.dart';
import 'package:flutter/material.dart';

import '../models/pnr_status.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_card.dart';
import '../widgets/premium_button.dart';
import 'live_screen.dart';

class PnrResultScreen extends StatelessWidget {
  final PnrStatus data;

  const PnrResultScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = AppTheme.mutedColor(context);
    final journey = data.journey;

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
                          'pnr_n'.tr(args: [data.pnr]),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppTheme.mutedColor(context),
                          ),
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text('journey_details'.tr(), style: theme.textTheme.titleLarge)),
                          if (data.chartStatus.isNotEmpty) _chip(L10n.chartStatus(data.chartStatus), theme.colorScheme.primary),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(journey.source.name, style: theme.textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Text(journey.dateOfJourney, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary)),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Icon(Icons.arrow_forward_rounded, size: 24, color: muted),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(journey.destination.name, style: theme.textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right),
                                const SizedBox(height: 4),
                                Text(journey.arrivalDate, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Divider(color: theme.dividerColor.withValues(alpha: 0.5)),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('class_quota_line'.tr(args: [journey.travelClass, journey.quota]), style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
                          Text(L10n.km(journey.distance, digits: 0), style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
                        ],
                      ),
                      if (journey.boardingPoint.name.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text('boarding_line'.tr(args: [journey.boardingPoint.name]), style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
                      ],
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Divider(color: theme.dividerColor.withValues(alpha: 0.5)),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('booking_fare'.tr(), style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
                          Text('₹${data.booking.fare}', style: theme.textTheme.headlineMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      if (data.booking.bookingDate.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text('booked_on'.tr(args: [data.booking.bookingDate]), style: theme.textTheme.labelMedium?.copyWith(color: muted)),
                      ],
                      if (L10n.isChartPrepared(data.chartStatus) && _isTrainRunning(journey.dateOfJourney)) ...[
                        const SizedBox(height: 16),
                        PremiumButton(
                          onPressed: () {
                            Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => LiveScreen(initialMode: 'train', initialQuery: data.trainNumber),
                            ));
                          },
                          text: 'live_track_train'.tr(),
                          icon: Icons.online_prediction_rounded,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Text('passenger_status'.tr(), style: theme.textTheme.headlineSmall),
                const SizedBox(height: 16),
                ...data.passengers.map((p) => _passengerCard(context, p, muted, theme)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
      child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }


  bool _isTrainRunning(String doj) {
    if (doj.isEmpty) return false;
    try {
      final parts = doj.split('-');
      if (parts.length == 3) {
        final date = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
        final now = DateTime.now();
        final nowMidnight = DateTime(now.year, now.month, now.day);
        final diff = nowMidnight.difference(date).inDays;
        return diff >= 0 && diff <= 3; // Train running if today is DOJ or up to 3 days after
      }
    } catch (_) {}
    return true; // Fallback
  }

  Widget _passengerCard(BuildContext context, PnrPassenger p, Color muted, ThemeData theme) {
    final color = switch (p.statusGroup) {
      PassengerStatusGroup.confirmed => AppTheme.statusConfirmed,
      PassengerStatusGroup.waitlistOrRac => AppTheme.statusWaitlist,
      PassengerStatusGroup.cancelled => AppTheme.statusCancelled,
      PassengerStatusGroup.other => AppTheme.statusNeutral,
    };

    return PremiumCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 12),
              Text('passenger_n'.tr(args: [p.serialNumber]), style: theme.textTheme.titleMedium),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _chip(L10n.pnrStatus(p.current.status, hindi: context.locale.languageCode != 'en'), color),
              if (p.current.details.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(p.current.details, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
