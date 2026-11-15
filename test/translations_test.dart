import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _load(String lang) =>
    json.decode(File('assets/translations/$lang.json').readAsStringSync()) as Map<String, dynamic>;

final _placeholder = RegExp(r'\{[a-z]*\}');

/// Unicode block of each non-English language's script.
const _scripts = <String, String>{
  'hi': r'[ऀ-ॿ]',
  'mr': r'[ऀ-ॿ]',
  'gu': r'[઀-૿]',
  'bn': r'[ঀ-৿]',
  'te': r'[ఀ-౿]',
  'pa': r'[਀-੿]',
  'or': r'[଀-୿]',
};

void main() {
  final en = _load('en');
  final others = Directory('assets/translations')
      .listSync()
      .whereType<File>()
      .map((f) => f.uri.pathSegments.last)
      .where((n) => n.endsWith('.json') && n != 'en.json')
      .map((n) => n.substring(0, n.length - 5))
      .toList()
    ..sort();

  test('every translation file has a known script', () {
    expect(others.where((l) => !_scripts.containsKey(l)), isEmpty);
  });

  for (final lang in others) {
    final tr = _load(lang);

    test('$lang defines exactly the same keys as English', () {
      expect(tr.keys.toSet().difference(en.keys.toSet()), isEmpty, reason: 'only in $lang.json');
      expect(en.keys.toSet().difference(tr.keys.toSet()), isEmpty, reason: 'only in en.json');
    });

    test('$lang: every key has the same placeholders as English', () {
      final mismatched = <String>[];
      for (final k in en.keys) {
        final a = _placeholder.allMatches(en[k] as String).map((m) => m[0]).toList()..sort();
        final b = _placeholder.allMatches(tr[k] as String).map((m) => m[0]).toList()..sort();
        if (a.join() != b.join()) mismatched.add(k);
      }
      expect(mismatched, isEmpty);
    });

    test('$lang: no value is empty or left as English-only text', () {
      final script = RegExp(_scripts[lang]!);
      final untranslated = <String>[];
      for (final k in tr.keys) {
        final v = tr[k] as String;
        // Values such as "PNR {}" or "km" legitimately contain no native script.
        if (v.trim().isEmpty || (!script.hasMatch(v) && v == en[k] && RegExp(r'[a-z]{4,}').hasMatch(v))) {
          untranslated.add(k);
        }
      }
      expect(untranslated, isEmpty);
    });

    test('$lang: line breaks match English (e.g. two-line titles)', () {
      final bad = en.keys.where((k) => (en[k] as String).contains('\n') != (tr[k] as String).contains('\n'));
      expect(bad, isEmpty);
    });
  }

  test("every 'key'.tr() used in lib/ exists in the translation files", () {
    final used = <String, String>{};
    final call = RegExp(r"'([a-z][a-z0-9_]*)'\s*\.tr\(");
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      for (final m in call.allMatches(f.readAsStringSync())) {
        used.putIfAbsent(m[1]!, () => f.path);
      }
    }
    final missing = used.entries.where((e) => !en.containsKey(e.key)).map((e) => '${e.key} (${e.value})');
    expect(missing, isEmpty);
  });

  test('bundled Hindi name tables cover every bundled station and train', () {
    List<dynamic> list(String f) => json.decode(File('assets/data/$f').readAsStringSync()) as List<dynamic>;
    Map<String, dynamic> map(String f) => json.decode(File('assets/data/$f').readAsStringSync()) as Map<String, dynamic>;
    final stationsHi = map('stations_hi.json');
    final trainsHi = map('trains_hi.json');
    expect(list('stations.json').where((s) => !stationsHi.containsKey(s['code'])), isEmpty);
    expect(list('trains.json').where((t) => !trainsHi.containsKey(t['number'])), isEmpty);
  });
}
