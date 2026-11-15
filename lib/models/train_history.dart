import '../utils/name_localizer.dart';
class HistoryTimeInfo {
  final String scheduled;
  final String actual;
  final int delay;

  HistoryTimeInfo({required this.scheduled, required this.actual, required this.delay});

  factory HistoryTimeInfo.fromJson(Map<String, dynamic>? json) {
    return HistoryTimeInfo(
      scheduled: json?['scheduled']?.toString() ?? '',
      actual: json?['actual']?.toString() ?? '',
      delay: (json?['delay'] as num?)?.toInt() ?? 0,
    );
  }
}

class HistoryStop {
  final String stationCode;
  final String stationName;
  final String? platform;
  final num distanceKm;
  final HistoryTimeInfo arrival;
  final HistoryTimeInfo departure;

  HistoryStop({
    required this.stationCode,
    required this.stationName,
    this.platform,
    required this.distanceKm,
    required this.arrival,
    required this.departure,
  });

  factory HistoryStop.fromJson(Map<String, dynamic> json) {
    return HistoryStop(
      stationCode: json['stationCode']?.toString() ?? '',
      stationName: NameLocalizer.station(json['stationCode']?.toString() ?? '', json['stationName']?.toString() ?? ''),
      platform: json['platform']?.toString(),
      distanceKm: (json['distanceKm'] as num?) ?? 0,
      arrival: HistoryTimeInfo.fromJson(json['arrival']),
      departure: HistoryTimeInfo.fromJson(json['departure']),
    );
  }
}

class TrainHistory {
  final String trainNumber;
  final String trainName;
  final String journeyDate;
  final String sourceStationCode;
  final String sourceStationName;
  final String destinationStationCode;
  final String destinationStationName;
  final List<HistoryStop> stations;
  final String lastUpdate;

  TrainHistory({
    required this.trainNumber,
    required this.trainName,
    required this.journeyDate,
    required this.sourceStationCode,
    required this.sourceStationName,
    required this.destinationStationCode,
    required this.destinationStationName,
    required this.stations,
    required this.lastUpdate,
  });

  factory TrainHistory.fromJson(Map<String, dynamic> json) {
    return TrainHistory(
      trainNumber: json['trainNo']?.toString() ?? '',
      trainName: NameLocalizer.train(json['trainNo']?.toString() ?? '', json['trainName']?.toString() ?? ''),
      journeyDate: json['journeyDate']?.toString() ?? '',
      sourceStationCode: json['sourceStationCode']?.toString() ?? '',
      sourceStationName: NameLocalizer.station(json['sourceStationCode']?.toString() ?? '', json['sourceStationName']?.toString() ?? ''),
      destinationStationCode: json['destinationStationCode']?.toString() ?? '',
      destinationStationName: NameLocalizer.station(json['destinationStationCode']?.toString() ?? '', json['destinationStationName']?.toString() ?? ''),
      stations: (json['stations'] as List<dynamic>? ?? [])
          .map((s) => HistoryStop.fromJson(s as Map<String, dynamic>))
          .toList(),
      lastUpdate: json['lastUpdate']?.toString() ?? '',
    );
  }
}
