import '../utils/name_localizer.dart';
/// One entry of the live API's `exceptions` array (e.g. DIVERTED).
class TrainNotice {
  final String type;
  final String message;

  const TrainNotice({required this.type, required this.message});

  bool get isDiversion => type.toUpperCase() == 'DIVERTED';

  factory TrainNotice.fromJson(Map<String, dynamic> json) => TrainNotice(
        type: json['type']?.toString() ?? '',
        message: json['message']?.toString() ?? '',
      );
}

/// A PARTIALLY_CANCELLED exception: the train now starts later (SOURCE) or
/// ends earlier (DESTINATION) than scheduled. Stations in the cancelled part
/// stay in `route` with status `cancelled`.
class PartialCancellation {
  final bool isSource;
  final String originalCode;
  final String newCode;

  const PartialCancellation({required this.isSource, required this.originalCode, required this.newCode});

  static PartialCancellation? tryParse(Map<String, dynamic> exception) {
    final p = exception['partiallyCancelled'];
    if (p is! Map<String, dynamic>) return null;
    final orig = (p['originalStation'] as Map<String, dynamic>?)?['code']?.toString() ?? '';
    final next = (p['newStation'] as Map<String, dynamic>?)?['code']?.toString() ?? '';
    if (orig.isEmpty || next.isEmpty) return null;
    return PartialCancellation(isSource: p['changeType'] == 'SOURCE', originalCode: orig, newCode: next);
  }
}

/// A RESCHEDULED exception: the train leaves its origin later than planned.
/// The route's actual times already include the delay.
class Reschedule {
  final String stationCode;
  final String time; // new departure, e.g. "13:30"
  final int delayMinutes;

  const Reschedule({required this.stationCode, required this.time, required this.delayMinutes});

  static Reschedule? tryParse(Map<String, dynamic> exception) {
    final r = exception['rescheduled'];
    if (r is! Map<String, dynamic>) return null;
    final code = (r['station'] as Map<String, dynamic>?)?['code']?.toString() ?? '';
    // The live endpoint labels the departure time "originalTime"; the list
    // endpoint calls it "newDepartureTime". Accept either.
    final time = (r['newDepartureTime'] ?? r['originalTime'])?.toString() ?? '';
    final delay = (r['delayMinutes'] as num?)?.toInt() ?? 0;
    if (code.isEmpty || time.isEmpty) return null;
    return Reschedule(stationCode: code, time: time, delayMinutes: delay);
  }
}

/// A station the train will not serve because of a diversion.
class SkippedStation {
  final String code;
  final String name;
  final String? scheduledArrival;
  final String? scheduledDeparture;

  const SkippedStation({
    required this.code,
    required this.name,
    this.scheduledArrival,
    this.scheduledDeparture,
  });

  factory SkippedStation.fromJson(Map<String, dynamic> json) => SkippedStation(
        code: json['code']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        scheduledArrival: json['scheduledArrival']?.toString(),
        scheduledDeparture: json['scheduledDeparture']?.toString(),
      );
}

/// Details of a DIVERTED exception: where the train leaves its normal path,
/// where it rejoins, which scheduled stations it now skips, and which
/// stations make up the new path (those are already part of `route`).
class Diversion {
  final String fromCode;
  final String fromName;
  final String toCode;
  final String toName;
  final String message;
  final List<SkippedStation> skipped;
  final Set<String> divertedCodes;

  const Diversion({
    required this.fromCode,
    required this.fromName,
    required this.toCode,
    required this.toName,
    required this.message,
    required this.skipped,
    required this.divertedCodes,
  });

  /// Same diversion with station names replaced from [names] (code -> name);
  /// codes missing from [names] keep the API's name.
  Diversion withNames(Map<String, String> names) => Diversion(
        fromCode: fromCode,
        fromName: names[fromCode] ?? fromName,
        toCode: toCode,
        toName: names[toCode] ?? toName,
        message: message,
        skipped: skipped
            .map((s) => SkippedStation(
                  code: s.code,
                  name: names[s.code] ?? s.name,
                  scheduledArrival: s.scheduledArrival,
                  scheduledDeparture: s.scheduledDeparture,
                ))
            .toList(),
        divertedCodes: divertedCodes,
      );

