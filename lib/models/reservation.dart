/// Seat availability and fare, from RailRadar's `/trains/{n}/seats` and
/// `/trains/{n}/fare`. Third-party data: shown as a guide, not a booking.

const _dayCodes = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

/// Weekdays (DateTime.monday..sunday) from RailRadar's ["mon","tue",...].
Set<int> parseRunDays(dynamic raw) {
  final out = <int>{};
  if (raw is List) {
    for (final d in raw) {
      final i = _dayCodes.indexOf(d.toString().toLowerCase());
      if (i >= 0) out.add(i + 1);
    }
  }
  return out;
}

/// Does a train that starts on [runDays] run on [boardingDate] when you board it
/// on day [boardingDay] of its journey (1 = the day it leaves its first station)?
bool trainRunsOn(Set<int> runDays, DateTime boardingDate, {int boardingDay = 1}) {
  if (runDays.isEmpty) return true; // unknown: do not hide it
  final origin = DateTime(boardingDate.year, boardingDate.month, boardingDate.day - (boardingDay - 1));
  return runDays.contains(origin.weekday);
}

/// One stop of a train's route (only what the pickers need).
class TrainStop {
  final String code;
  final String name;
  final bool isHalt;

  /// Day of the journey on which the train leaves this stop (1 = first day).
  final int day;
  final String? arrival;
  final String? departure;

  const TrainStop({
    required this.code,
    required this.name,
    required this.isHalt,
    required this.day,
    this.arrival,
    this.departure,
  });
}

class TrainBasics {
  final String number;
  final String name;
  final String sourceCode;
  final String sourceName;
  final String destinationCode;
  final String destinationName;

  /// Classes this train actually has, e.g. ["1A","2A","3A"].
  final List<String> classes;

  /// Weekdays it starts on (DateTime.monday..sunday); empty if unknown.
  final Set<int> runDays;

  /// Every stop, in order.
  final List<TrainStop> stops;

  const TrainBasics({
    required this.number,
    required this.name,
    required this.sourceCode,
    required this.sourceName,
    required this.destinationCode,
    required this.destinationName,
    required this.classes,
    this.runDays = const {},
    this.stops = const [],
  });

  /// Stops where passengers can get on / off: halts, plus the two ends.
  List<TrainStop> get passengerStops {
    final out = <TrainStop>[];
    for (var i = 0; i < stops.length; i++) {
      if (stops[i].isHalt || i == 0 || i == stops.length - 1) out.add(stops[i]);
    }
    return out;
  }

  factory TrainBasics.fromJson(Map<String, dynamic> data) {
    final t = (data['train'] as Map<String, dynamic>?) ?? data;
    final src = (t['source'] as Map<String, dynamic>?) ?? const {};
    final dst = (t['destination'] as Map<String, dynamic>?) ?? const {};
    final raw = (t['availableClasses'] ?? t['classes']) as List<dynamic>? ?? const [];
    final stops = <TrainStop>[];
    for (final s in (data['route'] as List<dynamic>? ?? const [])) {
      if (s is! Map<String, dynamic>) continue;
      final st = (s['station'] as Map<String, dynamic>?) ?? const {};
      final code = st['code']?.toString() ?? '';
      if (code.isEmpty) continue;
      stops.add(TrainStop(
        code: code,
        name: st['name']?.toString() ?? code,
        isHalt: s['isHalt'] != false,
        day: (s['departureDay'] as num?)?.toInt() ?? (s['arrivalDay'] as num?)?.toInt() ?? 1,
        arrival: s['arrival']?.toString(),
        departure: s['departure']?.toString(),
      ));
    }
    return TrainBasics(
      runDays: parseRunDays(t['runDays']),
      stops: stops,
      number: t['number']?.toString() ?? '',
      name: t['name']?.toString() ?? '',
      sourceCode: src['code']?.toString() ?? '',
      sourceName: src['name']?.toString() ?? '',
      destinationCode: dst['code']?.toString() ?? '',
      destinationName: dst['name']?.toString() ?? '',
      classes: raw.map((e) => e.toString()).toList(),
    );
  }
}

enum SeatKind { available, rac, waitlist, other }

class SeatDay {
  final DateTime date;
  final SeatKind kind;

  /// Seats left when [kind] is available, otherwise the RAC / waiting-list
  /// position (the number the passenger would get today).
  final int? count;

  /// Raw status text from the source, e.g. "GNWL240/WL149" or "TRAIN DEPARTED".
  final String rawStatus;

  const SeatDay({required this.date, required this.kind, required this.count, required this.rawStatus});

  factory SeatDay.fromJson(Map<String, dynamic> json) {
    final code = (json['statusCode']?.toString() ?? '').toUpperCase();
    final kind = switch (code) {
      'AVAILABLE' => SeatKind.available,
      'RAC' => SeatKind.rac,
      'WAITLIST' => SeatKind.waitlist,
      _ => SeatKind.other,
    };
    final count = kind == SeatKind.available
        ? (json['availableSeats'] as num?)?.toInt()
        : (json['waitlistNumber'] as num?)?.toInt();
    return SeatDay(
      date: DateTime.tryParse(json['rawDate']?.toString() ?? json['date']?.toString() ?? '') ?? DateTime.now(),
      kind: kind,
      count: count,
      rawStatus: json['status']?.toString() ?? '',
    );
  }
}

