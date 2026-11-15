import '../utils/l10n.dart';
import '../utils/name_localizer.dart';
class TrainCoordinates {
  final double latitude;
  final double longitude;

  TrainCoordinates({required this.latitude, required this.longitude});

  factory TrainCoordinates.fromJson(Map<String, dynamic>? json) {
    return TrainCoordinates(
      latitude: (json?['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json?['longitude'] as num?)?.toDouble() ?? 0,
    );
  }
}

class RouteStop {
  final String stationCode;
  final String stationName;
  final String arrival;
  final String departure;
  final String halt;
  final String distance;
  final String day;
  final int? platform;
  final TrainCoordinates coordinates;

  RouteStop({
    required this.stationCode,
    required this.stationName,
    required this.arrival,
    required this.departure,
    required this.halt,
    required this.distance,
    required this.day,
    this.platform,
    required this.coordinates,
  });

  factory RouteStop.fromJson(Map<String, dynamic> json) {
    final platformRaw = json['platform'];
    final stationObj = json['station'] as Map<String, dynamic>?;
    
    return RouteStop(
      stationCode: stationObj?['code']?.toString() ?? json['stnCode']?.toString() ?? '',
      stationName: NameLocalizer.station(stationObj?['code']?.toString() ?? json['stnCode']?.toString() ?? '', stationObj?['name']?.toString() ?? json['stnName']?.toString() ?? ''),
      arrival: json['arrival']?.toString() ?? '',
      departure: json['departure']?.toString() ?? '',
      halt: (json['isHalt'] == true ? 'Yes' : json['isHalt'] == false ? 'No' : json['halt']?.toString()) ?? '',
      distance: json['distance']?.toString() ?? '',
      day: json['day']?.toString() ?? json['departureDay']?.toString() ?? '',
      platform: platformRaw is num ? platformRaw.toInt() : null,
      coordinates: TrainCoordinates(
        latitude: (stationObj?['lat'] as num?)?.toDouble() ?? 0,
        longitude: (stationObj?['lng'] as num?)?.toDouble() ?? 0,
      ),
    );
  }
}

class TrainInfo {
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
  final String type;
  final List<RouteStop> route;

  TrainInfo({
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
    required this.type,
    required this.route,
  });

  factory TrainInfo.fromJson(Map<String, dynamic> json) {
    final info = json['trainInfo'] as Map<String, dynamic>? ?? json['train'] as Map<String, dynamic>? ?? {};
    final sourceObj = info['source'] as Map<String, dynamic>?;
    final destObj = info['destination'] as Map<String, dynamic>?;

    final travelMinutes = (info['duration'] as num?)?.toInt() ?? 0;
    final travelTimeStr = travelMinutes > 0 
        ? L10n.duration(travelMinutes)
        : info['travel_time']?.toString() ?? '';

    return TrainInfo(
      trainNumber: info['number']?.toString() ?? info['train_no']?.toString() ?? '',
      trainName: NameLocalizer.train(info['number']?.toString() ?? info['train_no']?.toString() ?? '', info['name']?.toString() ?? info['train_name']?.toString() ?? ''),
      fromStationName: NameLocalizer.station(sourceObj?['code']?.toString() ?? info['from_stn_code']?.toString() ?? '', sourceObj?['name']?.toString() ?? info['from_stn_name']?.toString() ?? ''),
      fromStationCode: sourceObj?['code']?.toString() ?? info['from_stn_code']?.toString() ?? '',
      toStationName: NameLocalizer.station(destObj?['code']?.toString() ?? info['to_stn_code']?.toString() ?? '', destObj?['name']?.toString() ?? info['to_stn_name']?.toString() ?? ''),
      toStationCode: destObj?['code']?.toString() ?? info['to_stn_code']?.toString() ?? '',
      fromTime: info['from_time']?.toString() ?? '', // RailRadar doesn't provide this directly in train object
      toTime: info['to_time']?.toString() ?? '',     // RailRadar doesn't provide this directly in train object
      travelTime: travelTimeStr,
      runningDays: _parseRunningDays(info),
      type: info['type']?.toString() ?? '',
      route: (json['route'] as List<dynamic>? ?? [])
          .map((s) => RouteStop.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }

  static String _parseRunningDays(Map<String, dynamic> info) {
    if (info['runDays'] != null) {
      final days = (info['runDays'] as List).cast<String>();
      return days.map((e) => e.length > 3 ? e.substring(0, 3).toUpperCase() : e.toUpperCase()).join(', ');
    }
    return info['running_days']?.toString() ?? '';
  }
}