  factory Diversion.fromJson(Map<String, dynamic> exception) {
    final d = exception['diverted'] as Map<String, dynamic>? ?? const {};
    final from = d['from'] as Map<String, dynamic>? ?? const {};
    final to = d['to'] as Map<String, dynamic>? ?? const {};
    return Diversion(
      fromCode: from['code']?.toString() ?? '',
      fromName: from['name']?.toString() ?? '',
      toCode: to['code']?.toString() ?? '',
      toName: to['name']?.toString() ?? '',
      message: exception['message']?.toString() ?? '',
      skipped: (d['skippedStations'] as List<dynamic>? ?? [])
          .map((e) => SkippedStation.fromJson(e as Map<String, dynamic>))
          .toList(),
      divertedCodes: (d['divertedRoute'] as List<dynamic>? ?? [])
          .map((e) => (e as Map<String, dynamic>)['stationCode']?.toString() ?? '')
          .where((c) => c.isNotEmpty)
          .toSet(),
    );
  }
}
class TimeInfo {
  final String scheduled;
  final String actual;
  final String delay;

  TimeInfo({required this.scheduled, required this.actual, required this.delay});

  factory TimeInfo.fromJson(Map<String, dynamic>? json) {
    return TimeInfo(
      scheduled: json?['scheduled']?.toString() ?? '',
      actual: json?['actual']?.toString() ?? '',
      delay: json?['delay']?.toString() ?? '',
    );
  }

  bool get isDelayed => delay.isNotEmpty && delay.toLowerCase() != 'on time' && delay != '0';
}

class CurrentLocation {
  final String stationCode;
  final String stationName;
  final int sequence;
  final String status;
  final bool isHalt;
  final double segmentProgress;
  final double distanceFromOriginKm;

  CurrentLocation({
    required this.stationCode,
    this.stationName = '',
    required this.sequence,
    required this.status,
    required this.isHalt,
    required this.segmentProgress,
    this.distanceFromOriginKm = 0.0,
  });

