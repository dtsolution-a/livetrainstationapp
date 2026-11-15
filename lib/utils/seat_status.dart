import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../models/reservation.dart';
import '../theme/app_theme.dart';

/// How one day of a seat calendar reads and what colour it gets.
String seatStatusText(SeatDay d) {
  final n = d.count;
  switch (d.kind) {
    case SeatKind.available:
      return n != null ? 'st_available'.tr(args: ['$n']) : d.rawStatus;
    case SeatKind.rac:
      return n != null ? 'st_rac'.tr(args: ['$n']) : d.rawStatus;
    case SeatKind.waitlist:
      return n != null ? 'st_waitlist'.tr(args: ['$n']) : d.rawStatus;
    case SeatKind.other:
      final raw = d.rawStatus.toUpperCase();
      if (raw.isEmpty || raw.contains('REGRET') || raw.contains('NOT AVAILABLE')) return 'st_not_available'.tr();
      return d.rawStatus;
  }
}

Color seatStatusColor(SeatDay d) {
  switch (d.kind) {
    case SeatKind.available:
      return AppTheme.statusConfirmed;
    case SeatKind.rac:
      return AppTheme.statusWaitlist;
    case SeatKind.waitlist:
      return (d.count ?? 999) <= 30 ? AppTheme.statusWaitlist : AppTheme.statusCancelled;
    case SeatKind.other:
      return AppTheme.statusNeutral;
  }
}

/// The calendar entry for [date] (the API starts the calendar on the journey date).
SeatDay? seatDayFor(SeatCalendar cal, DateTime date) {
  for (final d in cal.days) {
    if (d.date.year == date.year && d.date.month == date.month && d.date.day == date.day) return d;
  }
  return cal.days.isEmpty ? null : cal.days.first;
}
