import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/pnr_status.dart';
import '../models/train_info.dart';
import '../models/live_status.dart';
import '../models/train_history.dart';
import '../models/search_result.dart';
import '../models/availability.dart';
import '../models/fare.dart';
import '../models/station_board.dart';
import '../models/train_exception.dart';
import 'station_lookup_service.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isNetworkError;

  ApiException(
    this.message, {
    this.statusCode,
    this.isNetworkError = false,
  });

  @override
  String toString() => message;
}

class ApiService {

  Future<List<TrainException>> getTrainExceptions(String date) async {
    final response = await _get('/trains/exceptions?date=$date');
    final data = response['data'] as Map<String, dynamic>?;
    if (data == null) return [];
    
    final exceptionsList = data['exceptions'] as List<dynamic>?;
    if (exceptionsList == null) return [];
    
    return exceptionsList.map((e) => TrainException.fromJson(e as Map<String, dynamic>)).toList();
  }

  String currentLang = 'en';
  static const _timeout = Duration(seconds: 15);
  static const baseUrl = 'https://squid-app-plx4l.ondigitalocean.app/api';

  String get _noInternetMessage => currentLang == 'hi'
      ? 'इंटरनेट कनेक्शन उपलब्ध नहीं है। कृपया अपना Wi-Fi या मोबाइल डेटा जांचें और पुनः प्रयास करें।'
      : 'No internet connection. Please check your Wi-Fi or mobile data and try again.';

  String get _timeoutMessage => currentLang == 'hi'
      ? 'इंटरनेट कनेक्शन धीमा लग रहा है। कृपया अपना नेटवर्क जांचें और पुनः प्रयास करें।'
      : 'Your internet connection seems slow. Please check your network and try again.';

  String get _serviceUnavailableMessage => currentLang == 'hi'
      ? 'अभी जानकारी प्राप्त नहीं हो पा रही है। कृपया कुछ देर बाद पुनः प्रयास करें।'
      : 'Unable to fetch details right now. Please try again in a moment.';

  String _friendlyErrorMessage(int statusCode, Map<String, dynamic> body) {
    if (statusCode >= 500) {
      return _serviceUnavailableMessage;
    }

    final raw = (body['error'] ?? body['message'] ?? '').toString().trim();
    if (raw.isEmpty) {
      return _serviceUnavailableMessage;
    }

    final lower = raw.toLowerCase();
    const technicalPatterns = [
      'route not found',
      'exception',
      'econn',
      'etimedout',
      'enotfound',
      'socket',
      'axios',
      'railradar',
      'internal server',
      'bad gateway',
      'service unavailable',
      'gateway timeout',
      'unexpected',
      'syntaxerror',
      'typeerror',
      'failed to fetch',
      'status code',
      'request failed',
      'could not reach',
      'error:',
      'html',
    ];
    for (final pattern in technicalPatterns) {
      if (lower.contains(pattern)) {
        return _serviceUnavailableMessage;
      }
    }

    if (lower.contains('train not found') || lower.contains('invalid train')) {
      return currentLang == 'hi'
          ? 'इस नंबर की कोई ट्रेन नहीं मिली। कृपया सही ट्रेन नंबर दर्ज करें।'
          : 'Train not found. Please check the train number and try again.';
    }

    if (lower.contains('live') && lower.contains('not available')) {
      return currentLang == 'hi'
          ? 'इस ट्रेन का लाइव स्टेटस अभी उपलब्ध नहीं है।'
          : 'Live status is not available for this train right now.';
    }

    return raw;
  }

  Future<Map<String, dynamic>> _requestJson(
    Uri uri, {
    Map<String, String>? headers,
  }) async {
    late final http.Response response;
    try {
      response = await http.get(uri, headers: headers).timeout(_timeout);
    } on TimeoutException {
      throw ApiException(_timeoutMessage, isNetworkError: true);
    } catch (_) {
      throw ApiException(_noInternetMessage, isNetworkError: true);
    }

    Map<String, dynamic> body;
    try {
      body = json.decode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(_serviceUnavailableMessage, statusCode: response.statusCode);
    }

    if (response.statusCode != 200 || body['success'] != true) {
      throw ApiException(
        _friendlyErrorMessage(response.statusCode, body),
        statusCode: response.statusCode,
      );
    }

    return body;
  }

