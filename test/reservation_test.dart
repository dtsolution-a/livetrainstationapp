import 'package:flutter_test/flutter_test.dart';
import 'package:raiilsaathi/models/reservation.dart';

void main() {
  test('seat calendar parses available, RAC, waitlist and unknown statuses', () {
    final cal = SeatCalendar.fromJson({
      'trainNumber': '12951',
      'trainName': 'Mumbai Rajdhani',
      'quotaCode': 'GN',
      'calendar': [
        {'date': '2026-11-16', 'rawDate': '2026-11-16', 'status': 'AVAILABLE-0042', 'statusCode': 'AVAILABLE', 'isAvailable': true, 'availableSeats': 42},
        {'date': '2026-11-18', 'rawDate': '2026-11-18', 'status': 'RAC 24/RAC 12', 'statusCode': 'RAC', 'isAvailable': false, 'waitlistNumber': 12},
        {'date': '2026-11-19', 'rawDate': '2026-11-19', 'status': 'GNWL24/WL11', 'statusCode': 'WAITLIST', 'isAvailable': false, 'waitlistNumber': 11, 'waitlistType': 'GNWL'},
        {'date': '2026-11-20', 'rawDate': '2026-11-20', 'status': 'TRAIN DEPARTED', 'statusCode': 'SOMETHING_NEW'},
      ],
    });
    expect(cal.days.map((d) => d.kind), [SeatKind.available, SeatKind.rac, SeatKind.waitlist, SeatKind.other]);
    expect(cal.days.map((d) => d.count), [42, 12, 11, null]);
    expect(cal.days.first.date, DateTime(2026, 11, 16));
    expect(cal.days.last.rawStatus, 'TRAIN DEPARTED');
  });

  test('fare keeps only non-zero charges and totals GST', () {
    final fare = FareQuote.fromJson({
      'trainNumber': '12951',
      'trainName': 'Mumbai Rajdhani',
      'distance': 1384,
      'breakdown': {
        'baseFare': 1820, 'reservationCharge': 40, 'superfastCharge': 45, 'tatkalFare': 0,
        'goodsServiceTax': 132, 'cateringCharge': 400, 'dynamicFare': 728, 'otherCharge': 0,
        'totalFare': 3165, 'fuelAmount': 0, 'totalConcession': 0, 'wpServiceTax': 0,
      },
    });
    expect(fare.total, 3165);
    expect(fare.distanceKm, 1384);
    expect(fare.lines.map((l) => l.item), [
      FareItem.base, FareItem.reservation, FareItem.superfast, FareItem.dynamic, FareItem.catering, FareItem.gst,
    ]);
    expect(fare.lines.firstWhere((l) => l.item == FareItem.gst).amount, 132);
  });

  test('train basics reads classes and end stations', () {
    final t = TrainBasics.fromJson({
      'train': {
        'number': '12951',
        'name': 'Mumbai Central - New Delhi Tejas Rajdhani Express',
        'source': {'code': 'MMCT', 'name': 'Mumbai Central'},
        'destination': {'code': 'NDLS', 'name': 'New Delhi'},
        'classes': ['1A', '2A', '3A'],
        'availableClasses': ['1A', '2A', '3A'],
      },
      'route': <dynamic>[],
    });
    expect(t.sourceCode, 'MMCT');
    expect(t.destinationCode, 'NDLS');
    expect(t.classes, ['1A', '2A', '3A']);
  });

  test('Indian digit grouping', () {
    expect(formatInr(0), '0');
    expect(formatInr(999), '999');
    expect(formatInr(3165), '3,165');
    expect(formatInr(31650), '31,650');
    expect(formatInr(316500), '3,16,500');
    expect(formatInr(12345678), '1,23,45,678');
    expect(formatInr(3164.6), '3,165');
  });
}
