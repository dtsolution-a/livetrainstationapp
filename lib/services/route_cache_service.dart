import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/live_status.dart';
import '../models/train_info.dart';

/// Caches the last-known full route (station list, distances, schedule) for
/// a train whenever we successfully fetch it online — from a live tracking
/// call, or from a plain schedule lookup (`getTrainInfo`, which the app
/// already calls as a fallback when live tracking fails, and from the
/// train-info screen). This is what makes offline GPS tracking possible
/// later: GPS gives a raw lat/lon, but turning that into "12 km to Kanpur"
/// requires a route we already downloaded earlier in the trip.
///
/// Deliberately NOT bundling a pre-packaged offline timetable: the one
/// open dataset available for this (datameet/railways `schedules.json`)
/// turned out to have real data-quality problems on spot-check (e.g. 200+
/// bogus "halts" listed for a train that only stops ~6 times) and would
/// make the alarm confidently wrong rather than just unavailable. Caching
/// from our own backend as trains are actually looked up is slower to
/// build coverage but never lies.
class RouteCacheService {
  static const _maxCachedRoutes = 20;
  static const _orderKey = '_order';

  final Box _box = Hive.box('route_cache');

  /// Entries are stored per language because the cached route carries
  /// localized station names; Hindi names must not come back in English mode
  /// (or vice versa) when the GPS fallback rebuilds a status from the cache.
  String _key(String trainNo, String date, String lang) =>
      '$trainNo|${date.isEmpty ? 'NA' : date}|$lang';

  Future<void> save(LiveStatus status, String date, {String lang = 'en'}) async {
    if (status.route.isEmpty) return;
    await _put(_key(status.trainNumber, date, lang), json.encode(status.toJson()));
  }

  /// Caches a schedule-only route from a plain train-info lookup (no live
  /// position yet). `currentLocation` is left empty; callers only rely on
  /// `route` for GPS matching.
  Future<void> saveFromTrainInfo(TrainInfo info, String date, {String lang = 'en'}) async {
    if (info.route.isEmpty) return;

    final routeStations = <RouteStation>[];
    for (int i = 0; i < info.route.length; i++) {
      final stop = info.route[i];
      routeStations.add(RouteStation(
        sequence: i + 1,
        stationCode: stop.stationCode,
        stationName: stop.stationName,
        isHalt: true,
        scheduledArrival: stop.arrival,
        scheduledDeparture: stop.departure,
        status: 'scheduled',
        distance: int.tryParse(stop.distance.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
      ));
    }

    final status = LiveStatus(
      trainNumber: info.trainNumber,
      trainName: info.trainName,
      date: date,
      lastUpdate: '',
      statusNote: 'schedule_only',
      currentLocation: CurrentLocation(stationCode: '', sequence: 0, status: '', isHalt: false, segmentProgress: 0),
      route: routeStations,
    );
    await _put(_key(info.trainNumber, date, lang), json.encode(status.toJson()));
  }

  /// Returns the last cached route for this train/date in [lang], falling
  /// back to the same train in the other language (schedules rarely change
  /// day-to-day, and a stale or differently-localized route is still far
  /// better than no route at all when offline).
  LiveStatus? get(String trainNo, String date, {String lang = 'en'}) {
    final exact = _box.get(_key(trainNo, date, lang)) as String?;
    if (exact != null) return _decode(exact);

    String? sameLang;
    String? anyLang;
    for (final k in _box.keys) {
      if (k is! String || k == _orderKey || !k.startsWith('$trainNo|')) continue;
      anyLang ??= k;
      if (k.endsWith('|$lang')) sameLang ??= k;
    }
    final raw = _box.get(sameLang ?? anyLang) as String?;
    return raw == null ? null : _decode(raw);
  }

  LiveStatus? _decode(String raw) {
    try {
      return LiveStatus.fromJson(json.decode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Writes an entry and keeps the box bounded to [_maxCachedRoutes],
  /// evicting the least-recently-written route first. Order is tracked
  /// explicitly (rather than relying on Hive's key iteration order, which
  /// isn't a documented recency guarantee) under a reserved [_orderKey].
  Future<void> _put(String key, String value) async {
    await _box.put(key, value);

    final order = (_box.get(_orderKey) as List?)?.cast<String>().toList() ?? <String>[];
    order.remove(key);
    order.add(key);
    while (order.length > _maxCachedRoutes) {
      final evicted = order.removeAt(0);
      await _box.delete(evicted);
    }
    await _box.put(_orderKey, order);
  }
}
