/// Seat availability and fare, from RailRadar's `/trains/{n}/seats` and
/// `/trains/{n}/fare`. Third-party data: shown as a guide, not a booking.

class TrainBasics {
  final String number;
  final String name;
  final String sourceCode;
  final String sourceName;
  final String destinationCode;
  final String destinationName;

  /// Classes this train actually has, e.g. ["1A","2A","3A"].
  final List<String> classes;

  const TrainBasics({
    required this.number,
    required this.name,
    required this.sourceCode,
    required this.sourceName,
    required this.destinationCode,
    required this.destinationName,
    required this.classes,
  });

  factory TrainBasics.fromJson(Map<String, dynamic> data) {
    final t = (data['train'] as Map<String, dynamic>?) ?? data;
    final src = (t['source'] as Map<String, dynamic>?) ?? const {};
    final dst = (t['destination'] as Map<String, dynamic>?) ?? const {};
    final raw = (t['availableClasses'] ?? t['classes']) as List<dynamic>? ?? const [];
    return TrainBasics(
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
