import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class StationEntry {
  final String code;
  final String name;

  const StationEntry({required this.code, required this.name});

  String get display => '$code — $name';
}

class TrainEntry {
  final String number;
  final String name;
  final String from;
  final String to;

  const TrainEntry({required this.number, required this.name, required this.from, required this.to});

  String get display => '$number — $name';
}

/// Loads the bundled offline station/train datasets (`assets/data/*.json`,
/// trimmed from the CC0 datameet/railways dataset) once and serves ranked
/// autocomplete matches so users can search by name instead of memorizing
/// station/train codes.
class StationLookupService {
  StationLookupService._();
  static final StationLookupService instance = StationLookupService._();

  List<StationEntry>? _stations;
  List<TrainEntry>? _trains;

  // Hindi names, generated from the proxy's dictionary
  // (railway-proxy/scripts/export_app_assets.js). Loaded only when needed.
  Map<String, String>? _stationsHi;
  Map<String, String>? _trainsHi;

  static final _devanagari = RegExp(r'[ऀ-ॿ]');

  /// Warm the Hindi name tables so [trainName] can answer synchronously
  /// (history lists build their rows without awaiting anything).
  Future<void> preload(String lang) async {
    if (lang != 'hi') return;
    await _loadHi();
  }

  Future<void> _loadHi() async {
    _stationsHi ??= await _loadMap('assets/data/stations_hi.json');
    _trainsHi ??= await _loadMap('assets/data/trains_hi.json');
  }

  Future<Map<String, String>> _loadMap(String asset) async {
    final raw = await rootBundle.loadString(asset);
    return (json.decode(raw) as Map<String, dynamic>).map((k, v) => MapEntry(k, v as String));
  }

  /// Display names for station [codes] in [lang] (codes with no entry are
  /// omitted). Used where the API only returns a bare code.
  Future<Map<String, String>> stationNames(Iterable<String> codes, String lang) async {
    final all = await _loadStations();
    if (lang == 'hi') await _loadHi();
    final wanted = codes.toSet();
    final out = <String, String>{};
    for (final s in all) {
      if (!wanted.contains(s.code)) continue;
      final hiMap = _stationsHi;
      final hiName = (lang == 'hi' && hiMap != null) ? hiMap[s.code] : null;
      out[s.code] = hiName ?? s.name;
    }
    return out;
  }

  /// Name to show for a train in the given language. Synchronous: returns
  /// [fallback] until [preload] has finished for Hindi.
  String trainName(String number, String fallback, String lang) {
    if (lang != 'hi') return fallback;
    return _trainsHi?[number] ?? fallback;
  }

  Future<List<StationEntry>> _loadStations() async {
    if (_stations != null) return _stations!;
    final raw = await rootBundle.loadString('assets/data/stations.json');
    final list = json.decode(raw) as List<dynamic>;
    _stations = list
        .map((e) => StationEntry(code: e['code'] as String, name: e['name'] as String))
        .toList();
    return _stations!;
  }

  Future<List<TrainEntry>> _loadTrains() async {
    if (_trains != null) return _trains!;
    final raw = await rootBundle.loadString('assets/data/trains.json');
    final list = json.decode(raw) as List<dynamic>;
    _trains = list
        .map((e) => TrainEntry(
              number: e['number'] as String,
              name: e['name'] as String,
              from: e['from'] as String? ?? '',
              to: e['to'] as String? ?? '',
            ))
        .toList();
    return _trains!;
  }

  /// Ranked matches by code or name. In Hindi (or when the query is typed in
  /// Devanagari) the Hindi name is searched too and shown as the title.
  int _levenshtein(String a, String b) {
    if (a.length > b.length) {
      final tmp = a; a = b; b = tmp;
    }
    if (a.isEmpty) return b.length;
    var v0 = List<int>.generate(b.length + 1, (i) => i);
    var v1 = List<int>.filled(b.length + 1, 0);
    for (var i = 0; i < a.length; i++) {
      v1[0] = i + 1;
      for (var j = 0; j < b.length; j++) {
        final cost = (a[i] == b[j]) ? 0 : 1;
        final m1 = v1[j] + 1;
        final m2 = v0[j + 1] + 1;
        final m3 = v0[j] + cost;
        v1[j + 1] = m1 < m2 ? (m1 < m3 ? m1 : m3) : (m2 < m3 ? m2 : m3);
      }
      for (var j = 0; j <= b.length; j++) {
        v0[j] = v1[j];
      }
    }
    return v1[b.length];
  }

