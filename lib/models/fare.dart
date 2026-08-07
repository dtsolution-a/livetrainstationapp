class FareBreakdown {
  final String trainNumber;
  final String trainName;
  final String from;
  final String to;
  final String travelClass;
  final num distance;
  final num baseFare;
  final num reservation;
  final num superfast;
  final num catering;
  final num dynamicFare;
  final num gst;
  final num totalFare;
  final num tatkalFare;
  final num concession;

  FareBreakdown({
    required this.trainNumber,
    required this.trainName,
    required this.from,
    required this.to,
    required this.travelClass,
    required this.distance,
    required this.baseFare,
    required this.reservation,
    required this.superfast,
    required this.catering,
    required this.dynamicFare,
    required this.gst,
    required this.totalFare,
    required this.tatkalFare,
    required this.concession,
  });

  factory FareBreakdown.fromJson(Map<String, dynamic> json) {
    return FareBreakdown(
      trainNumber: json['trainNo']?.toString() ?? '',
      trainName: json['trainName']?.toString() ?? '',
      from: json['from']?.toString() ?? '',
      to: json['to']?.toString() ?? '',
      travelClass: json['class']?.toString() ?? '',
      distance: (json['distance'] as num?) ?? 0,
      baseFare: (json['baseFare'] as num?) ?? 0,
      reservation: (json['reservation'] as num?) ?? 0,
      superfast: (json['superfast'] as num?) ?? 0,
      catering: (json['catering'] as num?) ?? 0,
      dynamicFare: (json['dynamicFare'] as num?) ?? 0,
      gst: (json['gst'] as num?) ?? 0,
      totalFare: (json['totalFare'] as num?) ?? 0,
      tatkalFare: (json['tatkalFare'] as num?) ?? 0,
      concession: (json['concession'] as num?) ?? 0,
    );
  }
}
