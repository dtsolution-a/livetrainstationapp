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

  group('running days', () {
    // Thu 19 Nov 2026
    final thu = DateTime(2026, 11, 19);

    test('runDays parse to DateTime weekdays', () {
      expect(parseRunDays(['mon', 'THU', 'sun', 'xyz']), {DateTime.monday, DateTime.thursday, DateTime.sunday});
      expect(parseRunDays(null), isEmpty);
    });

    test('a daily or unknown schedule always runs', () {
      expect(trainRunsOn({}, thu), isTrue);
      expect(trainRunsOn({1, 2, 3, 4, 5, 6, 7}, thu), isTrue);
    });

    test('train that starts Thursday runs on Thursday only (boarding on day 1)', () {
      expect(trainRunsOn({DateTime.thursday}, thu), isTrue);
      expect(trainRunsOn({DateTime.thursday}, thu.add(const Duration(days: 1))), isFalse);
    });

    test('boarding on day 2 shifts the weekday back to the origin', () {
      // Starts Wednesday; at the stop on day 2 it is Thursday.
      expect(trainRunsOn({DateTime.wednesday}, thu, boardingDay: 2), isTrue);
      expect(trainRunsOn({DateTime.wednesday}, thu, boardingDay: 1), isFalse);
    });
  });

  group('trains between', () {
    final raw = {
      'train': {'number': '12951', 'name': 'Mumbai Rajdhani', 'type': 'Rajdhani Express', 'runDays': ['mon', 'wed']},
      'from': {'code': 'BRC', 'name': 'Vadodara', 'departure': '21:00', 'day': 1, 'sequence': 2},
      'to': {'code': 'NDLS', 'name': 'New Delhi', 'arrival': '08:32', 'day': 2, 'sequence': 22},
      'distance': 1000.4,
      'duration': 692,
      'totalHaltsBetween': 4,
    };

    test('parses fields', () {
      final t = TrainBetween.fromJson(raw);
      expect(t.number, '12951');
      expect(t.fromCode, 'BRC');
      expect(t.departure, '21:00');
      expect(t.toDay, 2);
      expect(t.extraDays, 1);
      expect(t.durationMin, 692);
      expect(t.halts, 4);
    });

    test('runsOn uses the boarding stop day', () {
      final t = TrainBetween.fromJson(raw);
      expect(t.runsOn(DateTime(2026, 11, 16)), isTrue); // Monday
      expect(t.runsOn(DateTime(2026, 11, 17)), isFalse); // Tuesday
    });

    test('boardingRunDays shifts when boarding after midnight', () {
      final next = Map<String, dynamic>.from(raw)..['from'] = {'code': 'RTM', 'name': 'Ratlam', 'departure': '01:00', 'day': 2};
      final t = TrainBetween.fromJson(next);
      expect(t.boardingRunDays, {DateTime.tuesday, DateTime.thursday});
    });
  });

  test('passenger stops are halts plus the two ends', () {
    final b = TrainBasics.fromJson({
      'train': {
        'number': '1', 'name': 'T', 'source': {'code': 'A', 'name': 'A'}, 'destination': {'code': 'D', 'name': 'D'},
        'classes': ['SL'], 'runDays': ['mon'],
      },
      'route': [
        {'station': {'code': 'A', 'name': 'A'}, 'isHalt': true, 'departure': '10:00', 'departureDay': 1},
        {'station': {'code': 'B', 'name': 'B'}, 'isHalt': false, 'departureDay': 1},
        {'station': {'code': 'C', 'name': 'C'}, 'isHalt': true, 'departure': '23:50', 'departureDay': 1},
        {'station': {'code': 'D', 'name': 'D'}, 'isHalt': true, 'arrival': '02:00', 'arrivalDay': 2},
      ],
    });
    expect(b.stops.length, 4);
    expect(b.passengerStops.map((s) => s.code), ['A', 'C', 'D']);
    expect(b.stops.last.day, 2);
    expect(b.runDays, {DateTime.monday});
  });

  test('journey between two stops: times, days, distance and halts', () {
    final b = TrainBasics.fromJson({
      'train': {
        'number': '12951', 'name': 'Rajdhani', 'type': 'Rajdhani Express',
        'source': {'code': 'A', 'name': 'A'}, 'destination': {'code': 'D', 'name': 'D'},
        'classes': ['3A'], 'runDays': ['mon'],
      },
      'route': [
        {'station': {'code': 'A', 'name': 'A'}, 'isHalt': true, 'departure': '17:00', 'departureDay': 1, 'distance': 0},
        {'station': {'code': 'B', 'name': 'B'}, 'isHalt': true, 'arrival': '21:00', 'departure': '21:10', 'arrivalDay': 1, 'departureDay': 1, 'distance': 400},
        {'station': {'code': 'C', 'name': 'C'}, 'isHalt': true, 'arrival': '23:50', 'departure': '00:05', 'arrivalDay': 1, 'departureDay': 2, 'distance': 700},
        {'station': {'code': 'D', 'name': 'D'}, 'isHalt': true, 'arrival': '08:30', 'arrivalDay': 2, 'distance': 1380},
      ],
    });
    final stops = b.passengerStops;
    final all = b.journey(stops.first, stops.last);
    expect(all.type, 'Rajdhani Express');
    expect(all.departure, '17:00');
    expect(all.arrival, '08:30');
    expect(all.durationMin, 15 * 60 + 30);
    expect(all.distanceKm, 1380);
    expect(all.halts, 2);
    expect(all.extraDays, 1);

    final partial = b.journey(stops[1], stops[3]); // B -> D
    expect(partial.distanceKm, 980);
    expect(partial.durationMin, (24 * 60 + 8 * 60 + 30) - (21 * 60 + 10));
    expect(partial.halts, 1);

    // Boarding C after midnight (day 2): a train that starts on Monday runs on Tuesday from there.
    final fromC = b.journey(stops[2], stops[3]);
    expect(fromC.runsOn(DateTime(2026, 11, 17)), isTrue); // Tuesday
    expect(fromC.runsOn(DateTime(2026, 11, 16)), isFalse); // Monday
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
