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

  Future<List<StationEntry>> searchStations(String query, {int limit = 15}) async {
    final q = query.trim().toUpperCase();
    if (q.isEmpty) return [];
    final all = await _loadStations();

    final startsWithCode = <StationEntry>[];
    final startsWithName = <StationEntry>[];
    final contains = <StationEntry>[];

    for (final s in all) {
      if (s.code.startsWith(q)) {
        startsWithCode.add(s);
      } else if (s.name.toUpperCase().startsWith(q)) {
        startsWithName.add(s);
      } else if (s.name.toUpperCase().contains(q)) {
        contains.add(s);
      }
      if (startsWithCode.length + startsWithName.length + contains.length >= limit * 4) break;
    }

    return [...startsWithCode, ...startsWithName, ...contains].take(limit).toList();
  }

  Future<List<TrainEntry>> searchTrains(String query, {int limit = 15}) async {
    final q = query.trim().toUpperCase();
    if (q.isEmpty) return [];
    final all = await _loadTrains();

    final startsWithNumber = <TrainEntry>[];
    final startsWithName = <TrainEntry>[];
    final contains = <TrainEntry>[];

    for (final t in all) {
      if (t.number.startsWith(q)) {
        startsWithNumber.add(t);
      } else if (t.name.toUpperCase().startsWith(q)) {
        startsWithName.add(t);
      } else if (t.name.toUpperCase().contains(q)) {
        contains.add(t);
      }
      if (startsWithNumber.length + startsWithName.length + contains.length >= limit * 4) break;
    }

    return [...startsWithNumber, ...startsWithName, ...contains].take(limit).toList();
  }
}
