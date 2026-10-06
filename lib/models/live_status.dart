import 'train_exception.dart';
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
      stationName: json['stationName']?.toString() ?? '',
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
      stationName: json['stationName']?.toString() ?? '',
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
  final TrainException? exception;

  LiveStatus({
    required this.trainNumber,
    required this.trainName,
    required this.date,
    required this.lastUpdate,
    required this.statusNote,
    required this.currentLocation,
    required this.route,
  this.exception,
  });

  factory LiveStatus.fromJson(Map<String, dynamic> json) {
    return LiveStatus(
      trainNumber: json['trainNumber']?.toString() ?? '',
      trainName: json['trainName']?.toString() ?? '',
      date: json['startDate']?.toString() ?? '',
      lastUpdate: json['lastUpdatedAt']?.toString() ?? '',
      statusNote: json['status']?.toString() ?? '',
      currentLocation: CurrentLocation.fromJson(json['currentLocation'] as Map<String, dynamic>?),
      route: (json['route'] as List<dynamic>? ?? [])
          .map((t) => RouteStation.fromJson(t as Map<String, dynamic>))
          .toList(),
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
  }) {
    return LiveStatus(
      trainNumber: trainNumber,
      trainName: trainName,
      date: date,
      lastUpdate: lastUpdate ?? this.lastUpdate,
      statusNote: statusNote ?? this.statusNote,
      currentLocation: currentLocation ?? this.currentLocation,
      route: route,
    );
  }
}
