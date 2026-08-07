class StationRef {
  final String code;
  final String name;

  StationRef({required this.code, required this.name});

  factory StationRef.fromJson(Map<String, dynamic>? json) {
    return StationRef(
      code: json?['code']?.toString() ?? '',
      name: json?['name']?.toString() ?? '',
    );
  }
}

class PnrJourney {
  final String dateOfJourney;
  final String travelClass;
  final String quota;
  final StationRef source;
  final StationRef destination;
  final StationRef boardingPoint;
  final int distance;
  final String arrivalDate;

  PnrJourney({
    required this.dateOfJourney,
    required this.travelClass,
    required this.quota,
    required this.source,
    required this.destination,
    required this.boardingPoint,
    required this.distance,
    required this.arrivalDate,
  });

  factory PnrJourney.fromJson(Map<String, dynamic>? json) {
    return PnrJourney(
      dateOfJourney: json?['dateOfJourney']?.toString() ?? '',
      travelClass: json?['class']?.toString() ?? '',
      quota: json?['quota']?.toString() ?? '',
      source: StationRef.fromJson(json?['source']),
      destination: StationRef.fromJson(json?['destination']),
      boardingPoint: StationRef.fromJson(json?['boardingPoint']),
      distance: (json?['distance'] as num?)?.toInt() ?? 0,
      arrivalDate: json?['arrivalDate']?.toString() ?? '',
    );
  }
}

class PnrBooking {
  final num fare;
  final num ticketFare;
  final String bookingDate;

  PnrBooking({required this.fare, required this.ticketFare, required this.bookingDate});

  factory PnrBooking.fromJson(Map<String, dynamic>? json) {
    return PnrBooking(
      fare: (json?['fare'] as num?) ?? 0,
      ticketFare: (json?['ticketFare'] as num?) ?? 0,
      bookingDate: json?['bookingDate']?.toString() ?? '',
    );
  }
}

class PnrPassengerLeg {
  final String status;
  final String? coach;
  final int? berthNo;
  final String? berthCode;
  final String details;

  PnrPassengerLeg({
    required this.status,
    this.coach,
    this.berthNo,
    this.berthCode,
    required this.details,
  });

  factory PnrPassengerLeg.fromJson(Map<String, dynamic>? json) {
    return PnrPassengerLeg(
      status: json?['status']?.toString() ?? '',
      coach: json?['coach']?.toString(),
      berthNo: (json?['berthNo'] as num?)?.toInt(),
      berthCode: json?['berthCode']?.toString(),
      details: json?['details']?.toString() ?? '',
    );
  }
}

enum PassengerStatusGroup { confirmed, waitlistOrRac, cancelled, other }

class PnrPassenger {
  final String serialNumber;
  final PnrPassengerLeg booking;
  final PnrPassengerLeg current;

  PnrPassenger({required this.serialNumber, required this.booking, required this.current});

  factory PnrPassenger.fromJson(Map<String, dynamic> json) {
    return PnrPassenger(
      serialNumber: json['serialNumber']?.toString() ?? '',
      booking: PnrPassengerLeg.fromJson(json['booking']),
      current: PnrPassengerLeg.fromJson(json['current']),
    );
  }

  PassengerStatusGroup get statusGroup {
    final s = current.status.toUpperCase();
    if (s.contains('CNF')) return PassengerStatusGroup.confirmed;
    if (s.contains('CAN')) return PassengerStatusGroup.cancelled;
    if (s.contains('WL') || s.contains('RAC')) return PassengerStatusGroup.waitlistOrRac;
    return PassengerStatusGroup.other;
  }
}

class PnrStatus {
  final String pnr;
  final String trainNumber;
  final String trainName;
  final PnrJourney journey;
  final String chartStatus;
  final PnrBooking booking;
  final List<PnrPassenger> passengers;

  PnrStatus({
    required this.pnr,
    required this.trainNumber,
    required this.trainName,
    required this.journey,
    required this.chartStatus,
    required this.booking,
    required this.passengers,
  });

  factory PnrStatus.fromJson(Map<String, dynamic> json) {
    final train = json['train'] as Map<String, dynamic>?;
    return PnrStatus(
      pnr: json['pnr']?.toString() ?? '',
      trainNumber: train?['number']?.toString() ?? '',
      trainName: train?['name']?.toString() ?? '',
      journey: PnrJourney.fromJson(json['journey']),
      chartStatus: (json['chart'] as Map<String, dynamic>?)?['status']?.toString() ?? '',
      booking: PnrBooking.fromJson(json['booking']),
      passengers: (json['passengers'] as List<dynamic>? ?? [])
          .map((p) => PnrPassenger.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }
}
