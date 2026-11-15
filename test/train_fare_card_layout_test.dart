import 'dart:io';
import 'dart:ui' show Locale;

import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:raiilsaathi/models/reservation.dart';
import 'package:raiilsaathi/services/api_service.dart';
import 'package:raiilsaathi/services/reservation_service.dart';
import 'package:raiilsaathi/widgets/train_fare_card.dart';

class _Api extends ApiService {
  @override
  Future<TrainBasics> getTrainBasics(String trainNo) async => TrainBasics(
        number: trainNo,
        name: 'Mumbai Central - New Delhi Tejas Rajdhani Express',
        sourceCode: 'MMCT',
        sourceName: 'Mumbai Central',
        destinationCode: 'NDLS',
        destinationName: 'New Delhi',
        classes: const ['1A', '2A', '3A'],
      );

  @override
  Future<SeatCalendar> getSeatCalendar({
    required String trainNo,
    required String from,
    required String to,
    required DateTime date,
    required String classCode,
    String quota = 'GN',
  }) async =>
      SeatCalendar.fromJson({
        'trainNumber': trainNo,
        'trainName': 'x',
        'quotaCode': quota,
        'calendar': [
          {
            'date': '2026-11-19',
            'rawDate': '2026-11-19',
            'status': 'GNWL240/WL149',
            'statusCode': 'WAITLIST',
            'isAvailable': false,
            'waitlistNumber': 149,
            'waitlistType': 'GNWL'
          }
        ],
      });

  @override
  Future<FareQuote> getFareQuote({
    required String trainNo,
    required String from,
    required String to,
    required DateTime date,
    required String classCode,
    String quota = 'GN',
  }) async =>
      FareQuote(trainNumber: trainNo, trainName: 'x', distanceKm: 1389, total: 3165, lines: const []);
}

Future<void> _loadRoboto() async {
  final dir = Directory('${Platform.environment['FLUTTER_ROOT'] ?? 'E:/flutter/flutter'}/bin/cache/artifacts/material_fonts');
  final loader = FontLoader('Roboto');
  for (final f in ['roboto-regular.ttf', 'roboto-bold.ttf']) {
    final file = File('${dir.path}/$f');
    if (file.existsSync()) loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    await _loadRoboto();
  });

  testWidgets('train card fits a narrow phone and shows fare + seats', (tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const train = TrainBetween(
      number: '12951',
      name: 'Mumbai Central - New Delhi Tejas Rajdhani Express',
      type: 'Rajdhani Express',
      runDays: {1, 2, 3, 4, 5, 6, 7},
      fromCode: 'MMCT',
      fromName: 'Mumbai Central',
      departure: '17:00',
      fromDay: 1,
      toCode: 'NDLS',
      toName: 'New Delhi',
      arrival: '08:32',
      toDay: 2,
      distanceKm: 1388.9,
      durationMin: 932,
      halts: 6,
    );

    await tester.runAsync(() async {
      await tester.pumpWidget(
        EasyLocalization(
          supportedLocales: const [Locale('en')],
          path: 'assets/translations',
          fallbackLocale: const Locale('en'),
          child: Provider<ApiService>.value(
            value: _Api(),
            child: Builder(
              builder: (context) => MaterialApp(
                locale: context.locale,
                localizationsDelegates: context.localizationDelegates,
                supportedLocales: context.supportedLocales,
                theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto', colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF34908B))),
                home: Scaffold(
                  body: RepaintBoundary(
                    key: const ValueKey('shot'),
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        TrainFareCard(train: train, date: DateTime(2026, 11, 19), onOpenDetails: (_, _) {}),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    await tester.pumpAndSettle();
    ReservationService.clearCache();

    expect(tester.takeException(), isNull); // no RenderFlex overflow
    expect(find.text('12951'), findsOneWidget);
    expect(find.text('17:00'), findsOneWidget);
    expect(find.text('08:32'), findsOneWidget);
    expect(find.text('\u20B93,165'), findsWidgets);
    expect(find.textContaining('Waiting list 149'), findsWidgets);
    expect(find.text('3A'), findsWidgets);
  });
}
