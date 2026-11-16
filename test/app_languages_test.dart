import 'package:flutter_test/flutter_test.dart';
import 'package:raiilsaathi/utils/app_languages.dart';

void main() {
  test('all eight languages are offered, in the requested order', () {
    expect(AppLanguages.all.map((l) => l.code), ['hi', 'en', 'gu', 'mr', 'bn', 'te', 'pa', 'or']);
  });

  test('every language is loadable and enabled in release builds', () {
    for (final l in AppLanguages.all) {
      expect(l.available, isTrue, reason: l.code);
      expect(l.reviewed, isTrue, reason: l.code);
    }
    expect(AppLanguages.supportedLocales.length, 8);
  });
}
