import '../utils/name_localizer.dart';
class StationRef {
  final String code;
  final String name;

  StationRef({required this.code, required this.name});

  factory StationRef.fromJson(Map<String, dynamic>? json) {
    return StationRef(
      code: json?['code']?.toString() ?? '',
      name: NameLocalizer.station(json?['code']?.toString() ?? '', json?['name']?.toString() ?? ''),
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

  factory PnrJourney.fromJson(Map<String, dynamic>? json, Map<String, dynamic>? rootJson) {
    final data = json ?? rootJson ?? {};
    final train = rootJson?['train'] as Map<String, dynamic>? ?? {};
    
    final sourceObj = data['source'] ?? rootJson?['sourceStation'] ?? train['source'];
    final destObj = data['destination'] ?? rootJson?['destinationStation'] ?? train['destination'];
    final boardingObj = data['boardingPoint'] ?? data['boardingStation'] ?? rootJson?['boardingPoint'] ?? train['boardingPoint'] ?? sourceObj;
    
    return PnrJourney(
      dateOfJourney: data['dateOfJourney']?.toString() ?? rootJson?['dateOfJourney']?.toString() ?? train['journeyDate']?.toString() ?? '',
      travelClass: data['class']?.toString() ?? rootJson?['journeyClass']?.toString() ?? train['journeyClass']?.toString() ?? '',
      quota: data['quota']?.toString() ?? rootJson?['quota']?.toString() ?? train['quota']?.toString() ?? '',
      source: StationRef.fromJson(sourceObj as Map<String, dynamic>?),
      destination: StationRef.fromJson(destObj as Map<String, dynamic>?),
      boardingPoint: StationRef.fromJson(boardingObj as Map<String, dynamic>?),
      distance: (data['distance'] as num?)?.toInt() ?? (rootJson?['distance'] as num?)?.toInt() ?? (train['distance'] as num?)?.toInt() ?? 0,
      arrivalDate: data['arrivalDate']?.toString() ?? rootJson?['arrivalDate']?.toString() ?? train['arrivalDate']?.toString() ?? '',
    );
  }
}

class PnrBooking {
  final num fare;
  final num ticketFare;
  final String bookingDate;

  PnrBooking({required this.fare, required this.ticketFare, required this.bookingDate});

  factory PnrBooking.fromJson(Map<String, dynamic>? json, Map<String, dynamic>? rootJson) {
    final data = json ?? rootJson ?? {};
    final train = rootJson?['train'] as Map<String, dynamic>? ?? {};
    return PnrBooking(
      fare: (data['fare'] as num?) ?? (data['bookingFare'] as num?) ?? (rootJson?['bookingFare'] as num?) ?? (train['bookingFare'] as num?) ?? 0,
      ticketFare: (data['ticketFare'] as num?) ?? (data['ticketAmount'] as num?) ?? (rootJson?['ticketFare'] as num?) ?? (train['ticketAmount'] as num?) ?? 0,
      bookingDate: data['bookingDate']?.toString() ?? rootJson?['bookingDate']?.toString() ?? train['bookingDate']?.toString() ?? '',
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
      coach: json?['coachId']?.toString() ?? json?['coach']?.toString(),
      berthNo: (json?['berthNo'] as num?)?.toInt(),
      berthCode: json?['berthCode']?.toString(),
      details: json?['formatted']?.toString() ?? json?['details']?.toString() ?? '',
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
    // If it's nested (RailKit)
    if (json['booking'] != null || json['current'] != null) {
      return PnrPassenger(
        serialNumber: json['serialNumber']?.toString() ?? json['passengerSerialNumber']?.toString() ?? '',
        booking: PnrPassengerLeg.fromJson(json['booking'] as Map<String, dynamic>?),
        current: PnrPassengerLeg.fromJson(json['current'] as Map<String, dynamic>?),
      );
    }
    
    // If it's flat (RailRadar)
    return PnrPassenger(
      serialNumber: json['passengerSerialNumber']?.toString() ?? json['serialNumber']?.toString() ?? '',
      booking: PnrPassengerLeg(
        status: json['bookingStatus']?.toString() ?? '',
        coach: json['bookingCoach']?.toString(),
        berthNo: (json['bookingBerthNo'] as num?)?.toInt(),
        berthCode: json['bookingBerthCode']?.toString(),
        details: json['bookingStatusDetails']?.toString() ?? '',
      ),
      current: PnrPassengerLeg(
        status: json['currentStatus']?.toString() ?? '',
        coach: json['currentCoach']?.toString(),
        berthNo: (json['currentBerthNo'] as num?)?.toInt(),
        berthCode: json['currentBerthCode']?.toString(),
        details: json['currentStatusDetails']?.toString() ?? '',
      ),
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
    final train = json['train'] as Map<String, dynamic>? ?? json['trainInfo'] as Map<String, dynamic>?;
    return PnrStatus(
      pnr: json['pnrNumber']?.toString() ?? json['pnr']?.toString() ?? '',
      trainNumber: train?['number']?.toString() ?? train?['train_no']?.toString() ?? json['trainNo']?.toString() ?? '',
      trainName: NameLocalizer.train(train?['number']?.toString() ?? train?['train_no']?.toString() ?? json['trainNo']?.toString() ?? '', train?['name']?.toString() ?? train?['train_name']?.toString() ?? json['trainName']?.toString() ?? ''),
      journey: PnrJourney.fromJson(json['journey'] as Map<String, dynamic>?, json),
      chartStatus: (json['charting'] as Map<String, dynamic>?)?['status']?.toString() ?? (json['chart'] as Map<String, dynamic>?)?['status']?.toString() ?? json['chartStatus']?.toString() ?? '',
      booking: PnrBooking.fromJson(json['booking'] as Map<String, dynamic>?, json),
      passengers: (json['passengers'] as List<dynamic>? ?? json['passengerList'] as List<dynamic>? ?? [])
          .map((p) => PnrPassenger.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }
}
