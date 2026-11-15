import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:raiilsaathi/services/station_lookup_service.dart';
import 'package:raiilsaathi/utils/name_localizer.dart';

/// Unicode block of each language's script (same as translations_test.dart).
const _scripts = <String, String>{
  'mr': r'[ऀ-ॿ]',
  'gu': r'[઀-૿]',
  'bn': r'[ঀ-৿]',
  'te': r'[ఀ-౿]',
  'pa': r'[਀-੿]',
  'or': r'[଀-୿]',
};

Map<String, dynamic> _map(String f) =>
    json.decode(File('assets/data/$f').readAsStringSync()) as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final stationsHi = _map('stations_hi.json');
  final trainsHi = _map('trains_hi.json');

  for (final lang in _scripts.keys) {
    final script = RegExp(_scripts[lang]!);

    test('$lang: station and train tables cover every Hindi entry', () {
      final st = _map('stations_$lang.json');
      final tr = _map('trains_$lang.json');
      expect(stationsHi.keys.toSet().difference(st.keys.toSet()), isEmpty);
      expect(trainsHi.keys.toSet().difference(tr.keys.toSet()), isEmpty);
    });

    test('$lang: names are non-empty and written in the right script', () {
      final bad = <String>[];
      for (final f in ['stations_$lang.json', 'trains_$lang.json']) {
        _map(f).forEach((k, v) {
          final name = v as String;
          // Names such as "YY-BPLC" style codes may legitimately have no letters of the script.
          if (name.trim().isEmpty || (!script.hasMatch(name) && RegExp(r'[A-Za-z]{3,}').hasMatch(name))) {
            bad.add('$f:$k=$name');
          }
        });
      }
      expect(bad, isEmpty);
    });

    test('$lang: no stray control or Hindi-only characters', () {
      final bad = <String>[];
      for (final f in ['stations_$lang.json', 'trains_$lang.json']) {
        _map(f).forEach((k, v) {
          final name = v as String;
          if (RegExp(r'[\u0000-\u0008\u000B-\u001F]').hasMatch(name)) bad.add('$f:$k');
          // Devanagari must not leak into the other scripts (Marathi is Devanagari).
          if (lang != 'mr' && RegExp(r'[ऀ-ॿ]').hasMatch(name)) bad.add('$f:$k=$name');
        });
      }
      expect(bad, isEmpty);
    });
  }

  group('StationLookupService in other languages', () {
    test('search returns native names for a Gujarati UI', () async {
      final res = await StationLookupService.instance.searchStations('AHMEDABAD', lang: 'gu');
      expect(res, isNotEmpty);
      expect(RegExp(_scripts['gu']!).hasMatch(res.first.name), isTrue, reason: res.first.name);
    });

    test('train search returns native names for a Bengali UI', () async {
      final res = await StationLookupService.instance.searchTrains('12951', lang: 'bn');
      expect(res, isNotEmpty);
      expect(RegExp(_scripts['bn']!).hasMatch(res.first.name), isTrue, reason: res.first.name);
    });

    test('English UI is unchanged', () async {
      final res = await StationLookupService.instance.searchStations('NDLS', lang: 'en');
      expect(res.first.code, 'NDLS');
      expect(RegExp(r'[^\x00-\x7F]').hasMatch(res.first.name), isFalse);
    });

    test('NameLocalizer leaves English and Hindi untouched, translates others', () async {
      await StationLookupService.instance.preload('te');
      NameLocalizer.lang = 'en';
      expect(NameLocalizer.station('NDLS', 'New Delhi'), 'New Delhi');
      NameLocalizer.lang = 'hi';
      expect(NameLocalizer.station('NDLS', 'नई दिल्ली'), 'नई दिल्ली');
      NameLocalizer.lang = 'te';
      expect(NameLocalizer.station('NDLS', 'New Delhi'), isNot('New Delhi'));
      expect(NameLocalizer.station('NOPE-CODE', 'Unknown'), 'Unknown');
      NameLocalizer.lang = 'en';
    });
  });
}
