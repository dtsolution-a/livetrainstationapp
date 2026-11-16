import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../models/reservation.dart';
import '../theme/app_theme.dart';
import '../utils/l10n.dart';
import '../utils/seat_status.dart';

/// The part of a train card that opens up: quota, then either the 14-day seat
/// calendar or the fare breakup for the class the card is showing.
class FareDetailsPanel extends StatefulWidget {
  final SeatCalendar calendar;
  final FareQuote fare;
  final String classCode;
  final String quota;
  final DateTime date;
  final ValueChanged<String> onQuota;

  const FareDetailsPanel({
    super.key,
    required this.calendar,
    required this.fare,
    required this.classCode,
    required this.quota,
    required this.date,
    required this.onQuota,
  });

  static const quotas = ['GN', 'TQ', 'PT', 'LD', 'SS'];

  @override
  State<FareDetailsPanel> createState() => _FareDetailsPanelState();
}

class _FareDetailsPanelState extends State<FareDetailsPanel> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('quota'.tr(), style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 0,
            children: [
              for (final q in FareDetailsPanel.quotas)
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  label: Text('quota_${q.toLowerCase()}'.tr()),
                  selected: widget.quota == q,
                  onSelected: (_) => widget.onQuota(q),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 0, icon: const Icon(Icons.event_seat_rounded, size: 18), label: Text('tab_seats'.tr())),
              ButtonSegment(value: 1, icon: const Icon(Icons.currency_rupee_rounded, size: 18), label: Text('tab_fare'.tr())),
            ],
            selected: {_tab},
            onSelectionChanged: (s) => setState(() => _tab = s.first),
            showSelectedIcon: false,
          ),
          const SizedBox(height: 10),
          if (_tab == 0) _seats(theme) else _fare(theme),
          const SizedBox(height: 10),
          Text('sf_disclaimer'.tr(), style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _seats(ThemeData theme) {
    final muted = AppTheme.mutedColor(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('sf_by_date'.tr(), style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        for (final d in widget.calendar.days)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: DateUtils.isSameDay(d.date, widget.date) ? theme.colorScheme.primary : AppTheme.borderColor(context),
                width: DateUtils.isSameDay(d.date, widget.date) ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 88,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(L10n.dayMonth(d.date), style: theme.textTheme.titleMedium),
                      Text(L10n.weekdayShort(d.date.weekday), style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                    ],
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: seatStatusColor(d).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        seatStatusText(d),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: seatStatusColor(d)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  String _label(FareItem item) => switch (item) {
        FareItem.base => 'fare_base'.tr(),
        FareItem.reservation => 'fare_reservation'.tr(),
        FareItem.superfast => 'fare_superfast'.tr(),
        FareItem.tatkal => 'fare_tatkal'.tr(),
        FareItem.dynamic => 'fare_dynamic'.tr(),
        FareItem.catering => 'fare_catering'.tr(),
        FareItem.gst => 'fare_gst'.tr(),
        FareItem.other => 'fare_other'.tr(),
      };

  Widget _fare(ThemeData theme) {
    final muted = AppTheme.mutedColor(context);
    final fare = widget.fare;
    Widget row(String label, String value, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Expanded(child: Text(label, style: bold ? theme.textTheme.titleMedium : theme.textTheme.bodyMedium)),
              Text('₹$value', style: bold ? theme.textTheme.titleMedium : theme.textTheme.bodyMedium),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${widget.classCode} · ${'quota_${widget.quota.toLowerCase()}'.tr()}',
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
        const SizedBox(height: 6),
        for (final l in fare.lines) row(_label(l.item), formatInr(l.amount)),
        const Divider(height: 18),
        row('fare_total'.tr(), formatInr(fare.total), bold: true),
      ],
    );
  }
}
