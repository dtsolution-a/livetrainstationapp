import 'dart:math';
import 'package:geolocator/geolocator.dart';

import '../models/live_status.dart';
import 'station_geo_service.dart';

/// Result of matching a raw GPS fix against a train's cached route.
class GpsEstimate {
  /// A [LiveStatus] built from the cached route with `currentLocation`
  /// replaced by the GPS-derived position, so existing UI (StatusTimeline,
  /// LiveTrainResultScreen) can render it exactly like a live API result.
  final LiveStatus liveStatus;
  final double? speedKmh;
  final double accuracyMeters;
  final DateTime timestamp;
  /// Straight-line km from the GPS fix to the matched point on the route.
  /// Large values mean the match is unreliable (e.g. route has poor geo
  /// coverage, or the phone genuinely isn't near the tracks).
  final double matchErrorKm;

  GpsEstimate({
    required this.liveStatus,
    required this.speedKmh,
    required this.accuracyMeters,
    required this.timestamp,
    required this.matchErrorKm,
  });
}

/// Determines a train's position from the phone's GPS instead of the live
/// API, by snapping the current fix onto the train's known route. This is
/// the same core idea apps like Where is my Train use for offline mode:
/// GPS fixes come from satellites and need no internet, so as long as we
/// already have the route (cached from the last successful online check),
/// we can keep estimating position with zero connectivity.
///
/// Trade-off vs. those apps: they snap onto actual OSM track polylines
/// built from years of crowdsourced pings; we interpolate along straight
/// lines between known station coordinates. Good enough for "X km to the
/// next stop", not pixel-accurate on a map.
class GpsTrackingService {
  static const _earthRadiusKm = 6371.0;

  Future<bool> hasLocationPermission() async {
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.always || permission == LocationPermission.whileInUse;
  }

