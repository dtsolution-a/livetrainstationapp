import '../utils/l10n.dart';
import 'train_exception.dart';
import '../utils/name_localizer.dart';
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

  /// Journey day (1-based, counted from the train's origin departure) on which
  /// it leaves [fromStationCode] / reaches [toStationCode].
  final int fromDay;
  final int toDay;

  /// Days after the origin departure that the train reaches the boarding
  /// station. [runningDays] is already shifted by this, so it reflects the
  /// day the passenger boards, not the day the train starts.
  int get originDayShift => fromDay > 1 ? fromDay - 1 : 0;

  /// Days after boarding that the train arrives at the destination.
  int get arrivalDayOffset => toDay > fromDay ? toDay - fromDay : 0;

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
    this.fromDay = 1,
    this.toDay = 1,
  });

  /// Rotates a Mon..Sun '1'/'0' mask forward by [shift] days.
  static String shiftDays(String mask, int shift) {
    if (shift <= 0 || mask.length != 7) return mask;
    final out = List.filled(7, '0');
    for (var i = 0; i < 7; i++) {
      out[(i + shift) % 7] = mask[i];
    }
    return out.join();
  }

  factory TrainSearchResult.fromJson(Map<String, dynamic> json) {
    if (json['train'] is Map<String, dynamic>) return TrainSearchResult._fromNested(json);
    return TrainSearchResult(
      trainNumber: json['train_no']?.toString() ?? '',
      trainName: NameLocalizer.train(json['train_no']?.toString() ?? '', json['train_name']?.toString() ?? ''),
      fromStationName: NameLocalizer.station(json['from_stn_code']?.toString() ?? '', json['from_stn_name']?.toString() ?? ''),
      fromStationCode: json['from_stn_code']?.toString() ?? '',
      toStationName: NameLocalizer.station(json['to_stn_code']?.toString() ?? '', json['to_stn_name']?.toString() ?? ''),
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
    final segment = json['journeySegment'] as Map<String, dynamic>?;
    final from = (json['from'] ?? segment?['from']) as Map<String, dynamic>? ?? const {};
    final to = (json['to'] ?? segment?['to']) as Map<String, dynamic>? ?? const {};
    final fromDay = (from['day'] as num?)?.toInt() ?? 1;
    final toDay = (to['day'] as num?)?.toInt() ?? fromDay;

    const order = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    final runDays = (train['runDays'] as List<dynamic>? ?? const []).map((d) => d.toString().toLowerCase()).toSet();
    final minutes = (json['duration'] as num?)?.toInt();

    return TrainSearchResult(
      trainNumber: train['number']?.toString() ?? '',
      trainName: NameLocalizer.train(train['number']?.toString() ?? '', train['name']?.toString() ?? ''),
      fromStationName: NameLocalizer.station(from['code']?.toString() ?? '', from['name']?.toString() ?? ''),
      fromStationCode: from['code']?.toString() ?? '',
      toStationName: NameLocalizer.station(to['code']?.toString() ?? '', to['name']?.toString() ?? ''),
      toStationCode: to['code']?.toString() ?? '',
      fromTime: from['departure']?.toString() ?? from['arrival']?.toString() ?? '',
      toTime: to['arrival']?.toString() ?? to['departure']?.toString() ?? '',
      travelTime: minutes == null ? '' : L10n.duration(minutes),
      runningDays: shiftDays(order.map((d) => runDays.contains(d) ? '1' : '0').join(), fromDay > 1 ? fromDay - 1 : 0),
      distance: json['distance']?.toString() ?? '',
      halts: (json['totalHaltsBetween'] as num?)?.toInt() ?? 0,
      fromDay: fromDay,
      toDay: toDay,
    );
  }
}
