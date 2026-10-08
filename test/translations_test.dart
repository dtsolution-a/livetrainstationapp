import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _load(String lang) =>
    json.decode(File('assets/translations/$lang.json').readAsStringSync()) as Map<String, dynamic>;

final _placeholder = RegExp(r'\{[a-z]*\}');

void main() {
  final en = _load('en');
  final hi = _load('hi');

  test('English and Hindi define exactly the same keys', () {
    expect(hi.keys.toSet().difference(en.keys.toSet()), isEmpty, reason: 'only in hi.json');
    expect(en.keys.toSet().difference(hi.keys.toSet()), isEmpty, reason: 'only in en.json');
  });

  test('every key has the same placeholders in both languages', () {
    final mismatched = <String>[];
    for (final k in en.keys) {
      final a = _placeholder.allMatches(en[k] as String).map((m) => m[0]).toList()..sort();
      final b = _placeholder.allMatches(hi[k] as String).map((m) => m[0]).toList()..sort();
      if (a.join() != b.join()) mismatched.add(k);
    }
    expect(mismatched, isEmpty);
  });

  test('no Hindi value is empty or left as English-only text', () {
    final untranslated = <String>[];
    for (final k in hi.keys) {
      final v = hi[k] as String;
      final hasDevanagari = RegExp(r'[\u0900-\u097F]').hasMatch(v);
      // Values such as "PNR {}" or "km" legitimately contain no Devanagari.
      if (v.trim().isEmpty || (!hasDevanagari && v == en[k] && RegExp(r'[a-z]{4,}').hasMatch(v))) {
        untranslated.add(k);
      }
    }
    expect(untranslated, isEmpty);
  });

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
