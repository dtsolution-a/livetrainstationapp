import 'package:flutter_test/flutter_test.dart';
import 'package:raiilsaathi/services/deep_link_service.dart';

void main() {
  test('parses a shared tracking link', () {
    final l = DeepLinkService.parse(Uri.parse('https://livetrainstation.com/live?train=12951&date=2026-11-15&src=app'))!;
    expect(l.train, '12951');
    expect(l.date, DateTime(2026, 11, 15));
  });

  test('date is optional and bad dates are ignored', () {
    expect(DeepLinkService.parse(Uri.parse('https://livetrainstation.com/live?train=12951'))!.date, isNull);
    expect(DeepLinkService.parse(Uri.parse('https://livetrainstation.com/live?train=12951&date=tomorrow'))!.date, isNull);
  });

  test('www host works', () {
    expect(DeepLinkService.parse(Uri.parse('https://www.livetrainstation.com/live?train=22209')), isNotNull);
  });

  test('other links are not ours', () {
    for (final u in [
      'https://livetrainstation.com/pnr?pnr=1234567890',
      'https://livetrainstation.com/live?train=123',
      'https://livetrainstation.com/live',
      'http://livetrainstation.com/live?train=12951',
      'https://evil.example/live?train=12951',
      'https://livetrainstation.com.evil.example/live?train=12951',
    ]) {
      expect(DeepLinkService.parse(Uri.parse(u)), isNull, reason: u);
    }
  });
}
