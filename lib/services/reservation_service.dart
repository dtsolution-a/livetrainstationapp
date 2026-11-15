import 'dart:async';
import 'dart:collection';

import '../models/reservation.dart';
import 'api_service.dart';

/// Seats / fare / train details with two protections for the (rate-limited,
/// per-call) RailRadar API: answers are remembered for a few minutes, and no
/// more than [maxParallel] requests run at once, so a screen full of train
/// cards fills in gradually instead of firing dozens of calls together.
class ReservationService {
  ReservationService(this._api);

  final ApiService _api;

  static const maxParallel = 3;
  static const _ttl = Duration(minutes: 5);

  static final Map<String, _Entry> _cache = {};
  static final Queue<Completer<void>> _waiting = Queue();
  static int _running = 0;

  static void clearCache() => _cache.clear();

  Future<T> _cached<T>(String key, Future<T> Function() load) {
    final hit = _cache[key];
    if (hit != null && DateTime.now().difference(hit.at) < _ttl) return hit.value as Future<T>;
    final future = _pooled(load);
    _cache[key] = _Entry(future, DateTime.now());
    // Do not keep failures around: the next attempt should try again.
    future.then<void>((_) {}, onError: (Object _) {
      if (identical(_cache[key]?.value, future)) _cache.remove(key);
    });
    return future;
  }

  Future<T> _pooled<T>(Future<T> Function() task) async {
    if (_running >= maxParallel) {
      final c = Completer<void>();
      _waiting.add(c);
      await c.future;
    } else {
      _running++;
    }
    try {
      return await task();
    } finally {
      if (_waiting.isNotEmpty) {
        _waiting.removeFirst().complete(); // hand our slot to the next in line
      } else {
        _running--;
      }
    }
  }

  static String _day(DateTime d) => '${d.year}-${d.month}-${d.day}';

  Future<TrainBasics> basics(String trainNo) => _cached('basics/$trainNo', () => _api.getTrainBasics(trainNo));

  Future<List<TrainBetween>> between(String from, String to) =>
      _cached('between/$from/$to', () => _api.getTrainsBetween(from, to));

  Future<SeatCalendar> seats({
    required String trainNo,
    required String from,
    required String to,
    required DateTime date,
    required String classCode,
    String quota = 'GN',
  }) =>
      _cached(
        'seats/$trainNo/$from/$to/${_day(date)}/$classCode/$quota',
        () => _api.getSeatCalendar(trainNo: trainNo, from: from, to: to, date: date, classCode: classCode, quota: quota),
      );

  Future<FareQuote> fare({
    required String trainNo,
    required String from,
    required String to,
    required DateTime date,
    required String classCode,
    String quota = 'GN',
  }) =>
      _cached(
        'fare/$trainNo/$from/$to/${_day(date)}/$classCode/$quota',
        () => _api.getFareQuote(trainNo: trainNo, from: from, to: to, date: date, classCode: classCode, quota: quota),
      );
}

class _Entry {
  final Future<dynamic> value;
  final DateTime at;
  _Entry(this.value, this.at);
}
