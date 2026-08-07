class AvailabilityTrain {
  final String trainName;
  final String trainNumber;
  final String fromStationName;
  final String toStationName;

  AvailabilityTrain({
    required this.trainName,
    required this.trainNumber,
    required this.fromStationName,
    required this.toStationName,
  });

  factory AvailabilityTrain.fromJson(Map<String, dynamic>? json) {
    return AvailabilityTrain(
      trainName: json?['trainName']?.toString() ?? '',
      trainNumber: json?['trainNo']?.toString() ?? '',
      fromStationName: json?['fromStationName']?.toString() ?? '',
      toStationName: json?['toStationName']?.toString() ?? '',
    );
  }
}

class AvailabilityFare {
  final num baseFare;
  final num reservationCharge;
  final num superfastCharge;
  final num totalFare;

  AvailabilityFare({
    required this.baseFare,
    required this.reservationCharge,
    required this.superfastCharge,
    required this.totalFare,
  });

  factory AvailabilityFare.fromJson(Map<String, dynamic>? json) {
    return AvailabilityFare(
      baseFare: (json?['baseFare'] as num?) ?? 0,
      reservationCharge: (json?['reservationCharge'] as num?) ?? 0,
      superfastCharge: (json?['superfastCharge'] as num?) ?? 0,
      totalFare: (json?['totalFare'] as num?) ?? 0,
    );
  }
}

class AvailabilityDay {
  final String date;
  final String availabilityText;
  final String prediction;
  final String status;
  final String rawStatus;
  final int predictionPercentage;
  final bool canBook;

  AvailabilityDay({
    required this.date,
    required this.availabilityText,
    required this.prediction,
    required this.status,
    required this.rawStatus,
    required this.predictionPercentage,
    required this.canBook,
  });

  factory AvailabilityDay.fromJson(Map<String, dynamic> json) {
    return AvailabilityDay(
      date: json['date']?.toString() ?? '',
      availabilityText: json['availabilityText']?.toString() ?? '',
      prediction: json['prediction']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      rawStatus: json['rawStatus']?.toString() ?? '',
      predictionPercentage: (json['predictionPercentage'] as num?)?.toInt() ?? 0,
      canBook: json['canBook'] as bool? ?? false,
    );
  }

  /// Rough classification of the availability text for coloring:
  /// "AVAILABLE"/"CNF" -> good, "RAC" -> mid, "WL"/"NOT AVAILABLE" -> bad.
  AvailabilityLevel get level {
    final s = status.toUpperCase();
    final t = availabilityText.toUpperCase();
    if (s.contains('AVAILABLE') || t.contains('AVAILABLE') || t.contains('CNF')) {
      return AvailabilityLevel.available;
    }
    if (s.contains('RAC') || t.contains('RAC')) return AvailabilityLevel.limited;
    if (s.contains('WAITLIST') || t.contains('WL') || t.contains('NOT AVAILABLE') || t.contains('NO ROOM')) {
      return AvailabilityLevel.unavailable;
    }
    return AvailabilityLevel.unknown;
  }
}

enum AvailabilityLevel { available, limited, unavailable, unknown }

class Availability {
  final AvailabilityTrain train;
  final AvailabilityFare fare;
  final List<AvailabilityDay> days;

  Availability({required this.train, required this.fare, required this.days});

  factory Availability.fromJson(Map<String, dynamic> json) {
    return Availability(
      train: AvailabilityTrain.fromJson(json['train']),
      fare: AvailabilityFare.fromJson(json['fare']),
      days: (json['availability'] as List<dynamic>? ?? [])
          .map((d) => AvailabilityDay.fromJson(d as Map<String, dynamic>))
          .toList(),
    );
  }
}