  factory CurrentLocation.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return CurrentLocation(
          stationCode: '', sequence: 0, status: '', isHalt: false, segmentProgress: 0);
    }
    return CurrentLocation(
      stationCode: json['stationCode']?.toString() ?? '',
      stationName: NameLocalizer.station(json['stationCode']?.toString() ?? '', json['stationName']?.toString() ?? ''),
      sequence: (json['sequence'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? '',
      isHalt: json['isHalt'] == true,
      segmentProgress: (json['segmentProgress'] as num?)?.toDouble() ?? 0.0,
      distanceFromOriginKm: (json['distanceFromOriginKm'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'stationCode': stationCode,
        'sequence': sequence,
        'status': status,
        'isHalt': isHalt,
        'segmentProgress': segmentProgress,
      };
}

class RouteStation {
  final int sequence;
  final String stationCode;
  final String stationName;
  final bool isHalt;
  final String? scheduledArrival;
  final String? scheduledDeparture;
  final String? actualArrival;
  final String? actualDeparture;
  final int? delayArrival;
  final int? delayDeparture;
  final String status;
  final int distance;
  final String? platform;

  bool get isCancelled => status == 'cancelled';

  RouteStation({
    required this.sequence,
    required this.stationCode,
    required this.stationName,
    required this.isHalt,
    this.scheduledArrival,
    this.scheduledDeparture,
    this.actualArrival,
    this.actualDeparture,
    this.delayArrival,
    this.delayDeparture,
    required this.status,
    required this.distance,
    this.platform,
  });

  factory RouteStation.fromJson(Map<String, dynamic> json) {
    return RouteStation(
      sequence: (json['sequence'] as num?)?.toInt() ?? 0,
      stationCode: json['stationCode']?.toString() ?? '',
      stationName: NameLocalizer.station(json['stationCode']?.toString() ?? '', json['stationName']?.toString() ?? ''),
      isHalt: json['isHalt'] == true,
      scheduledArrival: json['scheduledArrival']?.toString(),
      scheduledDeparture: json['scheduledDeparture']?.toString(),
      actualArrival: json['actualArrival']?.toString(),
      actualDeparture: json['actualDeparture']?.toString(),
      delayArrival: (json['delayArrival'] as num?)?.toInt(),
      delayDeparture: (json['delayDeparture'] as num?)?.toInt(),
      status: json['status']?.toString() ?? '',
      distance: (json['distance'] as num?)?.toInt() ?? 0,
      platform: json['platform']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'sequence': sequence,
        'stationCode': stationCode,
        'stationName': stationName,
        'isHalt': isHalt,
        'scheduledArrival': scheduledArrival,
        'scheduledDeparture': scheduledDeparture,
        'actualArrival': actualArrival,
        'actualDeparture': actualDeparture,
        'delayArrival': delayArrival,
        'delayDeparture': delayDeparture,
        'status': status,
        'distance': distance,
        'platform': platform,
      };
}

class LiveStatus {
  final String trainNumber;
  final String trainName;
  final String date;
  final String lastUpdate;
  final String statusNote;
  final CurrentLocation currentLocation;
  final List<RouteStation> route;
  final List<TrainNotice> notices;
  final Diversion? diversion;
  final PartialCancellation? partial;
  final Reschedule? reschedule;

  LiveStatus({
    required this.trainNumber,
    required this.trainName,
    required this.date,
    required this.lastUpdate,
    required this.statusNote,
    required this.currentLocation,
    required this.route,
    this.notices = const [],
    this.diversion,
    this.partial,
    this.reschedule,
  });

  /// Route index range actually operated (skips cancelled start/end parts).
  int get firstRunIndex {
    final i = route.indexWhere((s) => !s.isCancelled);
    return i == -1 ? 0 : i;
  }

  int get lastRunIndex {
    final i = route.lastIndexWhere((s) => !s.isCancelled);
    return i == -1 ? route.length - 1 : i;
  }

  factory LiveStatus.fromJson(Map<String, dynamic> json) {
    final exceptions = json['exceptions'] as List<dynamic>? ?? const [];
    Reschedule? reschedule;
    PartialCancellation? partial;
    for (final e in exceptions) {
      if (e is Map<String, dynamic> && e['type']?.toString().toUpperCase() == 'PARTIALLY_CANCELLED') {
        partial ??= PartialCancellation.tryParse(e);
      }
      if (e is Map<String, dynamic> && e['type']?.toString().toUpperCase() == 'RESCHEDULED') {
        reschedule ??= Reschedule.tryParse(e);
      }
    }
    Map<String, dynamic>? diverted;
    for (final e in exceptions) {
      if (e is Map<String, dynamic> &&
          e['type']?.toString().toUpperCase() == 'DIVERTED' &&
          e['diverted'] is Map<String, dynamic>) {
        diverted = e;
        break;
      }
    }
    return LiveStatus(
      trainNumber: json['trainNumber']?.toString() ?? '',
      trainName: NameLocalizer.train(json['trainNumber']?.toString() ?? '', json['trainName']?.toString() ?? ''),
      date: json['startDate']?.toString() ?? '',
      lastUpdate: json['lastUpdatedAt']?.toString() ?? '',
      statusNote: json['status']?.toString() ?? '',
      currentLocation: CurrentLocation.fromJson(json['currentLocation'] as Map<String, dynamic>?),
      route: (json['route'] as List<dynamic>? ?? [])
          .map((t) => RouteStation.fromJson(t as Map<String, dynamic>))
          .toList(),
      notices: exceptions
          .map((e) => TrainNotice.fromJson(e as Map<String, dynamic>))
          .where((n) => n.message.isNotEmpty)
          .toList(),
      diversion: diverted == null ? null : Diversion.fromJson(diverted),
      partial: partial,
      reschedule: reschedule,
    );
  }

  Map<String, dynamic> toJson() => {
        'trainNumber': trainNumber,
        'trainName': trainName,
        'startDate': date,
        'lastUpdatedAt': lastUpdate,
        'status': statusNote,
        'currentLocation': currentLocation.toJson(),
        'route': route.map((r) => r.toJson()).toList(),
      };

  LiveStatus copyWith({
    String? lastUpdate,
    String? statusNote,
    CurrentLocation? currentLocation,
    Diversion? diversion,
  }) {
    return LiveStatus(
      trainNumber: trainNumber,
      trainName: trainName,
      date: date,
      lastUpdate: lastUpdate ?? this.lastUpdate,
      statusNote: statusNote ?? this.statusNote,
      currentLocation: currentLocation ?? this.currentLocation,
      route: route,
      notices: notices,
      diversion: diversion ?? this.diversion,
      partial: partial,
      reschedule: reschedule,
    );
  }
}
