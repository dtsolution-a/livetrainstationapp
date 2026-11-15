import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Locale;

// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raiilsaathi/models/live_status.dart';
import 'package:raiilsaathi/utils/share_text.dart';

LiveStatus _sample({int segmentProgress = 0}) => LiveStatus.fromJson({
      'trainNumber': '12951',
      'trainName': 'Mumbai Rajdhani',
      'startDate': '2026-11-15',
      'lastUpdatedAt': '2026-11-15T23:38:00+05:30',
      'currentLocation': {
        'stationCode': 'BRC',
        'sequence': 2,
        'status': 'DEPARTED',
        'isHalt': false,
        'segmentProgress': 0.5,
      },
      'route': [
        {'sequence': 1, 'stationCode': 'MMCT', 'stationName': 'Mumbai Central', 'isHalt': true, 'distance': 0,
         'scheduledDeparture': '17:00', 'actualDeparture': '17:00'},
        {'sequence': 2, 'stationCode': 'BRC', 'stationName': 'Vadodara Jn', 'isHalt': true, 'distance': 400,
         'scheduledArrival': '21:00', 'actualArrival': '21:30', 'delayArrival': 30, 'delayDeparture': 30},
        {'sequence': 3, 'stationCode': 'RTM', 'stationName': 'Ratlam Jn', 'isHalt': true, 'distance': 600,
         'scheduledArrival': '23:00', 'actualArrival': '23:30', 'delayArrival': 30},
        {'sequence': 4, 'stationCode': 'NDLS', 'stationName': 'New Delhi', 'isHalt': true, 'distance': 1000,
         'scheduledArrival': '08:30', 'actualArrival': '09:00', 'delayArrival': 30},
      ],
    });

void main() {
  setUpAll(() {
    final en = json.decode(File('assets/translations/en.json').readAsStringSync()) as Map<String, dynamic>;
    Localization.load(const Locale('en'), translations: Translations(en));
  });

  test('link points to the website with train, date and source', () {
    expect(LiveShareText.link(_sample()),
        'https://livetrainstation.com/live?train=12951&date=2026-11-15&src=app');
  });

  test('link without a usable date still works', () {
    final d = LiveStatus.fromJson({
      'trainNumber': '12951', 'trainName': 'X', 'startDate': 'garbage',
      'currentLocation': <String, dynamic>{}, 'route': <dynamic>[],
    });
    expect(LiveShareText.link(d), 'https://livetrainstation.com/live?train=12951&src=app');
  });

  test('message has train, position, next stop, destination, progress and link', () {
    final text = LiveShareText.build(_sample(), statusText: 'Departed from Vadodara Jn');
    expect(text, contains('12951'));
    expect(text, contains('Mumbai Rajdhani'));
    expect(text, contains('Departed from Vadodara Jn'));
    expect(text, contains('Ratlam Jn'));
    expect(text, contains('New Delhi'));
    expect(text, contains('livetrainstation.com/live?train=12951'));
    // 400 km + half of the next 200 km leg = 500 km covered of 1000
    expect(text, contains('500 of 1000 km covered'));
    expect(text, contains('(50%)'));
    expect(text, contains('30 min late'));
    expect(text, contains('Next stop: Ratlam Jn at 11:30 pm'));
    expect(text, contains('Destination: New Delhi'));
  });

  test('empty route does not crash', () {
    final d = LiveStatus.fromJson({
      'trainNumber': '12951', 'trainName': 'X', 'startDate': '2026-11-15',
      'currentLocation': <String, dynamic>{}, 'route': <dynamic>[],
    });
    final text = LiveShareText.build(d, statusText: 'Not started');
    expect(text, contains('12951'));
    expect(text, contains('Not started'));
  });
}
