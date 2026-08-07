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
    return RouteStop(
      stationCode: json['stnCode']?.toString() ?? '',
      stationName: json['stnName']?.toString() ?? '',
      arrival: json['arrival']?.toString() ?? '',
      departure: json['departure']?.toString() ?? '',
      halt: json['halt']?.toString() ?? '',
      distance: json['distance']?.toString() ?? '',
      day: json['day']?.toString() ?? '',
      platform: platformRaw is num ? platformRaw.toInt() : null,
      coordinates: TrainCoordinates.fromJson(json['coordinates']),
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
    final info = json['trainInfo'] as Map<String, dynamic>? ?? {};
    return TrainInfo(
      trainNumber: info['train_no']?.toString() ?? '',
      trainName: info['train_name']?.toString() ?? '',
      fromStationName: info['from_stn_name']?.toString() ?? '',
      fromStationCode: info['from_stn_code']?.toString() ?? '',
      toStationName: info['to_stn_name']?.toString() ?? '',
      toStationCode: info['to_stn_code']?.toString() ?? '',
      fromTime: info['from_time']?.toString() ?? '',
      toTime: info['to_time']?.toString() ?? '',
      travelTime: info['travel_time']?.toString() ?? '',
      runningDays: info['running_days']?.toString() ?? '',
      type: info['type']?.toString() ?? '',
      route: (json['route'] as List<dynamic>? ?? [])
          .map((s) => RouteStop.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }
}