class SeatCalendar {
  final String trainNumber;
  final String trainName;
  final String quotaCode;
  final List<SeatDay> days;

  const SeatCalendar({
    required this.trainNumber,
    required this.trainName,
    required this.quotaCode,
    required this.days,
  });

  factory SeatCalendar.fromJson(Map<String, dynamic> data) => SeatCalendar(
        trainNumber: data['trainNumber']?.toString() ?? '',
        trainName: data['trainName']?.toString() ?? '',
        quotaCode: data['quotaCode']?.toString() ?? '',
        days: (data['calendar'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(SeatDay.fromJson)
            .toList(),
      );
}

enum FareItem { base, reservation, superfast, tatkal, dynamic, catering, gst, other }

class FareLine {
  final FareItem item;
  final num amount;
  const FareLine(this.item, this.amount);
}

class FareQuote {
  final String trainNumber;
  final String trainName;
  final double distanceKm;
  final num total;

  /// Only the charges that are not zero, in the order a passenger reads them.
  final List<FareLine> lines;

  const FareQuote({
    required this.trainNumber,
    required this.trainName,
    required this.distanceKm,
    required this.total,
    required this.lines,
  });

  factory FareQuote.fromJson(Map<String, dynamic> data) {
    final b = (data['breakdown'] as Map<String, dynamic>?) ?? const {};
    num n(String k) => (b[k] as num?) ?? 0;
    final all = <FareLine>[
      FareLine(FareItem.base, n('baseFare')),
      FareLine(FareItem.reservation, n('reservationCharge')),
      FareLine(FareItem.superfast, n('superfastCharge')),
      FareLine(FareItem.tatkal, n('tatkalFare')),
      FareLine(FareItem.dynamic, n('dynamicFare')),
      FareLine(FareItem.catering, n('cateringCharge')),
      FareLine(FareItem.gst, n('goodsServiceTax') + n('wpServiceTax')),
      FareLine(FareItem.other, n('otherCharge') + n('fuelAmount')),
    ];
    return FareQuote(
      trainNumber: data['trainNumber']?.toString() ?? '',
      trainName: data['trainName']?.toString() ?? '',
      distanceKm: (data['distance'] as num?)?.toDouble() ?? 0,
      total: n('totalFare'),
      lines: all.where((l) => l.amount != 0).toList(),
    );
  }
}

/// One row of "trains between two stations" (RailRadar `/trains/between/{from}/{to}`).
class TrainBetween {
  final String number;
  final String name;
  final String type;
  final Set<int> runDays;
  final String fromCode;
  final String fromName;
  final String? departure;
  final int fromDay;
  final String toCode;
  final String toName;
  final String? arrival;
  final int toDay;
  final double distanceKm;
  final int durationMin;
  final int halts;

  const TrainBetween({
    required this.number,
    required this.name,
    required this.type,
    required this.runDays,
    required this.fromCode,
    required this.fromName,
    required this.departure,
    required this.fromDay,
    required this.toCode,
    required this.toName,
    required this.arrival,
    required this.toDay,
    required this.distanceKm,
    required this.durationMin,
    required this.halts,
  });

  factory TrainBetween.fromJson(Map<String, dynamic> j) {
    final t = (j['train'] as Map<String, dynamic>?) ?? const {};
    final f = (j['from'] as Map<String, dynamic>?) ?? const {};
    final to = (j['to'] as Map<String, dynamic>?) ?? const {};
    return TrainBetween(
      number: t['number']?.toString() ?? '',
      name: t['name']?.toString() ?? '',
      type: t['type']?.toString() ?? '',
      runDays: parseRunDays(t['runDays']),
      fromCode: f['code']?.toString() ?? '',
      fromName: f['name']?.toString() ?? '',
      departure: f['departure']?.toString(),
      fromDay: (f['day'] as num?)?.toInt() ?? 1,
      toCode: to['code']?.toString() ?? '',
      toName: to['name']?.toString() ?? '',
      arrival: to['arrival']?.toString(),
      toDay: (to['day'] as num?)?.toInt() ?? 1,
      distanceKm: (j['distance'] as num?)?.toDouble() ?? 0,
      durationMin: (j['duration'] as num?)?.toInt() ?? 0,
      halts: (j['totalHaltsBetween'] as num?)?.toInt() ?? 0,
    );
  }

  bool runsOn(DateTime boardingDate) => trainRunsOn(runDays, boardingDate, boardingDay: fromDay);

  /// The weekdays on which the train leaves [fromCode] (its start days shifted by the
  /// days already travelled), for showing the "runs on" strip.
  Set<int> get boardingRunDays => {for (final d in runDays) ((d - 1 + (fromDay - 1)) % 7) + 1};

  /// Days the train spends on the road after the day it leaves [fromCode].
  int get extraDays => toDay > fromDay ? toDay - fromDay : 0;
}

/// 1234567 -> "12,34,567" (Indian digit grouping), no currency symbol.
String formatInr(num value) {
  final s = value.round().abs().toString();
  final sign = value < 0 ? '-' : '';
  if (s.length <= 3) return '$sign$s';
  final head = s.substring(0, s.length - 3);
  final tail = s.substring(s.length - 3);
  final groups = <String>[];
  for (var i = head.length; i > 0; i -= 2) {
    groups.insert(0, head.substring(i - 2 < 0 ? 0 : i - 2, i));
  }
  return '$sign${groups.join(',')},$tail';
}
