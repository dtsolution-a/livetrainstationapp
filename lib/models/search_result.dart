import 'train_exception.dart';
class TrainSearchResult {
  final String trainNumber;
  final String trainName;
  final String fromStationName;
  final String fromStationCode;
  final String toStationName;
  final String toStationCode;
  final String fromTime;
  final String toTime;
  final String travelTime;
  final String runningDays;
  final String distance;
  final int halts;
  final int liveDelayMinutes;
  final TrainException? exception;

  TrainSearchResult({
    required this.trainNumber,
    required this.trainName,
    required this.fromStationName,
    required this.fromStationCode,
    required this.toStationName,
    required this.toStationCode,
    required this.fromTime,
    required this.toTime,
    required this.travelTime,
    required this.runningDays,
    required this.distance,
    required this.halts,
    this.liveDelayMinutes = 0,
    this.exception,
  });

  factory TrainSearchResult.fromJson(Map<String, dynamic> json) {
    return TrainSearchResult(
      trainNumber: json['train_no']?.toString() ?? '',
      trainName: json['train_name']?.toString() ?? '',
      fromStationName: json['from_stn_name']?.toString() ?? '',
      fromStationCode: json['from_stn_code']?.toString() ?? '',
      toStationName: json['to_stn_name']?.toString() ?? '',
      toStationCode: json['to_stn_code']?.toString() ?? '',
      fromTime: json['from_time']?.toString() ?? '',
      toTime: json['to_time']?.toString() ?? '',
      travelTime: json['travel_time']?.toString() ?? '',
      runningDays: json['running_days']?.toString() ?? '',
      distance: json['distance']?.toString() ?? '',
      halts: (json['halts'] as num?)?.toInt() ?? 0,
    );
  }
}

