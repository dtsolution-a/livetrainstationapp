// Smoke test: on first run (no saved profile) the app should present the
// onboarding flow without throwing. Full MainScreen isn't exercised here
// since it depends on Hive/dotenv initialization done in main().

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:raiilsaathi/screens/onboarding_screen.dart';

void main() {
  testWidgets('Onboarding screen renders and validates required fields', (WidgetTester tester) async {
    var done = false;

    await tester.pumpWidget(MaterialApp(
      home: OnboardingScreen(onDone: () => done = true),
    ));

    expect(find.text('Welcome to RaiilSaathi'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    // Submitting without filling required fields should not call onDone.
    await tester.ensureVisible(find.text('Get Started'));
    await tester.tap(find.text('Get Started'), warnIfMissed: false);
    await tester.pump();
    expect(done, isFalse);
    expect(find.text('Name is required'), findsOneWidget);
  });
}
