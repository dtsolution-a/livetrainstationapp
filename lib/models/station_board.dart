import '../utils/name_localizer.dart';
/// Live arrival/departure board for one station
/// (Rail Radar `/stations/{code}/live`, via the proxy `/station/:code/live`).
class StationBoard {
  final String code;
  final String name;
  final String windowFrom;
  final String windowTo;
  final List<BoardTrain> trains;

  StationBoard({
    required this.code,
    required this.name,
    required this.windowFrom,
    required this.windowTo,
    required this.trains,
  });

  factory StationBoard.fromJson(Map<String, dynamic> json) {
    final station = json['station'] as Map<String, dynamic>? ?? {};
    final window = json['window'] as Map<String, dynamic>? ?? {};
    return StationBoard(
      code: station['code']?.toString() ?? '',
      name: NameLocalizer.station(station['code']?.toString() ?? '', station['name']?.toString() ?? ''),
      windowFrom: window['from']?.toString() ?? '',
      windowTo: window['to']?.toString() ?? '',
      trains: (json['trains'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(BoardTrain.fromJson)
          .toList(),
    );
  }
}

class BoardTrain {
  final String number;
  final String name;
  final String type;
  final String sourceCode;
  final String destinationCode;
  final String? arrival; // "HH:mm" scheduled, null at the origin
  final String? departure; // "HH:mm" scheduled, null at the terminus
  final int? dayOffset;
  /// "at-station" | "upcoming" | "departed" | "scheduled" (raw API value).
  final String liveType;
  final String? platform;
  final int delayMinutes;
  /// Delay-adjusted times from the live feed (ISO 8601), when available.
  final String? expectedArrival;
  final String? expectedDeparture;

  BoardTrain({
    required this.number,
    required this.name,
    required this.type,
    required this.sourceCode,
    required this.destinationCode,
    this.arrival,
    this.departure,
    this.dayOffset,
    required this.liveType,
    this.platform,
    required this.delayMinutes,
    this.expectedArrival,
    this.expectedDeparture,
  });

  static String _code(dynamic v) =>
      v is Map ? (v['code']?.toString() ?? '') : (v?.toString() ?? '');

  factory BoardTrain.fromJson(Map<String, dynamic> json) {
    final train = json['train'] as Map<String, dynamic>? ?? {};
    final stop = json['stop'] as Map<String, dynamic>? ?? {};
    final live = json['live'] as Map<String, dynamic>? ?? {};
    final platform = (live['platform'] ?? stop['platform'])?.toString();
    return BoardTrain(
      number: train['number']?.toString() ?? '',
      name: NameLocalizer.train(train['number']?.toString() ?? '', train['name']?.toString() ?? ''),
      type: train['type']?.toString() ?? '',
      sourceCode: _code(train['source']),
      destinationCode: _code(train['destination']),
      arrival: stop['arrival']?.toString(),
      departure: stop['departure']?.toString(),
      dayOffset: (stop['day'] as num?)?.toInt(),
      liveType: live['type']?.toString() ?? 'scheduled',
      platform: (platform == null || platform.isEmpty) ? null : platform,
      delayMinutes: (live['delayMinutes'] as num?)?.toInt() ?? 0,
      expectedArrival: live['expectedArrivalTime']?.toString(),
      expectedDeparture: live['expectedDepartureTime']?.toString(),
    );
  }

  static DateTime? _scheduled(String? hhmm, DateTime now) {
    if (hhmm == null || !hhmm.contains(':')) return null;
    final p = hhmm.split(':');
    final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
    if (h == null || m == null) return null;
    var t = DateTime(now.year, now.month, now.day, h, m);
    // The board only covers a few hours either side of now, so a time that
    // landed far in the past is really tomorrow's (and vice versa).
    if (t.isBefore(now.subtract(const Duration(hours: 12)))) t = t.add(const Duration(days: 1));
    if (t.isAfter(now.add(const Duration(hours: 12)))) t = t.subtract(const Duration(days: 1));
    return t;
  }

  DateTime? _expected(String? iso, String? scheduled, DateTime now) {
    final parsed = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
    if (parsed != null) return parsed;
    final base = _scheduled(scheduled, now);
    return base?.add(Duration(minutes: delayMinutes));
  }

  /// When the train is really due: expected (delay-adjusted) departure, else
  /// arrival. Used to order the board, so a late train sits where it will
  /// actually be at the station rather than where it was timetabled.
  DateTime sortTime(DateTime now) =>
      _expected(expectedDeparture, departure, now) ??
      _expected(expectedArrival, arrival, now) ??
      now;
}
