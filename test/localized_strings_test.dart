import 'package:flutter_test/flutter_test.dart';
import 'package:raiilsaathi/services/alarm_service.dart';
import 'package:raiilsaathi/utils/api_messages.dart';
import 'package:raiilsaathi/utils/app_languages.dart';

void main() {
  for (final lang in AppLanguages.all) {
    final code = lang.code;

    test('$code: alarm notification text is fully filled in', () {
      final s = BgStrings(code);
      for (final text in [s.title, s.titleGps, s.noData, s.error, s.gpsTag, s.stopAction, s.fireTitle]) {
        expect(text.trim(), isNotEmpty);
      }
      final progress = s.progress('12345', 'MUMBAI', 12.34, true);
      expect(progress, contains('12345'));
      expect(progress, contains('MUMBAI'));
      expect(progress, contains('12.3'));
      expect(progress, contains(s.gpsTag));
      expect(progress, isNot(contains('{')));
      final fire = s.fireBody('MUMBAI', 1.5, false);
      expect(fire, contains('MUMBAI'));
      expect(fire, contains('1.5'));
      expect(fire, isNot(contains('{')));
    });

    test('$code: API error messages are present', () {
      final m = ApiMessages.of(code);
      for (final text in [m.noInternet, m.timeout, m.unavailable, m.trainNotFound, m.liveUnavailable]) {
        expect(text.trim(), isNotEmpty);
      }
    });
  }

  test('unknown language falls back to English', () {
    expect(BgStrings('xx').title, BgStrings('en').title);
    expect(ApiMessages.of('xx').noInternet, ApiMessages.of('en').noInternet);
  });
}
