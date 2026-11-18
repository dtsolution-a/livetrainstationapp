import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart';

import 'api_service.dart';

/// What the server understood from a spoken sentence.
class VoiceRoute {
  final String fromCode;
  final String toCode;
  final String fromName;
  final String toName;
  final DateTime date;
  final bool dateAssumed;

  const VoiceRoute({
    required this.fromCode,
    required this.toCode,
    required this.fromName,
    required this.toName,
    required this.date,
    required this.dateAssumed,
  });
}

/// Either a [route], a [retryMessage] (already in the user's language) or a plain network failure.
class VoiceParseResult {
  final VoiceRoute? route;
  final String? retryMessage;
  final bool networkError;

  const VoiceParseResult.ok(VoiceRoute r)
      : route = r,
        retryMessage = null,
        networkError = false;
  const VoiceParseResult.retry(String message)
      : route = null,
        retryMessage = message,
        networkError = false;
  const VoiceParseResult.network()
      : route = null,
        retryMessage = null,
        networkError = true;
}

class VoiceSearchService {
  VoiceSearchService._();

  /// Digits from what was spoken, whatever script the recogniser wrote them in
  /// ("1 2 9 5 1", "१२९५१", "12951" all become 12951).
  static String digitsOnly(String text) {
    const zeros = [0x660, 0x6f0, 0x966, 0x9e6, 0xa66, 0xae6, 0xb66, 0xbe6, 0xc66, 0xce6, 0xd66];
    final out = StringBuffer();
    for (final r in text.runes) {
      if (r >= 0x30 && r <= 0x39) {
        out.writeCharCode(r);
        continue;
      }
      for (final z in zeros) {
        if (r >= z && r <= z + 9) {
          out.write(r - z);
          break;
        }
      }
    }
    return out.toString();
  }

  /// The website's `/api/voice/parse` understands the sentence (stations, direction, date) —
  /// the phone only turns speech into text and sends it.
  static Future<VoiceParseResult> parse(String text, String lang) async {
    try {
      final res = await http
          .post(
            Uri.parse('${ApiService.siteBase}/api/voice/parse'),
            headers: const {'Content-Type': 'application/json', 'Accept': 'application/json'},
            body: jsonEncode({'text': text, 'lang': lang}),
          )
          .timeout(const Duration(seconds: 12));
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      if (body is! Map) return const VoiceParseResult.network();

      if (body['ok'] == true) {
        final from = body['from'] as Map;
        final to = body['to'] as Map;
        final parts = (body['date'] as String).split('-').map(int.parse).toList();
        return VoiceParseResult.ok(VoiceRoute(
          fromCode: from['code'] as String,
          toCode: to['code'] as String,
          fromName: (from['nameLocal'] ?? from['name']) as String,
          toName: (to['nameLocal'] ?? to['name']) as String,
          date: DateTime(parts[0], parts[1], parts[2]),
          dateAssumed: body['dateAssumed'] == true,
        ));
      }
      if (body['retry'] == true && body['message'] is String) {
        return VoiceParseResult.retry(body['message'] as String);
      }
      return const VoiceParseResult.network();
    } catch (_) {
      return const VoiceParseResult.network();
    }
  }

  /// The recogniser locale that best matches the app language (e.g. hi → hi_IN), or null for the phone default.
  static String? pickLocale(List<LocaleName> available, String lang) {
    String norm(String id) => id.replaceAll('-', '_').toLowerCase();
    final preferred = lang == 'en' ? ['en_in', 'en_us', 'en_gb'] : ['${lang}_in'];
    for (final p in preferred) {
      for (final l in available) {
        if (norm(l.localeId) == p) return l.localeId;
      }
    }
    for (final l in available) {
      if (norm(l.localeId).startsWith('${lang}_')) return l.localeId;
    }
    return null;
  }
}
