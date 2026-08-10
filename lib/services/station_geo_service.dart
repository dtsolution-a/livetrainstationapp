import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

/// Bundled offline station coordinates (`assets/data/stations_geo.json`),
/// derived from the same CC0 datameet/railways dataset already used for
/// [StationLookupService] (its name/code file strips geometry, this one
/// restores it). Powers GPS-based offline tracking: matching a live GPS fix
/// to a position along a train's route only works if we know where each
/// station actually is.
class StationGeoService {
  StationGeoService._();
  static final StationGeoService instance = StationGeoService._();

  Map<String, List<double>>? _coords;

  Future<Map<String, List<double>>> _load() async {
    if (_coords != null) return _coords!;
    final raw = await rootBundle.loadString('assets/data/stations_geo.json');
    final map = json.decode(raw) as Map<String, dynamic>;
    _coords = map.map((code, value) {
      final list = (value as List<dynamic>).map((e) => (e as num).toDouble()).toList();
      return MapEntry(code, list);
    });
    return _coords!;
  }

  /// Returns (lat, lon) for a station code, or null if we don't have it.
  Future<(double, double)?> lookup(String stationCode) async {
    final all = await _load();
    final entry = all[stationCode];
    if (entry == null || entry.length < 2) return null;
    return (entry[0], entry[1]);
  }

  /// Batch lookup, skipping codes we have no coordinates for.
  Future<Map<String, (double, double)>> lookupAll(Iterable<String> codes) async {
    final all = await _load();
    final result = <String, (double, double)>{};
    for (final code in codes) {
      final entry = all[code];
      if (entry != null && entry.length >= 2) {
        result[code] = (entry[0], entry[1]);
      }
    }
    return result;
  }
}
