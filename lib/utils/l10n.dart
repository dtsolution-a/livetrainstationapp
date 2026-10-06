import 'package:easy_localization/easy_localization.dart';

/// Locale-aware formatting for text that is assembled in code rather than
/// taken verbatim from the (already localized) API response: dates, units,
/// delays and the few API enum values that are shown to the user.
///
/// Machine values from the API (status codes, class codes, timestamps) are
/// never translated at the source - the app decides what to show for them.
class L10n {
  L10n._();

  static const _months = [
    'jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec',
  ];
  static const _weekdaysShort = [
    'mon_short', 'tue_short', 'wed_short', 'thu_short', 'fri_short', 'sat_short', 'sun_short',
  ];

  /// 1-12.
  static String month(int month) => _months[month - 1].tr();

  /// DateTime.weekday: 1 = Monday ... 7 = Sunday.
  static String weekdayShort(int weekday) => _weekdaysShort[weekday - 1].tr();

  /// "5 Oct" / "5 अक्टूबर".
  static String dayMonth(DateTime dt) => '${dt.day} ${month(dt.month)}';

  static String km(num value, {int digits = 1}) =>
      'distance_km'.tr(args: [value.toStringAsFixed(digits)]);

  /// "5h 30m" / "5 घं 30 मि".
  static String duration(int minutes) =>
      'duration_h_m'.tr(args: ['${minutes ~/ 60}', '${minutes % 60}']);

  /// "AM"/"PM" in the active language, from a 24-hour clock hour.
  static String amPm(int hour24) => (hour24 >= 12 ? 'pm' : 'am').tr();

  /// "35M LATE" / "35 मिनट देर"; "1H 5M LATE" / "1 घंटे 5 मिनट देर".
  static String late(int minutes) {
    if (minutes < 60) return 'late_min'.tr(args: ['$minutes']);
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0
        ? 'late_h'.tr(args: ['$h'])
        : 'late_h_m'.tr(args: ['$h', '$m']);
  }

  /// The onboarding "skip" path stores the English default name "Yatri".
  static String displayName(String name) => name == 'Yatri' ? 'yatri'.tr() : name;

  /// Whether the PNR chart has been prepared. Reads the raw English value
  /// from the API; "Chart Not Prepared" also contains "prepared".
  static bool isChartPrepared(String raw) {
    final s = raw.toLowerCase();
    return s.contains('prepared') && !s.contains('not');
  }

  /// Localized label for the PNR chart status; unknown values pass through.
  static String chartStatus(String raw) {
    final s = raw.toLowerCase();
    if (!s.contains('prepared')) return raw;
    return isChartPrepared(raw) ? 'chart_prepared'.tr() : 'chart_not_prepared'.tr();
  }

  /// PNR booking status such as "CNF", "RAC 12" or "GNWL 5/WL 3". In Hindi the
  /// word is added in front of the original code (which stays visible, since
  /// that is what appears on the ticket); English shows the code unchanged.
  static String pnrStatus(String raw, {required bool hindi}) {
    if (!hindi) return raw;
    final s = raw.trim().toUpperCase();
    String? key;
    if (s.startsWith('CNF')) {
      key = 'pnr_st_cnf';
    } else if (s.startsWith('CAN')) {
      key = 'pnr_st_can';
    } else if (s.startsWith('RAC')) {
      key = 'pnr_st_rac';
    } else if (RegExp(r'^(W/?L|[A-Z]{2,4}WL)').hasMatch(s)) {
      key = 'pnr_st_wl';
    }
    return key == null ? raw : '${key.tr()} · $raw';
  }
}
