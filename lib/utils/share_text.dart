import 'package:easy_localization/easy_localization.dart';

import '../models/live_status.dart';
import 'time_formatter.dart';

/// Builds the message sent when a user shares a train's live status
/// (WhatsApp etc.): train, where it is now, delay, next stop, destination ETA,
/// distance covered and a link that opens the same train on the website.
class LiveShareText {
  LiveShareText._();

  static const siteUrl = 'https://livetrainstation.com';

  /// `https://livetrainstation.com/live?train=12951&date=2026-11-15&src=app`
  static String link(LiveStatus d) {
    final date = RegExp(r'^\d{4}-\d{2}-\d{2}').firstMatch(d.date)?.group(0);
    return '$siteUrl/live?train=${d.trainNumber}${date != null ? '&date=$date' : ''}&src=app';
  }

  static String _delay(int minutes) {
    if (minutes <= 0) return 'share_on_time'.tr();
    if (minutes < 60) return 'share_late_min'.tr(args: ['$minutes']);
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0
        ? 'share_late_h'.tr(args: ['$h'])
        : 'share_late_h_m'.tr(args: ['$h', '$m']);
  }

  static String _time(RouteStation s, {bool arrival = true}) {
    final raw = (arrival ? s.actualArrival : s.actualDeparture)?.isNotEmpty == true
        ? (arrival ? s.actualArrival : s.actualDeparture)!
        : (arrival ? s.scheduledArrival : s.scheduledDeparture) ?? '';
    return raw.isEmpty ? '' : TimeFormatter.format12Hour(raw);
  }

  /// [statusText] is the screen's own "where is the train" sentence
  /// ("Departed from X", "Not started", ...), already in the user's language.
  static String build(LiveStatus d, {required String statusText}) {
    final lines = <String>['\u{1F686} ${d.trainNumber} · ${d.trainName}'];
    if (statusText.isNotEmpty) lines.add('\u{1F4CD} $statusText');

    final route = d.route;
    final idx = route.indexWhere((s) => s.stationCode == d.currentLocation.stationCode);
    if (route.isNotEmpty && idx >= 0) {
      final cur = route[idx];
      final delay = cur.delayDeparture ?? cur.delayArrival;
      if (delay != null) lines.add('⏱ ${_delay(delay)}');

      final lastIdx = d.lastRunIndex;
      final firstIdx = d.firstRunIndex;
      final last = route[lastIdx];

      // Distance covered: this station plus how far along the next leg we are.
      final nextLeg = idx + 1 < route.length ? route[idx + 1] : null;
      final covered = cur.distance +
          (nextLeg != null ? (nextLeg.distance - cur.distance) * d.currentLocation.segmentProgress : 0);

      var nextIdx = route.indexWhere((s) => !s.isCancelled && (s.isHalt || s == last), idx + 1);
      if (nextIdx == -1 || nextIdx > lastIdx) nextIdx = lastIdx;
      if (idx < lastIdx) {
        final next = route[nextIdx];
        if (nextIdx != lastIdx) {
          final away = (next.distance - covered).clamp(0, 99999).toStringAsFixed(0);
          lines.add('➡️ ${'share_next'.tr(args: [next.stationName, _time(next), away])}');
        }
        lines.add('\u{1F3C1} ${'share_dest'.tr(args: [last.stationName, _time(last)])}');
      } else {
        lines.add('\u{1F3C1} ${last.stationName} · ${_time(last)}');
      }

      final total = last.distance - route[firstIdx].distance;
      if (total > 0) {
        final done = (covered - route[firstIdx].distance).clamp(0, total);
        final pct = (done / total * 100).round();
        lines.add('\u{1F4CF} ${'share_progress'.tr(args: [
          done.toStringAsFixed(0),
          total.toStringAsFixed(0),
          (total - done).toStringAsFixed(0),
          '$pct',
        ])}');
      }
    }

    if (d.lastUpdate.isNotEmpty) {
      final t = TimeFormatter.format12Hour(d.lastUpdate);
      if (t.isNotEmpty) lines.add('\u{1F552} ${'share_updated'.tr(args: [t])}');
    }

    lines
      ..add('')
      ..add('${'share_track'.tr()}\n${link(d)}');
    return lines.join('\n');
  }
}