  Future<bool> requestLocationPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always || permission == LocationPermission.whileInUse;
  }

  /// Resolves a position through progressively cheaper/faster tiers so a
  /// weak or slow GPS fix (common inside a moving train) doesn't mean "no
  /// location at all":
  ///  1. Last-known fix, if recent enough to still be useful for a moving
  ///     train — instant, and survives with zero live signal.
  ///  2. A fresh high-accuracy GPS fix.
  ///  3. A reduced-accuracy fix, which lets the OS fall back to network/
  ///     cell-assisted positioning when GPS itself can't lock — coarser,
  ///     but still better than nothing when GPS is struggling indoors or
  ///     between tall terrain.
  Future<Position?> getCurrentPosition() async {
    if (!await hasLocationPermission()) return null;

    final lastKnown = await _tryLastKnown();
    if (lastKnown != null) return lastKnown;

    final highAccuracy = await _tryFreshFix(LocationAccuracy.high, const Duration(seconds: 15));
    if (highAccuracy != null) return highAccuracy;

    return _tryFreshFix(LocationAccuracy.reduced, const Duration(seconds: 10));
  }

  Future<Position?> _tryLastKnown() async {
    try {
      final position = await Geolocator.getLastKnownPosition();
      if (position == null) return null;
      final age = DateTime.now().difference(position.timestamp);
      if (age > const Duration(minutes: 5)) return null; // too stale for a moving train
      return position;
    } catch (_) {
      return null;
    }
  }

  Future<Position?> _tryFreshFix(LocationAccuracy accuracy, Duration timeLimit) async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(accuracy: accuracy, timeLimit: timeLimit),
      );
    } catch (_) {
      return null;
    }
  }

  double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    final dLat = _deg2rad(lat2 - lat1);
    final dLon = _deg2rad(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_deg2rad(lat1)) * cos(_deg2rad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  double _deg2rad(double deg) => deg * pi / 180.0;

  /// Projects point P onto segment A-B using a flat-earth approximation
  /// (fine at railway-segment scale, a few tens of km). Returns the
  /// fraction t along A-B (clamped 0..1) and the perpendicular "miss"
  /// distance in km, used to judge how good the match is.
  ({double t, double crossTrackKm}) _projectOntoSegment(
    (double, double) a,
    (double, double) b,
    (double, double) p,
  ) {
    // Equirectangular projection centered at A, in km.
    final latRad = _deg2rad(a.$1);
    double x(double lat, double lon) => _deg2rad(lon - a.$2) * cos(latRad) * _earthRadiusKm;
    double y(double lat, double lon) => _deg2rad(lat - a.$1) * _earthRadiusKm;

    final ax = 0.0, ay = 0.0;
    final bx = x(b.$1, b.$2), by = y(b.$1, b.$2);
    final px = x(p.$1, p.$2), py = y(p.$1, p.$2);

    final abx = bx - ax, aby = by - ay;
    final apx = px - ax, apy = py - ay;
    final abLenSq = abx * abx + aby * aby;

    double t = abLenSq <= 1e-9 ? 0.0 : (apx * abx + apy * aby) / abLenSq;
    t = t.clamp(0.0, 1.0);

    final closestX = ax + t * abx;
    final closestY = ay + t * aby;
    final crossTrack = sqrt(pow(px - closestX, 2) + pow(py - closestY, 2));

    return (t: t, crossTrackKm: crossTrack);
  }

  /// Matches [position] against [cachedRoute] and returns a GPS-derived
  /// estimate, or null if we don't have enough geocoded stations on this
  /// route to make a reliable match.
  Future<GpsEstimate?> estimate(LiveStatus cachedRoute, Position position) async {
    final route = cachedRoute.route;
    if (route.length < 2) return null;

    final geo = await StationGeoService.instance.lookupAll(route.map((r) => r.stationCode));
    // Keep only route stations we have coordinates for, preserving order.
    final geocoded = route.where((r) => geo.containsKey(r.stationCode)).toList();
    if (geocoded.length < 2) return null;

    final p = (position.latitude, position.longitude);

    // Find the nearest geocoded station to the current fix.
    int nearestIdx = 0;
    double nearestDist = double.infinity;
    for (int i = 0; i < geocoded.length; i++) {
      final s = geo[geocoded[i].stationCode]!;
      final d = _haversineKm(p.$1, p.$2, s.$1, s.$2);
      if (d < nearestDist) {
        nearestDist = d;
        nearestIdx = i;
      }
    }

    // Compare the segment before and after the nearest station, pick the
    // one the fix actually projects closest to.
    RouteStation? bestA, bestB;
    double bestT = 0.0;
    double bestCrossTrack = double.infinity;

    void tryCandidate(int i, int j) {
      if (i < 0 || j >= geocoded.length) return;
      final a = geo[geocoded[i].stationCode]!;
      final b = geo[geocoded[j].stationCode]!;
      final proj = _projectOntoSegment(a, b, p);
      if (proj.crossTrackKm < bestCrossTrack) {
        bestCrossTrack = proj.crossTrackKm;
        bestT = proj.t;
        bestA = geocoded[i];
        bestB = geocoded[j];
      }
    }

    tryCandidate(nearestIdx - 1, nearestIdx);
    tryCandidate(nearestIdx, nearestIdx + 1);

    if (bestA == null || bestB == null) return null;
    final a = bestA!, b = bestB!;

    double? speedKmh;
    if (position.speed.isFinite && position.speed >= 0 && position.speedAccuracy < 10) {
      speedKmh = position.speed * 3.6;
    }

    final isAtStation = bestT <= 0.02 || bestT >= 0.98;
    final anchorStation = bestT >= 0.98 ? b : a;

    final gpsLocation = CurrentLocation(
      stationCode: anchorStation.stationCode,
      sequence: anchorStation.sequence,
      status: isAtStation ? 'arrived' : 'departed',
      isHalt: false,
      segmentProgress: bestT >= 0.98 ? 0.0 : bestT,
    );

    final estimatedStatus = cachedRoute.copyWith(
      lastUpdate: DateTime.now().toIso8601String(),
      statusNote: 'GPS estimate (offline)',
      currentLocation: gpsLocation,
    );

    return GpsEstimate(
      liveStatus: estimatedStatus,
      speedKmh: speedKmh,
      accuracyMeters: position.accuracy,
      timestamp: DateTime.now(),
      matchErrorKm: bestCrossTrack,
    );
  }

  double distanceRemainingKm(LiveStatus status, String destStationCode) {
    final route = status.route;
    final destIdx = route.indexWhere((s) => s.stationCode == destStationCode);
    final curIdx = route.indexWhere((s) => s.stationCode == status.currentLocation.stationCode);
    if (destIdx == -1 || curIdx == -1) return 0.0;

    double currentDistance = route[curIdx].distance.toDouble();
    if (curIdx < route.length - 1) {
      final next = route[curIdx + 1];
      currentDistance += (next.distance - route[curIdx].distance) * status.currentLocation.segmentProgress;
    }
    return (route[destIdx].distance - currentDistance).clamp(0.0, double.infinity);
  }
}
