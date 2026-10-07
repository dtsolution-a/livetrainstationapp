import '../utils/l10n.dart';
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
    if (json['train'] is Map<String, dynamic>) return TrainSearchResult._fromNested(json);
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

  /// Current `/search` shape: `{train:{number,name,runDays[]}, from:{code,name,
  /// departure}, to:{code,name,arrival}, distance, duration (min),
  /// totalHaltsBetween}`.
  factory TrainSearchResult._fromNested(Map<String, dynamic> json) {
    final train = json['train'] as Map<String, dynamic>;
    final from = json['from'] as Map<String, dynamic>? ?? const {};
    final to = json['to'] as Map<String, dynamic>? ?? const {};

    const order = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    final runDays = (train['runDays'] as List<dynamic>? ?? const []).map((d) => d.toString().toLowerCase()).toSet();
    final minutes = (json['duration'] as num?)?.toInt();

    return TrainSearchResult(
      trainNumber: train['number']?.toString() ?? '',
      trainName: train['name']?.toString() ?? '',
      fromStationName: from['name']?.toString() ?? '',
      fromStationCode: from['code']?.toString() ?? '',
      toStationName: to['name']?.toString() ?? '',
      toStationCode: to['code']?.toString() ?? '',
      fromTime: from['departure']?.toString() ?? from['arrival']?.toString() ?? '',
      toTime: to['arrival']?.toString() ?? to['departure']?.toString() ?? '',
      travelTime: minutes == null ? '' : L10n.duration(minutes),
      runningDays: order.map((d) => runDays.contains(d) ? '1' : '0').join(),
      distance: json['distance']?.toString() ?? '',
      halts: (json['totalHaltsBetween'] as num?)?.toInt() ?? 0,
    );
  }
}