  Future<List<StationEntry>> searchStations(String query, {int limit = 15, String lang = 'en'}) async {
    final raw = query.trim();
    if (raw.isEmpty) return [];
    final q = raw.toUpperCase();
    final all = await _loadStations();
    final useHi = lang == 'hi' || _devanagari.hasMatch(raw);
    if (useHi) await _loadHi();
    final hi = useHi ? _stationsHi : null;

    final startsWithCode = <StationEntry>[];
    final startsWithName = <StationEntry>[];
    final contains = <StationEntry>[];

    for (final s in all) {
      final nameHi = hi?[s.code];
      final upper = s.name.toUpperCase();
      if (s.code.startsWith(q)) {
        startsWithCode.add(s);
      } else if (upper.startsWith(q) || (nameHi != null && nameHi.startsWith(raw))) {
        startsWithName.add(s);
      } else if (upper.contains(q) || (nameHi != null && nameHi.contains(raw))) {
        contains.add(s);
      }
      if (startsWithCode.length + startsWithName.length + contains.length >= limit * 4) break;
    }

    var results = [...startsWithCode, ...startsWithName, ...contains];

    // Fuzzy fallback if no exact matches found and query is long enough
    if (results.isEmpty && q.length >= 4 && !useHi) {
      final fuzzy = <StationEntry>[];
      for (final s in all) {
        final upper = s.name.toUpperCase();
        // Compare with prefix of the same length
        final target = upper.length >= q.length ? upper.substring(0, q.length) : upper;
        final dist = _levenshtein(q, target);
        // Allow 1 typo for 4-5 chars, 2 typos for >= 6 chars
        final maxTypos = q.length >= 6 ? 2 : 1;
        if (dist <= maxTypos) {
          fuzzy.add(s);
        }
      }
      fuzzy.sort((a, b) => _levenshtein(q, a.name.toUpperCase()).compareTo(_levenshtein(q, b.name.toUpperCase())));
      results = fuzzy;
    }

    return results
        .take(limit)
        .map((s) => lang == 'hi' && hi?[s.code] != null ? StationEntry(code: s.code, name: hi![s.code]!) : s)
        .toList();
  }

  Future<List<TrainEntry>> searchTrains(String query, {int limit = 15, String lang = 'en'}) async {
    final raw = query.trim();
    if (raw.isEmpty) return [];
    final q = raw.toUpperCase();
    final all = await _loadTrains();
    final useHi = lang == 'hi' || _devanagari.hasMatch(raw);
    if (useHi) await _loadHi();
    final hi = useHi ? _trainsHi : null;

    final startsWithNumber = <TrainEntry>[];
    final startsWithName = <TrainEntry>[];
    final contains = <TrainEntry>[];

    for (final t in all) {
      final nameHi = hi?[t.number];
      final upper = t.name.toUpperCase();
      if (t.number.startsWith(q)) {
        startsWithNumber.add(t);
      } else if (upper.startsWith(q) || (nameHi != null && nameHi.startsWith(raw))) {
        startsWithName.add(t);
      } else if (upper.contains(q) || (nameHi != null && nameHi.contains(raw))) {
        contains.add(t);
      }
      if (startsWithNumber.length + startsWithName.length + contains.length >= limit * 4) break;
    }

    return [...startsWithNumber, ...startsWithName, ...contains]
        .take(limit)
        .map((t) => lang == 'hi' && hi?[t.number] != null
            ? TrainEntry(number: t.number, name: hi![t.number]!, from: t.from, to: t.to)
            : t)
        .toList();
  }
}