  Future<Map<String, dynamic>> _get(String path) async {
    final sep = path.contains('?') ? '&' : '?';
    final uri = Uri.parse('$baseUrl$path${sep}lang=$currentLang');
    return _requestJson(uri);
  }

  Future<Map<String, dynamic>> getAdsConfig() async {
    try {
      final body = await _get('/ads/config');
      return body['data'] as Map<String, dynamic>;
    } catch (e) {
      print('Failed to get ads config: $e');
      return {};
    }
  }

  Future<Map<String, dynamic>?> getAppUpdateConfig() async {
    try {
      final body = await _get('/app/version');
      return body['data'] as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  Future<PnrStatus> checkPNRStatus(String pnr) async {
    final body = await _get('/pnr/$pnr');
    return PnrStatus.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<TrainInfo> getTrainInfo(String trainNo) async {
    final body = await _get('/train/$trainNo');
    return TrainInfo.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<LiveStatus> trackTrain(String trainNo, String date) async {
    final query = [
      if (date.isNotEmpty) 'date=$date',
      'lang=$currentLang',
    ].join('&');
    final url = 'https://api.railradar.in/v1/trains/$trainNo/live?$query';
    final body = await _requestJson(
      Uri.parse(url),
      headers: {'Authorization': 'Bearer rg_5175748b73d94b0fa785f5ae5a112435'},
    );

    final status = LiveStatus.fromJson(body['data'] as Map<String, dynamic>);
    return _localizeDiversion(status);
  }

  /// The API translates train/route names for `lang=hi` but leaves the names
  /// inside the diversion details in English, so swap them from the bundled
  /// Hindi station table.
  Future<LiveStatus> _localizeDiversion(LiveStatus status) async {
    final d = status.diversion;
    if (d == null || currentLang != 'hi') return status;
    try {
      final codes = {d.fromCode, d.toCode, ...d.skipped.map((s) => s.code)};
      final names = await StationLookupService.instance.stationNames(codes, currentLang);
      return status.copyWith(diversion: d.withNames(names));
    } catch (_) {
      return status;
    }
  }

  Future<TrainHistory> getTrainHistory(String trainNo, String date) async {
    final body = await _get('/train/$trainNo/history?date=$date');
    return TrainHistory.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<List<TrainSearchResult>> searchTrainBetweenStations(String from, String to) async {
    final body = await _get('/search?from=$from&to=$to');
    // Older proxy builds returned a bare list; current ones wrap it as
    // {from, to, trains: [...]}.
    final raw = body['data'];
    final data = raw is List<dynamic>
        ? raw
        : (raw is Map<String, dynamic> ? raw['trains'] as List<dynamic>? ?? const [] : const []);
    return data.map((t) => TrainSearchResult.fromJson(t as Map<String, dynamic>)).toList();
  }

  Future<Availability> getAvailability(
    String trainNo,
    String from,
    String to,
    String date,
    String travelClass,
    String quota,
  ) async {
    final body = await _get('/availability?trainNo=$trainNo&from=$from&to=$to&date=$date&coach=$travelClass&quota=$quota');
    return Availability.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<FareBreakdown> fareLookup(
    String trainNo,
    String from,
    String to,
    String date,
    String travelClass,
    String quota,
  ) async {
    final body = await _get('/fare?trainNo=$trainNo&from=$from&to=$to&date=$date&class=$travelClass&quota=$quota');
    return FareBreakdown.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<StationBoard> getStationBoard(String code, int hours) async {
    final body = await _get('/station/$code/live?hours=$hours');
    return StationBoard.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> getCoachPosition(String trainNumber) async {
    final body = await _get('/train/$trainNumber/coaches');
    return body['data'] as Map<String, dynamic>? ?? const {};
  }
}