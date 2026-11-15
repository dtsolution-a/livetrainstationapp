import 'package:flutter_test/flutter_test.dart';
import 'package:raiilsaathi/models/reservation.dart';
import 'package:raiilsaathi/services/api_service.dart';
import 'package:raiilsaathi/services/reservation_service.dart';

class _FakeApi extends ApiService {
  int running = 0;
  int maxRunning = 0;
  int calls = 0;
  bool failNext = false;

  Future<T> _work<T>(T value) async {
    calls++;
    if (failNext) {
      failNext = false;
      throw ApiException('boom');
    }
    running++;
    if (running > maxRunning) maxRunning = running;
    await Future<void>.delayed(const Duration(milliseconds: 20));
    running--;
    return value;
  }

  @override
  Future<FareQuote> getFareQuote({
    required String trainNo,
    required String from,
    required String to,
    required DateTime date,
    required String classCode,
    String quota = 'GN',
  }) =>
      _work(FareQuote(trainNumber: trainNo, trainName: 'T', distanceKm: 1, total: 100, lines: const []));
}

Future<FareQuote> _fare(ReservationService s, String train) =>
    s.fare(trainNo: train, from: 'A', to: 'B', date: DateTime(2026, 11, 19), classCode: '3A');

void main() {
  setUp(ReservationService.clearCache);

  test('never runs more than maxParallel requests at once', () async {
    final api = _FakeApi();
    final svc = ReservationService(api);
    final results = await Future.wait([for (var i = 0; i < 12; i++) _fare(svc, '1000$i')]);
    expect(results.length, 12);
    expect(api.calls, 12);
    expect(api.maxRunning, lessThanOrEqualTo(ReservationService.maxParallel));
    expect(api.maxRunning, greaterThan(1)); // and it does use the parallelism
  });

  test('repeat requests are answered from the cache', () async {
    final api = _FakeApi();
    final svc = ReservationService(api);
    await _fare(svc, '12951');
    await _fare(svc, '12951');
    await Future.wait([_fare(svc, '12951'), _fare(svc, '12951')]);
    expect(api.calls, 1);
    await _fare(svc, '12952');
    expect(api.calls, 2);
  });

  test('a failed request is not cached', () async {
    final api = _FakeApi()..failNext = true;
    final svc = ReservationService(api);
    await expectLater(_fare(svc, '12951'), throwsA(isA<ApiException>()));
    final ok = await _fare(svc, '12951');
    expect(ok.total, 100);
    expect(api.calls, 2);
  });
}
